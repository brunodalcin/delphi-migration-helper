"""Find code that Unicode strings or 64-bit pointers may break.

This is pattern matching, not a compiler. It points at lines worth reading; it neither
proves a bug nor proves that unflagged code is safe.
"""
import re
from bisect import bisect_left, bisect_right
from dataclasses import dataclass
from functools import lru_cache
from types import SimpleNamespace

DOCS = "https://docwiki.embarcadero.com/RADStudio/"
UNICODE = DOCS + "Alexandria/en/Unicode_in_RAD_Studio"
WIN64 = DOCS + "Sydney/en/Converting_32-bit_Delphi_Applications_to_64-bit_Windows"

OVERLOADS = DOCS + "Sydney/en/E2251_Ambiguous_overloaded_call_to_%27%25s%27_(Delphi)"
ENABLE = DOCS + "Sydney/en/Enabling_Applications_for_Unicode"
MASKS = DOCS + "Athens/en/Floating_Point_Operation_Exception_Masks"
LISTS = "https://docwiki.embarcadero.com/Libraries/Sydney/en/API:System.Classes.TPointerList"

# id: (kind, first version that breaks, message, source)
RULES = {
    "string-bytes": ("unicode", "2009", "A string is read or written as raw bytes. Char is now "
                     "2 bytes, so Length is no longer the byte count.", UNICODE),
    "char-count": ("unicode", "2009", "A size in bytes and a count of characters may be mixed "
                   "here. They now differ by a factor of 2.", UNICODE),
    "char-as-byte": ("unicode", "2009", "A character is used as a byte value. Outside ASCII its "
                     "code can change or exceed 255.", UNICODE),
    "pchar-step": ("unicode", "2009", "PChar is used to walk or view raw memory. It now moves 2 "
                   "bytes at a time.", UNICODE),
    "char-layout": ("unicode", "2009", "A record holds Char fields. Its size doubles, which "
                    "breaks files or messages that use this layout.", UNICODE),
    "pointer-cast": ("win64", "XE2", "A pointer goes through a 32-bit integer. On Win64 the "
                     "address is cut.", WIN64),
    "tag-32bit": ("win64", "XE2", "Tag is copied through a 32-bit variable. If it holds an "
                  "address, Win64 cuts it.", WIN64),
    "pointer-layout": ("win64", "XE2", "A record holds a pointer. Its size and offsets change "
                       "on Win64.", WIN64),
    "pointer-stride": ("win64", "XE2", "Pointers are stepped over with a fixed size of 4 bytes. "
                       "They take 8 on Win64.", WIN64),
    "extended-size": ("win64", "XE2", "Extended takes 10 bytes on Win32 and 8 on Win64. Files and "
                      "messages that hold it change.", WIN64),
    "inline-asm": ("win64", "XE2", "Inline assembly for 32 bits does not build for Win64.", WIN64),
    "window-long": ("win64", "XE2", "The value may be an address. In older versions this call cuts it, and in "
                    "all of them a 32-bit variable does.", WIN64),
    "list-type": ("rtl", "XE2", "This list type of Classes was a fixed array and is now a dynamic "
                  "array. Code that allocates it, casts to it or writes List^[I] breaks. Declare "
                  "your own array type, or use Items.", LISTS),
    "system-overload": ("delphi", "2009", "This unit, or one it uses, declares an overload that Delphi "
                        "already has in System. Free Pascal picks one; Delphi stops with E2251. Remove "
                        "the declaration, or write the unit name before every call.", OVERLOADS),
    "two-units": ("delphi", "XE4", "SysUtils and AnsiStrings both have this routine for AnsiChar, so "
                  "Delphi may stop with E2251. Write AnsiStrings. before the call.", OVERLOADS),
    "one-codepage": ("unicode", "2009", "The project handles Japanese, Chinese or Korean text, but this "
                     "conversion uses the code page of Windows. Elsewhere the text turns into ?. Convert "
                     "with the code page of the text, such as 932 or 936.", UNICODE),
    "dll-text": ("unicode", "2009", "A DLL gets a PChar, Char or string. These now hold 2 bytes per letter, and "
                 "the DLL reads the text as if it ended after the first one.", UNICODE),
    "utf8-undone": ("unicode", "2009", "UTF-8 text is put into a string, which converts it back to UTF-16. The "
                    "UTF-8 bytes are gone.", UNICODE),
    "constant-command": ("unicode", "2009", "CreateProcess may write into its command line, and this one is a constant. "
                         "The call can stop with an access violation.", ENABLE),
    "callback-32bit": ("win64", "XE2", "Windows calls this function with a value as large as a pointer, and a 32-bit "
                       "parameter cuts it. The compiler cannot compare them.", WIN64),
    "with-member": ("rtl", "XE2", "This record now has methods and properties, and inside the with they win over "
                    "yours: Width is the width of the rectangle, and SizeOf a method of the record.", UNICODE),
    "float-mask": ("rtl", "12", "Dividing a real number by zero no longer raises an exception. The result is INF or NAN, "
                   "and this handler does not run.", MASKS),
    "format-global": ("delphi", "XE3", "This global variable of SysUtils is gone, so Delphi does not build it. Free Pascal "
                      "still has it.", UNICODE),
    "changed-type": ("delphi", "2009", "Delphi changed this declaration, and refuses the old one: a bookmark is TBytes, "
                     "the record buffers of TDataSet are TRecBuf, and a memory manager takes NativeInt sizes.", UNICODE),
    "version-check": ("delphi", "2005", "The code chooses by the version of an old compiler. Delphi 13 is VER370, so it takes "
                      "the other branch, or none.", UNICODE),
    "handle-32bit": ("win64", "XE2", "A handle is kept in 32 bits. On Win64 the address of a library is cut, and a failed call "
                     "is no longer equal to INVALID_HANDLE_VALUE.", WIN64),
    "ifdef-win32": ("win64", "XE2", "WIN32 is not defined when Delphi builds for Win64, so the code takes the other branch, "
                    "which was often written for 16 bits or Linux, or none.", WIN64),
    "less-precision": ("win64", "XE2", "On Win64 Extended has only the 64 bits of Double, and so do the steps inside a "
                       "calculation. Rounding or cutting the result can give another cent or lose digits of an Int64.", WIN64),
    "fpu-word": ("win64", "XE2", "Win64 does not calculate with the x87 unit, so its control word changes nothing there.", WIN64),
    "machine-code": ("win64", "XE2", "The program writes machine code with 32-bit addresses. It needs other instructions on "
                     "Win64, and Windows stops code that runs from ordinary memory.", WIN64),
    "int64-argument": ("win64", "XE2", "The code reads an array of const and knows vtInteger, but not vtInt64. On Win64 the "
                       "count of a list and every NativeInt arrive as vtInt64, and are skipped or printed wrong.", WIN64),
    "nested-callback": ("win64", "XE2", "The address of a routine inside another one is given away. On Win64 such a routine gets a "
                        "hidden first argument, so a caller that does not know this fills the wrong parameters.", WIN64),
    "new-string-kind": ("unicode", "2009", "The code asks what kind of value it has and knows only the old strings. A string "
                        "now arrives as vtUnicodeString, varUString or tkUString, and a Char as vtWideChar.", UNICODE),
    "count-64bit": ("rtl", "12", "The Count of a TList is a NativeInt since Delphi 12. On Win64 it has 64 bits, so this call takes "
                    "another overload, such as the one for Int64, Currency or Double, and writes or prints something else. Free "
                    "Pascal does not show it.", LISTS),
    "stream-override": ("rtl", "XE2", "The streams of Delphi now have a second Read and Write with a NativeInt count. On Win64 ReadBuffer, "
                        "WriteBuffer and CopyFrom may call that one, and then this override never runs.", LISTS),
    "new-member": ("rtl", "2009", "The class of Delphi now has a member with this name, and here it wins over the routine or field of "
                   "the project.", UNICODE),
    "new-type": ("delphi", "2009", "Delphi now has a type with this name in a unit that comes later in the uses clause, so this is "
                 "no longer the type of the project.", UNICODE),
    "overlay-32bit": ("win64", "XE2", "The variants of this record put a 32-bit number over a pointer or an object. If the code uses one to "
                      "set or test the other, Win64 has a problem: the number covers only half of the address.", WIN64),
    "single-power": ("rtl", "XE2", "Math has a version of Power for Single, and these numbers choose it. The result then has only "
                     "about 7 digits, and on Win64 so do the steps, so cents can change.", LISTS),
    "writer-text": ("rtl", "2009", "TWriter.WriteString now writes text with other kinds of value, for UTF-8 or UTF-16. A program that "
                    "reads the old format does not know them.", UNICODE),
    "indy-text": ("unicode", "2009", "The Indy of today takes this text as ASCII when no encoding is given, so a text with accents gets "
                  "another hash. Calls from Indy 9, such as AsHex, are gone.", UNICODE),
    "bde": ("out of scope", "XE7", "The unit uses the BDE. This tool only warns about it.", WIN64),
}
# What usually corrects it. The analyzer cannot know the format, so some of these start with a question.
FIX = {
    "string-bytes": "If the bytes have a fixed format, put the text in an AnsiString of the right code page, such as "
                    "type TText1252 = type AnsiString(1252), or in TBytes, and read or write that with its own length.",
    "char-count": "Multiply by SizeOf(Char) where bytes are wanted, and use Length or High where characters are wanted.",
    "char-as-byte": "Convert the text to AnsiString or TBytes first and take the codes from there. For a set, use CharInSet "
                    "and compare letters above #127 one by one.",
    "pchar-step": "Use PByte or PAnsiChar to walk through bytes. Keep PChar only for text in memory.",
    "char-layout": "If the record goes to a file, a message or a DLL, declare AnsiChar and convert when you fill it.",
    "pointer-cast": "Use NativeInt or NativeUInt for the number, also in the variables, fields and parameters it goes through.",
    "tag-32bit": "Tag is NativeInt. Declare the variable NativeInt too, here and in the other units that use this Tag.",
    "pointer-layout": "If it is stored or sent, keep a 32-bit number in the record and not the pointer. In memory only, use SizeOf.",
    "pointer-stride": "Use SizeOf(Pointer) in place of 4, or an array of Pointer.",
    "extended-size": "Keep the 10 bytes in the file with TExtended80Rec, and calculate with Extended or Double.",
    "inline-asm": "Write it in Pascal, and check the result against the old one. Or keep the asm for {$IFDEF CPUX86} only.",
    "window-long": "Call GetWindowLongPtr or SetWindowLongPtr, and hold the value in a NativeInt.",
    "list-type": "Declare your own type, such as array[0..MaxInt div SizeOf(Pointer) - 1] of Pointer, and a pointer to it.",
    "system-overload": "Remove the declaration and use the one of Delphi, or write the unit name before every call.",
    "two-units": "Write AnsiStrings. before the call, or use the string version in SysUtils on a string.",
    "one-codepage": "Convert with the code page of the text: type TText932 = type AnsiString(932).",
    "dll-text": "Declare PAnsiChar in the import and call it with PAnsiChar(AnsiString(S)), in the code page that the DLL "
                "expects. If the DLL has a version for UTF-16, import that one.",
    "utf8-undone": "Keep the result in a UTF8String or TBytes until it is sent or written.",
    "constant-command": "Copy it to a string variable, call UniqueString on it, and pass PChar of the variable.",
    "callback-32bit": "Declare the parameter as LPARAM, or as the type that Windows documents for it.",
    "with-member": "Remove the with and write the name of the record, or write System.SizeOf, or Self. before the property.",
    "float-mask": "Test the divisor before dividing. Or call SetExceptionMask([exPrecision, exUnderflow, exDenormalized]) of "
                  "Math when the program starts, which brings the old behaviour back.",
    "format-global": "Write FormatSettings. before the name, in every unit. For a file format, a TFormatSettings of your own "
                     "is safer than changing the global one.",
    "changed-type": "Use TBookmark in place of TBookmarkStr, TRecBuf or TRecordBuffer for a record buffer, and NativeInt "
                    "for the sizes of a memory manager.",
    "version-check": "Decide which branch is right for Delphi 13, and ask for it with {$IF CompilerVersion >= 20}.",
    "handle-32bit": "Declare it THandle, HMODULE or the type that the function returns, also in records and parameters.",
    "ifdef-win32": "Ask for MSWINDOWS where the code is for Windows, and for CPUX86 only where it needs 32 bits.",
    "less-precision": "Calculate money and Int64 in Currency or in whole numbers. Run the same values in Win32 and Win64 and "
                      "compare them with the old program.",
    "fpu-word": "Use SetRoundMode, SetPrecisionMode or SetExceptionMask of Math, or a function such as Trunc or Floor.",
    "machine-code": "Replace it with a method pointer, an interface or a normal callback that carries its own data.",
    "int64-argument": "Handle vtInt64 too: its value is in VInt64^.",
    "nested-callback": "Move it out, to the level of the unit, and pass what it needs in the parameter for data.",
    "new-string-kind": "Add the new kind beside the old one: vtUnicodeString and vtWideChar, varUString, or tkUString. On Win64 "
                       "also handle vtInt64, because many counts are now NativeInt.",
    "count-64bit": "Write Integer(List.Count) in the call, or keep the count in an Integer variable first.",
    "stream-override": "For Win64 only, inside {$IFDEF CPU64BITS}, also override the version with a NativeInt count and result, and let "
                       "both do the same work. Test it through WriteBuffer and ReadBuffer in Win32 and Win64.",
    "new-member": "Write the unit name before a routine, such as MyUnit.UnitName(X), or Self. before a member. Or remove the with.",
    "new-type": "Write the unit name before the type, as in MyUnit.TBytes, or move your unit to the end of the uses clause.",
    "overlay-32bit": "Give the number a NativeInt, or set and test the pointer field itself.",
    "single-power": "Keep the numbers in Double variables before the call.",
    "writer-text": "Write the value yourself for the old readers: the byte vaString or vaLString, the length, and the bytes of an "
                   "AnsiString in the right code page.",
    "indy-text": "Give the bytes: HashBytesAsHex, or HashStringAsHex with IndyTextEncoding(1252). Then compare with an old hash.",
    "bde": "Tell the user. Replacing the BDE is a project of its own.",
}
TEXT_MEMBERS = {"text", "commatext", "delimitedtext", "caption"}      # of the lists and controls of Delphi
INT32 = {"integer", "longint", "cardinal", "longword", "dword"}
OBJECTS = (r"Pointer|P[A-Z]\w*|TObject|TPersistent|TComponent|TControl|TWinControl|TForm|TFrame|TDataModule|TStringList|"
           r"TStrings|TList|TObjectList|TCollection|TCollectionItem|T(?:Memory|File|String|Handle)?Stream|TThread|TMenuItem|"
           r"TTreeNode|TListItem|TButton|TEdit|TMemo|TLabel|TPanel|TImage|TBitmap|TPicture|TCanvas|TTimer|TAction|"
           r"TField|TDataSet|TTable|TQuery")


@dataclass
class Finding:
    rule: str
    line: int
    code: str


@lru_cache(maxsize=8192)     # one report needs the same text many times, and libraries are large
def blank(text):
    """Replace comments and string contents with spaces, keeping every position."""
    pattern = r"'(?:[^'\n]|'')*'|\{[^}]*\}|\(\*.*?\*\)|//[^\n]*"

    def cover(match):
        found = match.group(0)
        inner = re.sub(r"[^\n]", " ", found)
        return "'" + inner[1:-1] + "'" if found[0] == "'" else inner
    return re.sub(pattern, cover, text, flags=re.S)


def int32_aliases(texts):
    names = set(INT32)
    pattern = re.compile(r"\b(\w+)\s*=\s*(?:type\s+)?(\w+)\s*;")
    pairs = [(a.lower(), b.lower()) for t in texts for a, b in pattern.findall(blank(t))]
    while True:
        new = {a for a, b in pairs if b in names} - names
        if not new:
            return names
        names |= new


@lru_cache(maxsize=64)      # rules ask for thousands of names, and one search of a large unit for each would take minutes
def declarations(code):
    """Return {name: [(where the name is, where its type begins)]} for every "A, B: Type" of a unit."""
    found = {}
    for match in re.finditer(r":(?!=)\s*(?=[\w^])", code):
        at = match.start()
        while True:
            while at and code[at - 1].isspace():
                at -= 1
            end = at
            while at and (code[at - 1].isalnum() or code[at - 1] == "_"):
                at -= 1
            if at == end:
                break
            found.setdefault(code[at:end].lower(), []).append((at, match.end()))
            before = at
            while before and code[before - 1].isspace():
                before -= 1
            if not before or code[before - 1] != ",":
                break
            at = before - 1
    return found


class Shared:
    """What the other units declare: their types, and the fields and variables that have one type everywhere."""

    def __init__(self, texts):
        self.types, self.fields, clash = {}, {}, set()
        for text in texts:
            public = re.split(r"\bimplementation\b", blank(text), maxsplit=1, flags=re.I)[0]
            for name, value in types_in(public).items():
                if self.types.setdefault(name, value).lower() != value.lower():
                    clash.add(name)
            public = re.sub(r"\([^()]*\)", lambda m: " " * len(m[0]), public)      # a parameter says nothing about a field
            for name, places in declarations(public).items():
                for _, at in places:
                    value = Types.TYPE.match(public, at)[0].strip().lower()
                    if self.fields.setdefault(name, value) != value:
                        self.fields[name] = ""
        for name in clash:
            del self.types[name]

    def part(self, code):
        """What one unit uses: the types that it names, those that they are made of, and the fields. It can be the key of a cache."""
        names = words_of(code)
        found, left = {}, names
        while left:
            new = {n: self.types[n] for n in left if n in self.types and n not in found}
            found |= new
            left = {w.lower() for v in new.values() for w in re.findall(r"\w+", v)}
        return frozenset(found.items()), frozenset((n, self.fields[n]) for n in names if self.fields.get(n))


@lru_cache(maxsize=8192)
def words_of(code):
    return frozenset(w.lower() for w in re.findall(r"\w+", code))


@lru_cache(maxsize=4)
def shared_by(texts):
    return Shared(texts)


def types_in(code):
    return {m[1].lower(): m[2] for m in re.finditer(
        r"\b(\w+)\s*=\s*(?:type\s+|packed\s+)*(record\b|class\b|\^\s*\w+|string\s*\[|"
        r"(?:procedure|function)\b|array\b[^;]*|\w+)", code, re.I)}


def declared(code, name, types):
    pattern = re.compile(rf"(?:{types})\b", re.I)
    return any(pattern.match(code, at) for _, at in declarations(code).get(name.lower(), ()))


TWO_BYTES = re.compile(r"\bSizeOf\s*\(\s*(?:Wide)?Char\s*\)|\*\s*2\b", re.I)


class Types:
    """Guess what a name holds from the declaration nearest above it, and then from the other units."""

    TYPE = re.compile(r"string\s*\[|(?:packed\s+)?array\b[^;)]*|\^?\s*\w*", re.I)
    ROUTINE = re.compile(r"\b(?:function|procedure|constructor|destructor)\b", re.I)
    SIMPLE = {"string": "text", "char": "char", "pchar": "pchar", "pointer": "pointer",
              "pbyte": "bytes", "pbytearray": "bytes", "byte": "byte", "extended": "extended",
              "ansistring": "ansi", "rawbytestring": "ansi", "utf8string": "ansi", "ansichar": "ansi",
              "pansichar": "ansi", "tmethod": "object", "tbytes": "bytes", "file": "file",
              "ptrint": "number", "ptruint": "number", "nativeint": "number",
              "nativeuint": "number"}

    def __init__(self, code, aliases, shared=None):
        self.code, self.aliases, self.heads = code, aliases, None
        self.starts, self.bodies, self.sizes = None, {}, None
        others, fields = shared or ((), ())
        self.types, self.fields = dict(others) | types_in(code), dict(fields)

    def of_type(self, name, depth=0):
        name = name.strip().lower()
        array = re.match(r"(?:packed\s+)?array\b.*?\bof\s+(.+)", name, re.S)
        if array:
            inner = self.of_type(array[1], depth)
            return {"char": "chars", "byte": "bytes", "pointer": "pointers",
                    "object": "pointers", "ansi": "bytes"}.get(inner, "array")
        if re.match(r"string\s*\[", name):
            return "short text"
        if name.startswith("^"):
            return "pointer"
        if name in ("record", "class", "procedure", "function"):
            return {"record": "record", "class": "object"}.get(name, "pointer")
        if name in self.aliases:
            return "int32"
        if name in self.SIMPLE:
            return self.SIMPLE[name]
        if name in self.types and depth < 9:
            return self.of_type(self.types[name], depth + 1)
        if re.fullmatch(OBJECTS, name, re.I) and name[0] == "t":
            return "object"
        return "unknown"

    def of(self, name, position):
        if name.lower() == "self":
            return "object"
        if name.lower() == "result":
            if self.heads is None:      # once for each unit, because units ask thousands of times
                self.heads = [(m.end(), m[1]) for m in re.finditer(
                    r"\bfunction\b[^;()]*(?:\([^)]*\))?\s*:\s*(\w+)", self.code, re.I)]
            at = bisect_right(self.heads, position, key=lambda head: head[0])
            return self.of_type(self.heads[at - 1][1]) if at else "unknown"
        declaration = self.declaration(name, position)
        if declaration:
            return self.of_type(declaration)
        return "text" if name.lower() in TEXT_MEMBERS else "unknown"

    def declaration(self, name, position):
        """The type that is written for a name, nearest above the place, or in the other units."""
        found = declarations(self.code).get(name.lower())
        if not found:
            return self.fields.get(name.lower(), "")
        above = bisect_left(found, (position, 0))
        at = found[above - 1 if above else 0][1]
        return self.TYPE.match(self.code, at)[0].split("=")[0].strip()     # a constant also has a value

    def root(self, expression, position):
        """Kind of the variable inside casts, as in Pointer(Name)^, @Name[0] or Item.Name."""
        text = expression.strip()
        while True:
            cast = re.match(r"@?\s*(?:Pointer|P[A-Z]\w*)\s*\((.*)\)\s*\^?$", text, re.S)
            if not cast:
                break
            text = cast[1].strip()
        if text.startswith("'"):
            return "text"
        called = re.match(r"(\w+)\s*\(.*\)$", text, re.S)
        if called:
            head = re.search(rf"\bfunction\s+(?:\w+\.)?{called[1]}\b\s*\([^)]*\)\s*:\s*(\w+)", self.code, re.I)
            return self.of_type(head[1]) if head else "unknown"
        name = re.match(r"@?\s*(?:\w+\^?\.)*(\w+)\s*(?:\[[^\]]*\])?\^?$", text)
        if name and text.endswith("^") and name[1].lower() not in declarations(self.code):
            return "unknown"        # what it points at is only known with its own declaration
        return self.of(name[1], position) if name else "unknown"

    def set_in_bytes(self, name, position):
        """Was this variable set to a size in bytes: before this place in its routine or, if it is not set there, anywhere?"""
        if self.sizes is None:      # once for each unit, because a unit may have thousands of calls
            self.sizes = {}
            for m in re.finditer(r"\b([A-Za-z_]\w*)\s*:=", self.code):
                value = self.code[m.end():m.end() + 500].split(";", 1)[0]
                self.sizes.setdefault(m[1].lower(), []).append((m.start(), bool(TWO_BYTES.search(value))))
            self.sized = {name for name, sets in self.sizes.items() if any(good for _, good in sets)}
        name = name.lower()
        if name not in self.sized:
            return False
        sets, at = self.sizes[name], bisect_right(self.headings(), position)
        here = sets[bisect_left(sets, (self.starts[at - 1] if at else 0,)):bisect_left(sets, (position,))]
        return any(good for _, good in here) if here else True

    def headings(self):
        if self.starts is None:
            self.starts = [m.start() for m in self.ROUTINE.finditer(self.code)]
        return self.starts

    def routine(self, position):
        """Return the text from the routine's heading to the next heading."""
        self.headings()
        at = bisect_right(self.starts, position)
        if at not in self.bodies:
            body = self.code[self.starts[at - 1] if at else 0:self.starts[at] if at < len(self.starts) else len(self.code)]
            # Declarations after the routine are not part of it.
            self.bodies[at] = re.split(r"^end\s*;[^\n]*\n\s*(?=(?:type|const|var)\b)", body, maxsplit=1,
                                       flags=re.I | re.M)[0]
        return self.bodies[at]


def calls(code, names):
    """Yield (match, arguments) for each call, respecting nested brackets."""
    for match in re.finditer(rf"(?:{names})\s*\(", code, re.I):
        depth, start, parts = 1, match.end(), []
        for i in range(match.end(), len(code)):
            depth += (code[i] in "([") - (code[i] in ")]")
            if depth == 0 or (depth == 1 and code[i] == ","):
                parts.append(code[start:i].strip())
                start = i + 1
            if depth == 0:
                yield match, parts
                break


OLD_GLOBALS = (r"(?:Decimal|Thousand|Date|Time|List)Separator|(?:Short|Long)(?:Date|Time)Format|Currency(?:String|Format|"
               r"Decimals)|NegCurrFormat|Time[AP]MString|(?:Short|Long)(?:Month|Day)Names|TwoDigitYearCenturyWindow")
COUNTS_LETTERS = (r"\b(?:GetWindowText|GetClassName|GetModuleFileName|GetTempPath|GetWindowsDirectory|GetSystemDirectory|"
                  r"GetCurrentDirectory|GetPrivateProfileString|GetProfileString|LoadString|GetDlgItemText|"
                  r"GetEnvironmentVariable|ExpandEnvironmentStrings|GetVolumeInformation|GetLocaleInfo|FormatMessage|"
                  r"GetShortPathName|GetFullPathName|StrLFmt|StrLIComp)")
NEW_MEMBERS = {r"T(?:Small)?(?:Rect|Point|Size)F?": r"(?:Width|Height|Size|Location|Offset|Contains|IsEmpty|Empty|Inflate|"
                                                r"CenterPoint|Distance|SetLocation|Union|Intersect)",
               r"TNotifyIconData[AW]?|TNonClientMetrics[AW]?|TMCHitTestInfo": r"SizeOf"}


@lru_cache(maxsize=8)       # a unit may declare hundreds of records
def leaving(code):
    """What leaves memory: words given to calls that read or write, types of DLL parameters, and declarations by type."""
    words = {w.lower() for _, parts in calls(
        code, r"\.\s*(?:Read|Write|ReadBuffer|WriteBuffer)|\bBlock(?:Read|Write)|\b(?:Send|Recv|WriteFile|ReadFile)")
        for w in re.findall(r"\w+", " ".join(parts))}
    imported = {w.lower() for m in re.finditer(r"\b(?:function|procedure)\b[^;(]*\(([^)]*)\)[^;]*;(?:\s*\w+\s*;)*\s*external\b",
                                              code, re.I) for w in re.findall(r":\s*(\w+)", m[1])}
    holders = {}
    for m in re.finditer(r"\b(\w+(?:\s*,\s*\w+)*)\s*:\s*(\w+)", code):
        holders.setdefault(m[2].lower(), set()).update(n.lower() for n in re.findall(r"\w+", m[1]))
    pointers = {m[2].lower(): m[1].lower() for m in re.finditer(r"\b(\w+)\s*=\s*\^\s*(\w+)", code)}
    laid = {m[1].lower() for m in re.finditer(r"\b(P\w+)\s*\(\s*(?:@|PAnsiChar\b|PChar\b|Pointer\b)", code, re.I)}
    files = {m[1].lower() for m in re.finditer(r"\bfile\s+of\s+(\w+)", code, re.I)}
    return words, imported, holders, pointers, laid, files


def leaves_memory(code, record):
    """Is a record that is not packed written, sent, or laid over other bytes? Otherwise its size may change freely.

    A record that only goes to a DLL returns "dll": pointers are right there, and the size of a letter is not."""
    if re.search(r"^\s*case\b", record[2], re.I | re.M):
        return True
    name = re.search(r"(\w+)\s*=\s*$", code[max(0, record.start() - 200):record.start()])
    if not name:
        return False
    words, imported, holders, pointers, laid, files = leaving(code)
    name = name[1].lower()
    pointer = pointers.get(name, "")
    used = {name} | holders.get(name, set()) | holders.get(pointer, set())
    if name in files or pointer in laid or used & words:
        return True
    return "dll" if {name, pointer} & imported else False


def with_bodies(code, types):
    """Yield (start, body) for each with on a variable that has one of the given types."""
    for match in re.finditer(r"\bwith\s+((?:\w+\s*\.\s*)*(\w+))\s+do\b", code, re.I):
        if re.fullmatch(types, match[2], re.I) or declared(code, match[2], types):
            begin, depth = match.end(), 0
            for word in re.finditer(r"\b(?:begin|case|try|end)\b|;", code[begin:], re.I):
                kind = word[0].lower()
                depth += {"end": -1, ";": 0}.get(kind, 1)
                if depth <= 0:
                    yield begin, code[begin:begin + word.end()]
                    break


def newer_traps(text, code, types, aliases, add, scan):
    """Rules that came from docs/research/delphi-traps.md, which gives the source of each one."""
    texty = ("text", "chars")
    kind = lambda name, match: types.of(name, match.start())
    names = "|".join(sorted(map(re.escape, aliases), key=len, reverse=True))

    # Text that leaves for a DLL. A Windows function whose real name ends in W wants UTF-16.
    given = r"\(([^)]*:\s*(?:PChar|Char|string)\b[^)]*)\)"
    for match in re.finditer(rf"\b(?:function|procedure)\s+\w+\s*{given}[^;]*;(?:\s*\w+\s*;)*\s*external\b[^;]*;",
                             code, re.I):
        if not re.search(r"\w+W'\s*;$", text[match.start():match.end()]):
            add("dll-text", match.start())
    if re.search(r"\bGetProcAddress\b", code, re.I):
        scan("dll-text", rf"=\s*(?:function|procedure)\s*{given}[^;]*;\s*(?:stdcall|cdecl)\b",
             lambda m: not re.search(r"\w+W'\s*\)", text))

    # The bytes of a string, with a count of letters.
    scan("string-bytes", r"@?\b(\w+)\s*\[\s*1\s*\]\s*,\s*Length\s*\(\s*\1\s*\)(?!\s*\*)", lambda m: kind(m[1], m) in texty)
    scan("string-bytes", r"\b(?:PChar|Pointer)\s*\(\s*(\w+)\s*\)\s*\^?\s*,\s*Length\s*\(\s*\1\s*\)(?!\s*\*)",
         lambda m: kind(m[1], m) in texty and "^" in m[0] or m[0].lower().startswith("pointer") and kind(m[1], m) in texty)
    scan("string-bytes", r"\b(?:PAnsiChar|PByte|PByteArray)\s*\(\s*(\w+)\s*\)", lambda m: kind(m[1], m) in texty)
    scan("char-count", r"\bcbData\s*:=\s*([^;]*)", lambda m: (n := re.search(r"\b(?:Length|StrLen)\s*\(\s*(\w+)", m[1], re.I))
         and not re.search(r"\bSizeOf\b", m[1], re.I) and kind(n[1], m) in (*texty, "pchar"))
    for match in re.finditer(r"\b(\w+)\s*\.\s*DataString\b", code, re.I):
        body = types.routine(match.start())
        if declared(code, match[1], "TStringStream") and re.search(
                rf"(?<!Lines)(?<!Items)\.\s*(?:SaveToStream|LoadFromStream)\s*\(\s*{match[1]}\b|"
                rf"\b{match[1]}\s*\.\s*(?:CopyFrom|Write|WriteBuffer)\s*\(", body, re.I):
            add("string-bytes", match.start())

    scan("string-bytes", r"\bP(?!Char\b|WideChar\b)[A-Z]\w*\s*\(\s*@\s*(\w+)\s*\[[^\]]*\]\s*\)", lambda m: kind(m[1], m) in texty)
    scan("char-layout", r"\bfile\s+of\s+Char\b")
    scan("pchar-step", rf"\b(?:{names})\s*\(\s*(\w+)\s*\)\s*-\s*(?:{names})\s*\(\s*(\w+)\s*\)",
         lambda m: kind(m[1], m) == "pchar" or kind(m[2], m) in ("pchar", "text"))
    for match, parts in calls(code, r"\b(?:CharToOem|OemToChar|CharToOemBuff|OemToCharBuff)"):
        oem = parts[1 if match[0].lower().startswith("char") else 0] if len(parts) > 1 else ""
        if types.root(oem, match.start()) in (*texty, "pchar"):
            add("string-bytes", match.start())
    scan("string-bytes", r"\bSetString\s*\(\s*(\w+)\s*,\s*PChar\s*\(\s*(?:\w+\s*\.\s*)*Memory\s*\)", lambda m: kind(m[1], m) == "text")
    # Routines of a DLL that are declared here, unless they are the ones for UTF-16.
    imports = {m[1] for m in re.finditer(r"\b(?:function|procedure)\s+(\w+)\s*(?:\([^)]*\))?[^;]*;(?:\s*\w+\s*;)*\s*external\b[^;]*;",
                                               code, re.I)
               if not re.search(r"\w+W'\s*;$", text[m.start():m.end()])}
    # The same name may be imported twice, for each kind of text.
    wide = {m[1].lower() for m in re.finditer(r"'(\w+)W'\s*;", text)}
    imports = {n for n in imports if n.lower() not in wide}
    if imports:
        for match, parts in calls(code, rf"\b(?:{'|'.join(sorted(imports))})"):
            if any(re.fullmatch(r"(?:PChar|Pointer)\s*\(\s*\w+\s*\)|@\s*\w+\s*\[\s*1\s*\]", p, re.I)
                   and types.root(p, match.start()) in texty for p in parts):
                add("dll-text", match.start())

    # A buffer measured in bytes, given to a call that counts letters.
    for match, parts in calls(code, COUNTS_LETTERS):
        sizes = [re.fullmatch(r"SizeOf\s*\(\s*(\w+)\s*\)(?:\s*-\s*1)?", p, re.I) for p in parts]
        if any(s and kind(s[1], match) == "chars" for s in sizes):
            add("char-count", match.start())
    for match, parts in calls(code, r"\bGet(?:User|Computer)Name"):
        if len(parts) == 2 and any(kind(m[1], m) == "chars" for m in re.finditer(
                rf"\b{re.escape(parts[1])}\s*:=\s*SizeOf\s*\(\s*(\w+)\s*\)\s*;", code, re.I)):
            add("char-count", match.start())

    scan("char-count", r"\bto\s+SizeOf\s*\(\s*(\w+)\s*\)", lambda m: "chars" in (kind(m[1], m), types.of_type(m[1])))

    # A letter as a byte, and a byte as a letter.
    one = r"\s*\(\s*(\w+)\s*(\[[^\]]*\])?\s*\)"
    letter = lambda m: kind(m[1], m) == "char" if not m[2] else kind(m[1], m) in texty
    digits = r"(?!\s*-\s*(?:(?:Ord|Byte)\s*\(\s*'|\d|\$))"
    scan("char-as-byte", rf"\bByte{one}{digits}", letter)
    scan("char-as-byte", rf"(?:\b(?:xor|shl|and)|[+*\[])\s*Ord{one}{digits}", letter)
    scan("char-as-byte", rf"\bOrd{one}{digits}\s*(?:\b(?:xor|shl)\b|\*)", letter)
    scan("char-as-byte", r"\b(\w+)\s*:=\s*Ord\s*\(\s*(\w+)\s*\)\s*;",
         lambda m: kind(m[1], m) in ("byte", "bytes") and kind(m[2], m) == "char")
    scan("char-as-byte", rf"\b(?:Chr|Char){one}", lambda m: kind(m[1], m) == ("bytes" if m[2] else "byte"))
    scan("utf8-undone", r"\b(\w+)\s*:=\s*(?:UTF8Encode|AnsiToUtf8)\s*\(", lambda m: kind(m[1], m) == "text")

    constants = {m[1].lower() for m in re.finditer(r"\b(\w+)\s*=\s*'", code)}
    for match, parts in calls(code, r"\bCreateProcess"):
        inner = re.fullmatch(r"PChar\s*\(\s*(.*)\)", parts[1], re.I | re.S) if len(parts) > 1 else None
        command = (inner[1] if inner else parts[1]).strip() if len(parts) > 1 else ""
        if command.startswith("'") or command.lower() in constants:
            add("constant-command", match.start())

    # Addresses in 32 bits. A list may also hold plain numbers, put there with TObject(N) or Pointer(N).
    numbers_as_pointers = any(kind(m[1], m) == "int32" for m in re.finditer(
        r"\b(?:TObject|Pointer)\s*\(\s*(\w+)\s*\)", code, re.I))
    for match, parts in calls(code, rf"\b(?:{names})"):
        if len(parts) == 1 and (re.fullmatch(r"P(?:Ansi|Wide)?Char\s*\([^()]*(?:\([^()]*\))?[^()]*\)", parts[0], re.I)
                                or not numbers_as_pointers and (
                                    re.search(r"\.\s*(?:Data|Objects\s*\[[^\]]*\])$", parts[0], re.I)
                                    or (item := re.fullmatch(r"(\w+)\s*(?:\.\s*(?:Items|List)\s*)?\[[^\]]*\]", parts[0], re.I))
                                    and declared(code, item[1], "TList"))):
            add("pointer-cast", match.start())
    scan("pointer-cast", r"\bP(?:Integer|DWORD|Cardinal|Longint|LongWord)\s*\(\s*@\s*(?:\w+\s*\.\s*)*(\w+)\s*\)",
         lambda m: kind(m[1], m) in ("pointer", "object"))
    scan("pointer-cast", r"\b(\w+)\s*:=\s*\w+\s*\.\s*[LW]Param\s*;", lambda m: kind(m[1], m) == "int32")
    scan("pointer-cast", r"\b(\w+)\s*:=\s*(?:LoadLibrary|GetModuleHandle|GlobalAlloc|GlobalLock|VirtualAlloc|MapViewOfFile|"
                         r"LocalAlloc|HeapCreate)\w*\s*\(", lambda m: kind(m[1], m) == "int32")
    for match in re.finditer(rf"\bfunction\s+\w+\s*(?:\([^)]*\))?\s*:\s*(?:{names})\s*;(?:\s*\w+\s*;)*\s*external\b[^;]*;", code, re.I):
        if re.search(r"'(?:LoadLibrary|GetModuleHandle|GetProcAddress|GlobalAlloc|GlobalLock|LocalAlloc|VirtualAlloc|"
                     r"MapViewOfFile|HeapAlloc|HeapCreate)\w*'", text[match.start():match.end()], re.I):
            add("pointer-cast", match.start())
    # A size written as a number, for things that hold pointers.
    for match, parts in calls(code, r"\b(?:Move|FillChar|CompareMem|ZeroMemory|CopyMemory)|\.\s*(?:Read|Write|ReadBuffer|WriteBuffer)"):
        sizes = [p for p in parts if re.fullmatch(r"\d+", p) and int(p) % 4 == 0 and int(p)]
        if sizes and any(re.fullmatch(r"@?\s*(?:\w+\s*\.\s*)*\w+", p) and not p.isdigit()
                         and types.root(p, match.start()) in ("pointers", "object", "pointer") for p in parts):
            add("pointer-layout", match.start())
    to_pointer = "|".join(["PPointer", *(n for n, v in types.types.items() if re.fullmatch(r"\^\s*pointer", v, re.I))])
    for match in re.finditer(r"\bInc\s*\(\s*\w+\s*,\s*4\s*\)|\b(\w+)\s*:=\s*\1\s*\+\s*4\s*;", code, re.I):
        if re.search(rf"\b(?:{to_pointer})\s*\([^)]*\)\s*\^", types.routine(match.start()), re.I):
            add("pointer-stride", match.start())
    small = rf"(?:4|SizeOf\s*\(\s*(?:{names})\s*\))"
    for match, parts in calls(code, r"\bMove|\.\s*(?:Read|Write|ReadBuffer|WriteBuffer)"):
        if len(parts) > 1 and re.fullmatch(small, parts[-1], re.I) and any(
                re.fullmatch(r"\w+", p) and kind(p, match) in ("pointer", "object") for p in parts[:-1]):
            add("pointer-layout", match.start())
    for match in re.finditer(rf"\*\s*SizeOf\s*\(\s*(?:{names})\s*\)|\bSizeOf\s*\(\s*(?:{names})\s*\)\s*\*", code, re.I):
        line = code[code.rfind(";", 0, match.start()) + 1:code.find(";", match.start())]
        if any(kind(n, match) == "pointers" or re.fullmatch(r"PPointer\w*", n, re.I) for n in re.findall(r"\w+", line)):
            add("pointer-stride", match.start())
    for match in re.finditer(rf"\bfunction\s+(\w+)\s*\(\s*\w+\s*:\s*HWND\b[^)]*:\s*(?:{names})\b[^)]*\)[^;]*;\s*stdcall\s*;"
                             r"(?!\s*external)", code, re.I):
        # The number of the message and the time have 32 bits in Win64 too.
        others = re.sub(r"\b(?:[Au]?_?Msg|A?Message|(?:id)?Event|(?:dw)?Time)\s*:\s*\w+", "", match[0], flags=re.I)
        if re.search(rf":\s*(?:{names})\b", others[others.find("("):others.rfind(")")], re.I) and re.search(rf"@\s*{match[1]}\b", code):
            add("callback-32bit", match.start())

    # What Free Pascal does not show.
    for kinds, members in NEW_MEMBERS.items():
        for begin, body in with_bodies(code, kinds):
            for match in re.finditer(rf"(?<![\w.]){members}\b(?!\s*:=)" if "SizeOf" not in members else
                                     rf"(?<![\w.]){members}\s*\(", body, re.I):
                add("with-member", begin + match.start())
    inside = [(b, b + len(body)) for b, body in with_bodies(code, "TFormatSettings|FormatSettings")]
    scan("format-global", rf"(?<![\w.])(?:{OLD_GLOBALS})\b", lambda m: not re.search(
        rf"\b{m[0]}\s*(?:,\s*\w+\s*)*(?::(?!=)|\()|\bconst\b[^;]*\b{m[0]}\s*=", code, re.I)
        and not any(a <= m.start() < b for a, b in inside))
    scan("changed-type", r"\bTBookmarkStr\b")
    if re.search(r"\bSetMemoryManager\b", code, re.I):
        scan("changed-type", rf"\bfunction\s+\w+\s*\([^)]*\bSize\s*:\s*(?:{names})\b[^)]*\)\s*:\s*Pointer\b"
             r"(?!\s*;?\s*cdecl)")
    first = re.search(r"\{\$IFN?DEF\s+VER\d{2,3}\b", text, re.I)
    if first and not re.search(r"\bCompilerVersion\b|\bVER(?:2\d|3\d)0\b", text, re.I):
        add("version-check", first.start())
    scan("changed-type", rf"\bRealloc\s*\(\s*var\s+\w+\s*:\s*(?:{names})\s*\)[^;]*;\s*override\b")
    scan("changed-type", r"\bInterlocked(?:CompareExchange|Exchange)\s*\(\s*(\w+)", lambda m: kind(m[1], m) in ("pointer", "object"))
    if re.search(r"\bZLib\b", code, re.I):
        scan("changed-type", r"(?<!\w)(?:Dec|C)ompressBuf\s*\(")
    scan("changed-type", r"\b(\w+)\s*\.\s*Digits\s*\[", lambda m: declared(code, m[1], "TFloatRec"))
    scan("changed-type", r"\b(?:function|procedure)\s+\w+\s*\([^)]*\bBuffer\s*:\s*PChar\b[^)]*\)[^;]*;\s*override\b")


ADDRESS_FIELD = (r"\w*(?:Address|Addr|Ptr|Pointer|Handle|Wnd|Instance|Module|Affinity\w*|CpuMask|ProcessorMask|[WL]Param|"
                 r"ExtraInfo|UserData|Heap\w*ID)")
CARRIES_ADDRESS = r"(?:[wl]Param|(?:lp|dw|p)?(?:Param(?:eter)?|Data|User|UserData|Instance|Context|RefData)|CompletionKey)"


def win64_traps(text, code, types, names, add, scan):
    """Rules for 64 bits that came from the misses of evals/stress/blind2.txt and from ports in general."""
    kind = lambda name, match: types.of(name, match.start())

    # Handles in 32 bits. The handles of files and windows fit, but the address of a library and the value of failure do not.
    last = lambda expression: (re.search(r"(\w+)\s*(?:\[[^\]]*\])?$", expression.strip()) or [None, ""])[1]
    for match, parts in calls(code, r"(?<![\w.])(?:Windows\s*\.\s*)?(?:GetProcAddress|FreeLibrary|GetModuleFileName|LoadString|"
                                    r"LoadResource|FindResource|LoadBitmap|LoadIcon)"):
        if last(parts[0]) and kind(last(parts[0]), match) == "int32":
            add("handle-32bit", match.start())
    scan("handle-32bit", r"(?:\b\w+\s*\.\s*)*\b(\w+)\s*(?:=|<>|:=)\s*(?:Windows\s*\.\s*)?INVALID_HANDLE_VALUE\b",
         lambda m: kind(m[1], m) == "int32")
    scan("handle-32bit", r"\b(\w+)\s*(?:=|<>)\s*\$FFFFFFFF\b", lambda m: declared(code, m[1], r"THandle|HWND|HMODULE|HINST"))

    # Conditions from the time of 16 bits.
    for start, end in conditions(text):
        # Ported code asks for Win64 inside the condition, right after it, or right before it.
        if re.match(r"\{\$(?:IFN?DEF\s+WIN32\b|IF\b[^}]*\bDEFINED\s*\(\s*WIN32\b)", text[start:start + 200], re.I) and not (
                re.search(SIXTY_FOUR, text[start:end]) or re.match(rf"\s*\{{\$IF\w*\b[^}}]*{SIXTY_FOUR}", text[end:end + 200])
                or any(b <= start and not text[b:start].strip() and re.search(SIXTY_FOUR, text[a:b]) or a < start and end < b
                       and re.search(SIXTY_FOUR, text[a:start]) for a, b in conditions(text))):
            add("ifdef-win32", start)

    # Numbers that need the 80 bits of the old Extended.
    if not re.search(r"\bSetMXCSR\b", code, re.I):
        scan("fpu-word", r"\b(?:Set8087CW|Get8087CW|Default8087CW)\b")
    real = r"Extended|Double|Real|Single|TDateTime"
    scan("less-precision", r"\b(?:Trunc|Int|Frac)\s*\(\s*(?:\w+\s*\.\s*)*(\w+)(?:\s*\[[^\]]*\])?\s*\*\s*(?:1(?:0+)(?:\.0)?|[A-Z]\w*)\s*\)",
         lambda m: declared(code, m[1], real))
    for match in re.finditer(r"\b(?:Trunc|Round)\s*\(", code, re.I):
        body = types.routine(match.start())
        if re.search(r":\s*Extended\b", body, re.I) and re.search(r":\s*(?:Int64|Comp)\b", body, re.I) or (
                re.search(r"\b(?:Power|IntPower|Exp|Ln)\s*\(", body, re.I) and re.search(r"\bExtended\b", body, re.I)):
            add("less-precision", match.start())

    for match in re.finditer(r"\bP(?!Extended\b)\w+\s*\(\s*@\s*(\w+)|\babsolute\s+(\w+)", code, re.I):
        if declared(code, match[1] or match[2], r"(?:array\b[^;)]*\bof\s+)?Extended"):
            add("extended-size", match.start())

    # Records and tables whose size was counted by hand.
    for match in re.finditer(r"\bTMethod\s*\(", code, re.I):
        whole = code[code.rfind(";", 0, match.start()) + 1:code.find(";", match.start())]
        if re.search(r"(?<![\w$])8(?!\w)", whole):
            add("pointer-layout", match.start())
    records = {m[1].lower(): m for m in re.finditer(r"\b(\w+)\s*=\s*(?:packed\s+)?record\b(.*?)\bend\b", code, re.I | re.S)}
    addresses = lambda name: name in records and any(
        types.of_type(f[1]) in ("pointer", "pointers", "object") or re.fullmatch(r"P[A-Z]\w*", f[1])
        for f in re.finditer(r":\s*(\^?\w+)", records[name][2]))
    targets = {n: v.strip("^ \n").lower() for n, v in types.types.items() if v.startswith("^")}
    counted = {m[1].lower() for m in re.finditer(r"\b(\w+)\s*=\s*\d+\s*;", code)}
    by_hand = lambda expression: any(n.isdigit() and int(n) >= 4 or n.lower() in counted for n in re.findall(
        r"\*\s*(\w+)|\b(\d+)\s*\*", expression) for n in n if n)
    for match, parts in calls(code, r"\bP\w+"):
        target = targets.get(re.match(r"\w+", match[0])[0].lower(), "")
        if len(parts) == 1 and re.search(r"[+*]", parts[0]) and addresses(target) and by_hand(parts[0]):
            add("pointer-stride", match.start())
    for match, parts in calls(code, r"\b(?:GetMem|AllocMem|ReallocMem)"):
        target = targets.get((re.search(rf"\b{re.escape(last(parts[0]))}\s*:\s*(\w+)", code, re.I) or [0, ""])[1].lower(), "")
        if len(parts) == 2 and last(parts[0]) and addresses(target) and (
                by_hand(parts[1]) or parts[1].isdigit() or parts[1].lower() in counted):
            add("pointer-stride", match.start())
    # Pointers copied with the size of a number.
    tables = {n for n, v in types.types.items() if types.of_type(v) == "pointers"}
    tables |= {n for n, v in targets.items() if v in tables}
    if tables:
        table = re.compile(rf"(?:{'|'.join(map(re.escape, tables))})\b", re.I)
        holders = {n for n, places in declarations(code).items() if any(table.match(code, at) for _, at in places)}
        for match, parts in calls(code, r"\b(?:Move|FillChar|CompareMem|GetMem|ReallocMem|AllocMem)"):
            if any(last(p.rstrip("^ ")).lower() in holders for p in parts) and re.search(
                    rf"\bSizeOf\s*\(\s*(?:{names})\s*\)|(?<!\))\s*\*\s*4\b|\b4\s*\*(?!\s*SizeOf\b)|\bshl\s+2\b", ", ".join(parts), re.I):
                add("pointer-stride", match.start())
    to_pointer = "|".join(["PPointer", *(re.escape(n) for n, v in types.types.items() if re.fullmatch(r"\^\s*pointer", v, re.I))])
    for match in re.finditer(r"\bInc\s*\(\s*\w+\s*,[^;]*?(?:\*\s*4\b|\b4\s*\*|\bshl\s+2\b)", code, re.I):
        if re.search(rf"\b(?:{to_pointer})\s*\([^)]*\)\s*\^", types.routine(match.start()), re.I):
            add("pointer-stride", match.start())

    # A copy of a record of Windows, with numbers where Windows has addresses.
    imported = {w.lower() for m in re.finditer(r"\b(?:function|procedure)\b[^;(]*\(([^)]*)\)[^;]*;(?:\s*\w+\s*;)*\s*external\b",
                                              code, re.I) for w in re.findall(r":\s*(\w+)", m[1])}
    imported |= {targets[n] for n in imported if n in targets}
    for name, record in records.items():
        fields = [(n.strip(), f[2]) for f in re.finditer(r"((?:\w+\s*,\s*)*\w+)\s*:\s*(\w+)", record[2]) for n in f[1].split(",")]
        small = {n.lower() for n, kind_of in fields if types.of_type(kind_of) == "int32"}
        is_message = {"msg", "result"} <= small
        if is_message or name in imported and any(re.fullmatch(ADDRESS_FIELD, n, re.I) for n in small):
            add("pointer-layout", record.start())

    # Functions that Windows calls, and answers of Windows that hold an address.
    given_away = {m[1].lower(): m.start() for m in re.finditer(r"@\s*(\w+)", code)}       # the last place of each
    for match in re.finditer(r"\b(?:function|procedure)\s+(\w+)\s*\(([^)]*)\)[^;]*;\s*stdcall\s*;(?!\s*external)", code, re.I):
        if match[1].lower() in given_away and any(
                re.fullmatch(CARRIES_ADDRESS, n, re.I) and types.of_type(p[2]) == "int32"
                for p in re.finditer(r"((?:\w+\s*,\s*)*\w+)\s*:\s*(\w+)", match[2]) for n in re.findall(r"\w+", p[1])):
            add("callback-32bit", match.start())
    scan("pointer-cast", r"\b(\w+)\s*:=\s*(?:Send(?:Dlg(?:Item))?Message|\w+\s*\.\s*Perform)\s*\([^;]*\b\w+_GETITEMDATA\b",
         lambda m: kind(m[1], m) == "int32")
    scan("pointer-cast", rf"\b(?:{names})\s*\(\s*(?:\w+\s*\.\s*)*ScanLine\s*\[")
    classes = [re.escape(n) for n, v in types.types.items() if v.lower().startswith("class")]
    if classes:
        scan("pointer-cast", rf"\b(?:{'|'.join(classes)})\s*\(\s*(\w+)\s*\)", lambda m: kind(m[1], m) == "int32")

    first = re.search(r"\bvtInteger\b", code, re.I)
    if first and not re.search(r"\bvtInt64\b", code, re.I):
        add("int64-argument", first.start())
    # A routine declared between the heading of another one and its begin.
    body_at = getattr(re.search(r"\bimplementation\b", code, re.I), "start", lambda: 0)()
    heads = [(m.start(), m[0].lower()) for m in re.finditer(
        r"^(?:(?:class\s+)?(?:function|procedure)|constructor|destructor|end\s*[;.])", code, re.I | re.M)]
    for match in re.finditer(r"^[ \t]+(?:function|procedure)\s+(\w+)\s*(?:\([^)]*\))?[^;]*;(?!\s*(?:external|forward))", code, re.I | re.M):
        above = bisect_left(heads, (match.start(), ""))
        if above and not heads[above - 1][1].startswith("end") and match.start() > body_at and re.search(
                rf"@\s*{match[1]}\b", code[match.end():next((at for at, head in heads[above:] if not head.startswith("end")), len(code))], re.I):
            add("nested-callback", match.start())

    # Machine code written by hand: at least two instructions of the 32-bit processor.
    opcodes = list(re.finditer(r":=\s*\$(?:E8|E9|B8|B9|BA|C3|C2|68|59|58|FF25|EB)\s*;", code, re.I))
    if len({m[0].upper().replace(" ", "") for m in opcodes}) > 1:
        add("machine-code", opcodes[0].start())


SIXTY_FOUR = r"(?i:\b(?:WIN64|CPU64|CPUX64|CPUX86_64|CPU64BITS)\b)"


@lru_cache(maxsize=8)
def conditions(text):
    """Return (start, end) of each {$IFDEF} or {$IF}, up to and with its {$ENDIF}."""
    open_, found = [], []
    for match in re.finditer(r"\{\$(IFDEF|IFNDEF|IFOPT|IFEND|IF|ENDIF)\b[^}]*\}", text, re.I):
        if match[1].upper() not in ("IFEND", "ENDIF"):
            open_.append(match.start())
        elif open_:
            found.append((open_.pop(), match.end()))
    return sorted(found)


def not_in_win64(text):
    """The parts of a unit that Delphi does not read when it builds for Win64, because of a condition such as {$IFDEF CPUX86}."""
    spots, open_, start = [], [], None
    for match in re.finditer(r"\{\$(IFDEF|IFNDEF|IFOPT|IFEND|IF|ELSEIF|ELSE|ENDIF)\b\s*(\w*)[^}]*\}", text, re.I):
        word, name = match[1].upper(), match[2].upper()
        if word in ("IFDEF", "IFNDEF", "IFOPT", "IF"):
            only64, only32 = name in ("WIN64", "CPUX64", "CPU64", "CPUX86_64"), name in ("WIN32", "CPUX86", "CPU386", "CPU32")
            holds = None if word in ("IF", "IFOPT") or not (only64 or only32) else only64 == (word == "IFDEF")
            open_.append(holds)
        elif word == "ELSE" and open_:
            open_[-1] = None if open_[-1] is None else not open_[-1]
        elif word == "ELSEIF" and open_:
            open_[-1] = None
        elif word in ("ENDIF", "IFEND") and open_:
            open_.pop()
        out = any(holds is False for holds in open_)
        if out and start is None:
            start = match.end()
        elif not out and start is not None:
            spots.append((start, match.start()))
            start = None
    return spots


STREAM_NAMES = r"T(?:Custom)?(?:Memory|File|String|Handle|Resource|Bytes)?Stream"
LIST_NAMES = r"T(?:Object|Component|Class)?List"
# Members that a class of Delphi has now and did not have in Delphi 7, by the class of the variable.
MEMBERS_NOW = {STREAM_NAMES: r"ReadData|WriteData|ReadBufferData|WriteBufferData",
               r"TStrings|TStringList": r"IsEmpty|AddPair|LineBreak|Options|Encoding|DefaultEncoding|StrictDelimiter|WriteBOM|"
                                        r"TrailingLineBreak|OwnsObjects|UpdateCount|KeyNames",
               LIST_NAMES: r"IsEmpty|ExtractItem|RemoveItem|IndexOfItem|DoAction",
               r"T(?:\w*(?:Form|Panel|Edit|Memo|Label|Button|Image|Control|Grid|ListBox|ComboBox))":
                   r"Margins|Padding|Touch|AlignWithMargins|ExplicitWidth|ExplicitHeight|StyleName|CurrentPPI|ScaleFactor|IsDrawingLocked"}
# Every class has these from TObject, so inside a method they hide a routine of a unit.
OBJECT_NOW = r"UnitName|UnitScope|ToString|Equals|GetHashCode|QualifiedClassName|Disposed|CheckDisposed|DisposeOf"


def library_traps(code, types, add, scan):
    """Changes in the library of Delphi that compile, learned from the programs 01 to 30 of evals/blind."""
    kind = lambda name, match: types.of(name, match.start())
    for match in re.finditer(r"\bclass\s*\(\s*T(?:Custom)?(?:Memory|String|Bytes)Stream\s*\)(.*?)\bend\s*;", code, re.I | re.S):
        for method in re.finditer(r"\bfunction\s+(Read|Write)\s*\([^()]*:\s*(?:Longint|Integer)\s*\)[^;]*;\s*override\b", match[1], re.I):
            # Someone who overrides the new version too knows about it.
            if not re.search(rf"\bfunction\s+{method[1]}\s*\([^()]*:\s*(?:NativeInt|TNativeCount)\s*\)", match[1], re.I):
                add("stream-override", match.start(1) + method.start())
    own = lambda name: re.search(rf"\b(?:function|procedure|property)\s+(?:\w+\s*\.\s*)?{name}\b|\b{name}\s*(?:,\s*\w+\s*)*:(?!=)", code, re.I)
    for kinds, members in MEMBERS_NOW.items():
        for begin, body in with_bodies(code, kinds):
            for match in re.finditer(rf"(?<![\w.])(?:{members})\b", body, re.I):
                if own(match[0]):
                    add("new-member", begin + match.start())
    # With a field for the kind, only the variant that it names is used. Without one, the variants are meant to overlap.
    for match in re.finditer(r"\brecord\b(?:(?!\bend\b).)*?^\s*case\s+\w+\s+of\b(.*?)\bend\b", code, re.I | re.S | re.M):
        first = {types.of_type(f[1]) for f in re.finditer(r":\s*\(\s*\w+\s*(?:,\s*\w+\s*)*:\s*(\^?\w+)", match[1])}
        if "int32" in first and {"pointer", "object"} & first:
            add("overlay-32bit", match.start())
    scan("writer-text", r"\b(\w+)\s*\.\s*WriteString\s*\(", lambda m: declared(code, m[1], "TWriter"))
    scan("indy-text", r"\bAsHex\s*\(\s*(?:\w+\s*\.\s*)?HashValue\b")
    for match, parts in calls(code, r"\bHashStringAsHex"):
        if len(parts) == 1 and ":" not in parts[0]:
            add("indy-text", match.start())
    # The memory of a string, seen as a record.
    scan("string-bytes", r"\b(\w+)\s*:=\s*Pointer\s*\(\s*(\w+)\s*\)\s*;",
         lambda m: kind(m[2], m) == "text" and types.of(m[1], m.start()) == "pointer")
    # Without a type of its own, Power takes the version for Single when both numbers are Single.
    for match, parts in calls(code, r"\b(?:Power|IntPower)"):
        if all(re.fullmatch(r"\w+", p) and declared(code, p, "Single|Integer") or re.fullmatch(r"\d+", p) for p in parts) and any(
                declared(code, p, "Single") for p in parts):
            add("single-power", match.start())
    # The rest of a division of a very large number.
    scan("less-precision", r"\b(\w+)\s*-\s*(?:Int|Trunc)\s*\(\s*\1\s*/\s*\w+\s*\)\s*\*", lambda m: declared(code, m[1], "Extended"))
    # A size of 4 that has a name, or that divides the largest array.
    four = "|".join(["4", *(m[1] for m in re.finditer(r"\b(\w+)\s*=\s*4\s*;", code))])
    scan("pointer-stride", r"\barray\s*\[\s*\w+\s*\.\.\s*MaxInt\s+div\s+4\b[^\]]*\]\s*of\s+(\w+)",
         lambda m: types.of_type(m[1]) in ("pointer", "object"))
    for match, parts in calls(code, r"\b(?:Move|GetMem|ReallocMem|AllocMem|FillChar)"):
        names = [n for p in parts for n in re.findall(r"\w+", p)]
        if re.search(rf"\*\s*(?:{four})\b", parts[-1]) and any(points_at_pointers(types, n, match.start()) for n in names):
            add("pointer-stride", match.start())


def points_at_pointers(types, name, position):
    """Is this a variable for a pointer to an array of pointers or objects?"""
    for _, at in declarations(types.code).get(name.lower(), ()):
        target = types.types.get(types.TYPE.match(types.code, at)[0].strip().lower(), "")
        if target.startswith("^") and types.of_type(types.types.get(target.strip("^ ").lower(), "")) == "pointers":
            return True
    return False


def library_across(codes, uses, shared, found):
    """The same changes, where the declaration is in another unit. found(file, rule, position) takes each one."""
    overloads, everywhere = {}, "\n".join(codes.values())
    for match in re.finditer(r"\b(?:function|procedure|constructor)\s+(?:\w+\s*\.\s*)?(\w+)\s*\(([^)]*)\)[^;]*;\s*overload\b", everywhere, re.I):
        kinds = [p[1].lower() for part in match[2].split(";") for p in [re.search(r":\s*(\w+)", part) or ("", "")]
                 for _ in part.split(":")[0].split(",")]
        overloads.setdefault(match[1].lower(), set()).add(tuple(kinds))
    choices = {}
    for name, forms in overloads.items():
        for at in range(max(map(len, forms))):
            kinds = {form[at] for form in forms if len(form) > at}
            if kinds & {"integer", "longint", "cardinal"} and kinds & {"int64", "currency", "double", "extended", "single", "variant", "real"}:
                choices.setdefault(name, set()).add(at)
    # A Variant keeps the kind of the number, and code that asks for varInteger does not know varInt64.
    # Routines of the project that take the address of bytes and their number.
    takers = {m[1].lower() for m in re.finditer(r"\b(?:function|procedure)\s+(?:\w+\s*\.\s*)?(\w+)\s*\([^()]*:\s*(?:Pointer|PByte|PByteArray)\b[^()]*;"
                                                r"[^()]*:\s*(?:Integer|Longint|Cardinal|LongWord|DWORD|Int64)\b[^()]*\)(?![^;]*;[^;]*\bexternal\b)", everywhere, re.I)}
    knows = re.search(r"\bvarInt64\b|\bVarIsNumeric\b|\bVarIsOrdinal\b", everywhere, re.I)
    for match in () if knows else re.finditer(r"\b(?:function|procedure)\s+(?:\w+\s*\.\s*)?(\w+)\s*\(([^)]*:\s*Variant\b[^)]*)\)", everywhere, re.I):
        spread = [part for part in match[2].split(";") for _ in part.split(":")[0].split(",")]
        choices.setdefault(match[1].lower(), set()).update(n for n, part in enumerate(spread) if re.search(r":\s*Variant\b", part, re.I))
    lists = {m[1].lower() for m in re.finditer(rf"\b(\w+)\s*=\s*class\s*\(\s*{LIST_NAMES}\s*\)", everywhere, re.I)
             if not re.search(r"\bproperty\s+Count\b", re.split(r"\bend\s*;", everywhere[m.end():m.end() + 20000], maxsplit=1, flags=re.I)[0], re.I)}
    globals_now = {m[1].lower() for c in codes.values() for m in re.finditer(rf"^(?:function|procedure)\s+({OBJECT_NOW})\b", c, re.I | re.M)}
    types_now = {m[1].lower(): f.stem.lower() for f, c in codes.items() for m in re.finditer(
        rf"\b({'|'.join(TYPES_NOW)})\s*=\s*(?!\s*System)", re.split(r"\bimplementation\b", c, maxsplit=1, flags=re.I)[0], re.I)}
    # The overloads of TStream, unless the project has a routine with the same name.
    streams = {n for n in ("writedata", "writebufferdata") if not re.search(rf"\b(?:function|procedure)\s+(?:\w+\s*\.\s*)?{n}\b", everywhere, re.I)}
    for full, code in codes.items():
        types = None
        for match, parts in calls(code, r"\b(?:" + "|".join(map(re.escape, takers)) + ")") if takers else ():
            texts = [p for p in parts if re.fullmatch(r"(?:Pointer|PByte)\s*\([^()]*\)|@\s*\w+\s*\[\s*1\s*\]", p, re.I)]
            if len(parts) > 1 and texts and not TWO_BYTES.search(",".join(parts)):
                types = types or Types(code, INT32, shared.part(code))
                if any(types.root(p, match.start()) == "text" for p in texts) and not any(types.set_in_bytes(p, match.start()) for p in parts):
                    found(full, "string-bytes", match.start())
        for match, parts in calls(code, r"\b(?:" + "|".join([*map(re.escape, choices), *streams]) + ")"):
            name = re.match(r"\w+", match[0])[0].lower()
            for at, part in enumerate(parts):
                holder = re.fullmatch(r"(?:\w+\s*\.\s*)*(\w+)\s*\.\s*Count", part, re.I)
                if holder and at in choices.get(name, {0} if name in streams else ()):
                    types = types or Types(code, INT32, shared.part(code))
                    declaration = types.declaration(holder[1], match.start()).lower()
                    if re.fullmatch(LIST_NAMES, declaration, re.I) or declaration in lists:
                        found(full, "count-64bit", match.start())
        if globals_now:
            methods = [(m.start(), m[1]) for m in re.finditer(r"^(?:class\s+)?(?:function|procedure|constructor|destructor)\s+(\w+\s*\.)?", code, re.I | re.M)]
            # A variable or a method with this name is what the code means there.
            here = [n for n in globals_now if not re.search(rf"\b{n}\s*(?:,\s*\w+\s*)*:(?!=)|^[ \t]+(?:function|procedure)\s+{n}\b", code, re.I | re.M)]
            for match in re.finditer(rf"(?<![\w.])(?:{'|'.join(here)})\b", code, re.I) if here else ():
                above = bisect_left(methods, (match.start(),))
                if above and methods[above - 1][1] and not re.search(r"\b(?:function|procedure)\s+$", code[max(0, match.start() - 30):match.start()], re.I):
                    found(full, "new-member", match.start())
        for name, unit in types_now.items():
            order = uses[full]
            if unit in order and any(u in order and order.index(u) > order.index(unit) for u in TYPES_NOW[name]):
                for match in re.finditer(rf"(?<![\w.]){name}\b", code, re.I):
                    found(full, "new-type", match.start())


TYPES_NOW = {"tbytes": ("sysutils",), "tencoding": ("sysutils",), "tstringbuilder": ("sysutils",), "tproc": ("sysutils",), "tfunc": ("sysutils",),
             "tstreamreader": ("classes",), "tstreamwriter": ("classes",), "tstringreader": ("classes",), "tstringwriter": ("classes",),
             "ttextreader": ("classes",), "ttextwriter": ("classes",), "tbytesstream": ("classes",), "tbinaryreader": ("classes",),
             "tbinarywriter": ("classes",), "tpath": ("ioutils",), "tfile": ("ioutils",), "tdirectory": ("ioutils",)}


def kinds_of_string(code, add):
    """Code that chooses by the kind of a value, and does not know the string of Delphi 2009."""
    for old, new in ((r"vt(?:AnsiString|String|PChar)", r"vtUnicodeString"),
                     (r"var(?:String|OleStr)", r"var(?:UString|TypeMask\s*=\s*0)"), (r"tkL?String", r"tkUString")):
        first = re.search(rf"\b{old}\b", code, re.I)
        if first and not re.search(rf"\b{new}\b", code, re.I):
            # varString also names the kind that VarAsType or a table of columns wants, which still works.
            if old.startswith("var") and not re.search(r"\bvarString\b", code, re.I):
                continue
            if old.startswith("var") and not re.search(
                    r"\b(?:VarType|VType)\b", code, re.I):
                continue
            add("new-string-kind", first.start())


def analyze(text, aliases=INT32, shared=None):
    return list(findings_of(text, frozenset(aliases), shared and shared.part(blank(text))))


@lru_cache(maxsize=8192)     # one session asks for the same unchanged units again and again
def findings_of(text, aliases, shared=None):
    code = blank(text)
    lines = text.split("\n")
    ends = [m.start() for m in re.finditer("\n", code)]
    found = {}

    left_out = not_in_win64(text)

    def add(rule, position):
        if RULES[rule][0] == "win64" and rule != "ifdef-win32" and any(a <= position < b for a, b in left_out):
            return
        line = bisect_left(ends, position) + 1
        found.setdefault((line, rule), Finding(rule, line, lines[line - 1].strip()))

    def scan(rule, pattern, when=lambda match: True):
        for match in re.finditer(pattern, code, re.I):
            if when(match):
                add(rule, match.start())

    io = r"\b(?:Read|Write|ReadBuffer|WriteBuffer|BlockRead|BlockWrite)\s*\("
    types = Types(code, aliases, shared)
    root = lambda expression, match: types.root(expression, match.start())
    unlike_text = {"bytes", "array", "short text", "record", "pointers", "ansi"}
    one_item = re.compile(r"\bSizeOf\s*\(\s*(?:(?:Wide)?Char|(\w+)\s*\[\s*\w+\s*\])\s*\)", re.I)
    # The size of one letter, and not that of one byte.
    scaled = SimpleNamespace(search=lambda part: any(not m[1] or types.of(m[1], len(code)) != "bytes" for m in one_item.finditer(part)))

    def in_bytes(expression, match):
        """Is this size already multiplied by SizeOf(Char), here or where its variable was set?"""
        if scaled.search(expression):
            return True
        name = re.fullmatch(r"\w+", expression.strip())
        sets = name and re.findall(rf"\b{name[0]}\s*:=\s*([^;]*);", types.routine(match.start()), re.I)
        return bool(sets) and bool(scaled.search(sets[-1]))

    old_bytes = lambda m: not scaled.search(m[0] + code[m.end():code.find(";", m.end())]) and (lambda m: (name := re.search(r"(\w+)\[1\]", m[0])) is None or types.of(
        name[1], m.start()) in ("text", "chars", "unknown") and not declared(
        code, name[1], "AnsiString|RawByteString"))(m)
    scan("string-bytes", io + r"[^;]*?(?:\w+\[1\]|PChar\s*\()", old_bytes)
    for match, given in calls(code, r"\.\s*(?:Read|Write|ReadBuffer|WriteBuffer)|"
                                    r"\bBlock(?:Read|Write)"):
        data = given[1:2] if match[0].lower().startswith("block") else given[:1]
        if len(given) > 1 and data and root(data[0], match) in ("text", "chars", "pchar") and not in_bytes(
                given[2 if match[0].lower().startswith("block") and len(given) > 2 else 1], match):
            add("string-bytes", match.start())
        elif len(given) > 1 and data and re.fullmatch(rf"1|SizeOf\s*\(\s*{re.escape(data[0])}\s*\)", given[-1], re.I) and root(
                data[0], match) == "char":
            add("string-bytes", match.start())      # one letter of a file or a device
    for match, given in calls(code, r"\b(?:Move|FillChar|GetMem|ReallocMem|CompareMem)"):
        whole = ", ".join(given)
        kinds = {root(g, match) for g in given[:1 if "fill" in match[0].lower() else 2]}
        if scaled.search(whole) or in_bytes(given[1 if "fill" in match[0].lower() or "mem" in match[0].lower()
                                                  and "compare" not in match[0].lower() else -1] if len(given) > 1 else "", match):
            continue
        if re.search(r"\bLength\s*\(|\w\[1\]", whole, re.I) and not kinds <= unlike_text:
            add("char-count", match.start())
        elif kinds & {"text", "chars", "pchar"}:
            # Clearing a whole array to zero is fine; filling it with a character is not.
            full = re.search(r"\bSizeOf\s*\(", whole, re.I)
            if not full or ("fill" in match[0].lower() and given[-1] not in ("0", "#0")):
                add("char-count", match.start())
    scan("char-count", r"\bSizeOf\s*\(\s*(\w+)\s*\)\s*-\s*1\b",
         lambda m: types.of(m[1], m.start()) == "chars")
    scan("char-count", r"\b(?:StrLCopy|StrPLCopy|SetString|StrLCat)\s*\([^;]*\bSizeOf\s*\([^;]*",
         lambda m: not re.search(r"\bPAnsiChar\b", m[0], re.I) and not scaled.search(m[0]) and types.of(
             re.search(r"\(\s*(?:\w+\s*\.\s*)*(\w+)", m[0])[1], m.start()) not in ("ansi", "bytes"))
    scan("char-count", r"\bPChar\s*\(\s*(\w+)\s*\)\s*,\s*Length\s*\(\s*\1\b")
    scan("char-as-byte", r"\bOrd\s*\(\s*(\w+)\s*\[[^\]]*\]\s*\)(?!\s*-\s*(?:Ord\s*\(\s*'|\d|\$))",
         lambda m: not declared(code, m[1], "AnsiString"))
    scan("char-as-byte", r"\b(\w+)\s*:=\s*(\w+\s*\([^;]*\))\s*;",
         lambda m: types.of(m[1], m.start()) == "bytes" and root(m[2], m) == "text")
    scan("char-as-byte", r"\bPByte\s*\(\s*(?:PChar\s*\(|@?\w+\[1\])")
    scan("char-as-byte", r"\bin\s*\[\s*(?:'|#)[^\]]*\]", lambda m: re.search(
        r"[^\x00-\x7f]|#(?:\$[89a-f]\w|1[3-9]\d|12[89]|2\d\d)", text[m.start():m.end()], re.I))
    scan("pchar-step", r"\bPChar\s*\(\s*(\w+)", lambda m: declared(code, m[1], "Pointer"))
    scan("pchar-step", r"\bPChar\s*\(\s*\w+\s*\)\s*[-+]")
    for match, given in calls(code, r"\bPChar"):
        if root(given[0], match) in {"pointer"} | unlike_text:
            add("pchar-step", match.start())
    scan("pchar-step", r"\b(\w+)\s*:\s*PChar\b",
         lambda m: re.search(rf"\bInc\s*\(\s*{m[1]}\s*,|\b{m[1]}\s*\+", code, re.I))
    # The low bits of an address are the same in 32 bits.
    low_bits = lambda end: re.match(r"\s*\)*\s*(?:and\s+(?:(?:\d{1,3}|\$[0-9a-f]{1,3})\b|\(\s*\w+\s*-\s*1\s*\))|mod\s+\w+)", code[end:end + 40], re.I)
    pointers = lambda name: name.lower() == "self" or declared(code, name, OBJECTS)
    names = "|".join(sorted(map(re.escape, aliases), key=len, reverse=True))
    apart = [(m.start(), m.end()) for m in re.finditer(
        rf"\b(?:{names})\s*\([^()]*(?:\([^()]*\))?[^()]*\)\s*-\s*(?:{names})\s*\(", code, re.I)]
    # The difference of two addresses in the same block is right even when both are cut.
    together = lambda position: any(a <= position < b for a, b in apart)
    scan("pointer-cast", rf"\b(?:{names})\s*\(\s*@?(\w+)\s*\)",
         lambda m: ("@" in m[0] or pointers(m[1])) and not low_bits(m.end()) and not together(m.start()))
    scan("pointer-cast", r"\bPointer\s*\(\s*(\w+)",
         lambda m: m[1].lower() not in {"nil", "nativeint", "nativeuint"} and not pointers(m[1])
         and types.of(m[1], m.start()) in ("int32", "unknown") and not re.search(
             r"(?:\.\s*(?:Add|AddObject|Insert|InsertObject)\s*\([^;]*|\.\s*Data\s*:=\s*|\bObjects\s*\[[^\]]*\]\s*:=\s*)$",
             code[code.rfind(";", 0, m.start()) + 1:m.start()], re.I))
    for match, given in calls(code, rf"\b(?:{names})"):
        close = code.find(")", match.end() + len(given[0]) - 1) + 1
        if len(given) == 1 and (root(given[0], match) in ("pointer", "object")
                                and not given[0].endswith("^")) and not low_bits(close) and not together(match.start()):
            add("pointer-cast", match.start())
    scan("pointer-cast", rf"\b\w+\s*:\s*(?:{names})\s+absolute\s+(\w+)",
         lambda m: types.of(m[1], m.start()) in ("pointer", "object"))
    scan("extended-size", r"\bSizeOf\s*\(\s*(\w+)\s*\)", lambda m: "extended" in (
        types.of(m[1], m.start()), types.of_type(m[1])))
    for match in re.finditer(r"\*\s*4\b|\b4\s*\*(?!\s*SizeOf\b)|\bshl\s+2\b", code, re.I):
        if re.search(r"\bSizeOf\s*\(\s*\w+\s*\)\s*$", code[:match.start()], re.I):
            continue        # four items, not four bytes
        body = types.routine(match.start())
        if re.search(r"\bPPointer\w*\b", body, re.I) or any(
                types.of(n, match.start()) == "pointers" for n in set(re.findall(r"\w+", body))):
            add("pointer-stride", match.start())
    scan("tag-32bit", r"\b(\w+)\s*:=\s*[\w.]*\.Tag\b", lambda m: declared(code, m[1], names))
    # A number written to Tag is safe, unless the unit also holds addresses in numbers.
    if re.search(rf"\b(?:{names}|NativeInt|NativeUInt)\s*\(\s*(?:@|Self\b|Pointer\b)|\bPointer\s*\(", code, re.I):
        scan("tag-32bit", r"\.Tag\s*:=\s*(\w+)\s*;", lambda m: declared(code, m[1], names))
    scan("list-type", r"\b[PT](?:Pointer|StringItem)List\b",
         lambda m: m[0].lower() not in types.types)
    scan("list-type", r"\.\s*List\s*\^\s*\[")
    scan("inline-asm", r"\basm\b")
    newer_traps(text, code, types, aliases, add, scan)
    win64_traps(text, code, types, names, add, scan)
    kinds_of_string(code, add)
    library_traps(code, types, add, scan)
    # A style or a number is no address, and only a variable or a value that may hold one is worth a look.
    for match, parts in calls(code, r"\b[GS]et(?:Window|Class)Long[AW]?"):
        if len(parts) < 2 or not re.fullmatch(r"GWL_(?:STYLE|EXSTYLE|ID)|GCL_(?:STYLE|CB\w+)", parts[1], re.I):
            add("window-long", match.start())
    scan("bde", r"\b(?:DBTables|BDE)\s*[,;]")
    scan("char-layout", r"\barray\s*\[\s*Char\s*\]")
    for record in re.finditer(r"(\bpacked\s+)?\brecord\b(.*?)\bend\b", code, re.I | re.S):
        goes = record[1] or leaves_memory(code, record)
        if not goes:
            continue
        for field in re.finditer(r":\s*(string\s*\[|array\b[^;]*|\^?\w+)", record[2], re.I):
            kind = types.of_type(field[1])
            rule = {"char": "char-layout", "chars": "char-layout", "pointer": "pointer-layout",
                    "pointers": "pointer-layout", "extended": "extended-size"}.get(kind)
            if record[1] and (kind in ("object", "text") or re.fullmatch(r"T\w+Event", field[1])):
                rule = "pointer-layout"     # only packed records are likely to be stored
            if rule and not (goes == "dll" and rule == "pointer-layout"):
                add(rule, record.start(2) + field.start())
        for rule, pattern in (("char-layout", r"\bof\s+Char\b|:\s*Char\b"),
                              ("pointer-layout", r":\s*(?:Pointer|P[A-Z]\w*)\s*;")):
            if goes == "dll" and rule == "pointer-layout":
                continue
            for field in re.finditer(pattern, record[2], re.I if rule == "char-layout" else 0):
                add(rule, record.start(2) + field.start())
    return [found[key] for key in sorted(found)]


@lru_cache(maxsize=4096)
def used_units(text):
    units = []
    text = re.sub(r"\{\$[^}]*\}|\(\*\$.*?\*\)", ",", text, flags=re.S)      # {$IFDEF A}One{$ELSE}Two{$ENDIF} names two units
    for clause in re.findall(r"\buses\b(.*?);", blank(text), re.I | re.S):
        for item in clause.split(","):
            words = item.split()
            if words:
                units.append(words[0])
    return tuple(units)


# Kinds of trap that Free Pascal cannot show, so a pass there proves nothing about them.
HIDDEN = ("rtl", "delphi")
IN_SYSTEM = r"UpCase"
IN_TWO_UNITS = (r"Str(?:Alloc|BufSize|Cat|Comp|Copy|Dispose|ECopy|End|IComp|LCat|LComp|LCopy|Len|LIComp|"
                r"Lower|Move|New|Pas|PCopy|PLCopy|Pos|RScan|Scan|Upper)")
ANSI = r"AnsiString|RawByteString|AnsiChar|PAnsiChar|array\b[^;)]*\bof\s+AnsiChar"
EAST_ASIAN = re.compile(r"RKSJ|\bGBK?-EUC|\b(?:SHIFTJIS|GB2312|HANGEUL|HANGUL|CHINESEBIG5)_CHARSET\b", re.I)
# Between two commas it is an entry of a table, such as the widths of a font, and not a code page.
# The last entry of a table still looks like an argument, and then the warning is missed.
EAST_ASIAN_PAGE = re.compile(r"(?<!\w)(?:932|936|949|950|54936)\b(?!\s*,)|"
                             r"(?:=|\()\s*(?:932|936|949|950|54936)\b")


def across_units(texts):
    """Find traps that one unit alone does not show. Return the findings of each file that has any."""
    codes = {f: blank(t) for f, t in texts.items()}
    units = {f.stem.lower(): f for f in texts if f.suffix.lower() == ".pas"}
    uses = {f: {u.split(".")[-1].lower() for u in used_units(t)} for f, t in texts.items()}
    overload = re.compile(rf"\bfunction\s+({IN_SYSTEM})\b[^;(]*(?:\([^)]*\))?[^;]*;\s*overload\b", re.I)
    own = {f: {m[1].lower() for m in overload.finditer(c)} for f, c in codes.items()}
    public = {f: {m[1].lower() for m in overload.finditer(re.split(r"\bimplementation\b", c, maxsplit=1,
                                                                 flags=re.I)[0])} for f, c in codes.items()}
    east_asian = (any(EAST_ASIAN.search(t) for t in texts.values())
                  and not any(EAST_ASIAN_PAGE.search(c) for c in codes.values()))
    masked = not any(re.search(r"\b(?:SetExceptionMask|Set8087CW|SetMXCSR)\b", c, re.I) for c in codes.values())
    found, library = {}, {}
    order = {f: [u.split(".")[-1].lower() for u in used_units(t)] for f, t in texts.items()}
    library_across(codes, order, shared_by(tuple(texts.values())), lambda full, rule, at: library.setdefault(full, []).append((rule, at)))
    for full, code in codes.items():
        spots = library.get(full, [])
        if masked:
            spots += [("float-mask", m.start()) for m in re.finditer(
                r"\bon\s+(?:\w+\s*:\s*)?(?:EZeroDivide|EInvalidOp|EOverflow|EUnderflow|EMathError)\b", code, re.I)]
            spots += [("float-mask", m.end() - 6) for m in re.finditer(
                r"\btry\b(?:(?!\b(?:try|finally|except)\b).)*?(?:/\s*(?![\s\d.])|\b(?:Ln|Sqrt|Exp|Power|Log10|Log2)\s*\()(?:(?!\b(?:try|finally|except)\b).)*?\bexcept\b(?!\s*on\b)",
                code, re.I | re.S)]
        names = own[full].union(*(public[units[u]] for u in uses[full] if u in units))
        if names:
            for match in re.finditer(rf"(?<![\w.])(?:{'|'.join(names)})\s*\(", code, re.I):
                if not re.search(r"\bfunction\s+$", code[:match.start()][-40:], re.I):
                    spots.append(("system-overload", match.start()))
        if {"sysutils", "ansistrings"} <= uses[full]:
            for match, given in calls(code, rf"(?<![\w.]){IN_TWO_UNITS}"):
                whole = ", ".join(given)
                if re.search(r"\bP?Ansi(?:Char|String)\b", whole, re.I) or any(
                        declared(code, name, ANSI) for name in set(re.findall(r"[A-Za-z_]\w*", whole))):
                    spots.append(("two-units", match.start()))
        if east_asian:
            spots += [("one-codepage", m.start()) for m in re.finditer(r"\bAnsiString\s*\(", code, re.I)]
        if spots:
            lines = texts[full].split("\n")
            places = sorted({(code.count("\n", 0, at) + 1, rule) for rule, at in spots})
            found[full] = [Finding(rule, n, lines[n - 1].strip()) for n, rule in places]
    return found


# Most certain first. The rules left out stay true after a correct migration, so they would be noise.
LEFT = ("system-overload", "two-units", "format-global", "changed-type", "version-check", "list-type", "with-member", "float-mask", "dll-text",
        "one-codepage", "pointer-cast", "handle-32bit", "int64-argument", "nested-callback", "ifdef-win32", "callback-32bit", "tag-32bit", "window-long", "pointer-stride", "utf8-undone", "new-string-kind",
        "count-64bit", "new-member", "new-type", "stream-override", "single-power", "overlay-32bit", "writer-text", "indy-text",
        "machine-code", "constant-command", "pchar-step", "string-bytes", "char-count", "char-as-byte")
MAX_LEFT = 25


def risks_left(project, seeds):
    """Return what the rules still find in the given units and in the units related to them."""
    texts = {f: project.read(f).text for f in project.files({".pas", ".dpr", ".inc"})}
    units = {f.stem.lower(): f for f in texts if f.suffix.lower() == ".pas"}
    uses = {f: [units[u.lower()] for u in used_units(t) if u.lower() in units]
            for f, t in texts.items()}
    related, level = {f: "tested" for f in seeds}, list(seeds)
    while level:        # nearest units first
        level = [u for u in dict.fromkeys(u for f in level for u in uses.get(f, ()))
                 if u not in related]
        related |= {u: "used by the tested code" for u in level}
    given = [f for f in seeds if f.suffix.lower() == ".pas"]
    for full in texts:
        if full.suffix.lower() == ".pas" and set(uses[full]) & set(given):
            related.setdefault(full, "uses a tested unit")
    tag = re.compile(r"\.Tag\b", re.I)
    if any(tag.search(blank(texts[f])) for f in given):
        for full, text in texts.items():
            if full.suffix.lower() == ".pas" and tag.search(blank(text)):
                related.setdefault(full, "also uses Tag, like a tested unit")
    aliases, rows, wider = int32_aliases(texts.values()), [], across_units(texts)
    shared = shared_by(tuple(texts.values()))
    for full, relation in related.items():
        if full.suffix.lower() != ".pas":
            continue
        lines = {}
        for finding in analyze(texts[full], aliases, shared) + wider.get(full, []):
            lines.setdefault(finding.rule, []).append(finding.line)
        rows += [{"file": project.name(full), "relation": relation, "rule": rule,
                  "lines": lines[rule]} for rule in LEFT if rule in lines]
    # What Free Pascal cannot show comes first, because no test here can find it.
    hidden = lambda row: RULES[row["rule"]][0] in HIDDEN
    rows.sort(key=lambda row: not hidden(row))
    shown = rows[:MAX_LEFT]
    rules = dict.fromkeys(row["rule"] for row in shown)
    result = {"places": shown, "why": {r: RULES[r][2] for r in rules}, "how_to_fix": {r: FIX[r] for r in rules}}
    if len(rows) > MAX_LEFT:
        result["not_listed"] = len(rows) - MAX_LEFT
    return result, sorted({row["file"] for row in rows if hidden(row)})


def grouped(findings):
    """Say once for each rule why it matters and what to do, and then list its lines."""
    groups = {}
    for f in findings:
        kind, since, why, source = RULES[f.rule]
        group = groups.setdefault(f.rule, {"rule": f.rule, "kind": kind, "breaks_since": since, "why": why,
                                           "how_to_fix": FIX[f.rule], "source": source, "lines": []})
        group["lines"].append(f"{f.line}: {f.code[:160]}")
    order = {rule: n for n, rule in enumerate(LEFT)}
    return sorted(groups.values(), key=lambda g: order.get(g["rule"], len(order)))


MAX_UNITS = 60
MAX_WITH_CODE = 60       # more findings than this would fill the answer


def overview(project):
    """The findings of every unit in few words, so that nobody has to guess which unit to read first."""
    texts = {f: project.read(f).text for f in project.files({".pas", ".dpr", ".inc"})}
    aliases, wider, rows, clean = int32_aliases(texts.values()), across_units(texts), [], []
    shared = shared_by(tuple(texts.values()))
    for full, text in texts.items():
        lines = {}
        for f in analyze(text, aliases, shared) + wider.get(full, []):
            lines.setdefault(f.rule, []).append(f)
        if lines:
            rows.append({"file": project.name(full), "rules": lines})
        else:
            clean.append(project.name(full))
    rows.sort(key=lambda row: -sum(len(v) for v in row["rules"].values()))
    shown = rows[:MAX_UNITS]
    rules = list(dict.fromkeys(r for row in shown for r in row["rules"]))
    whole = sum(len(places) for row in shown for places in row["rules"].values()) <= MAX_WITH_CODE
    for row in shown:
        row["rules"] = {r: [f"{f.line}: {f.code[:120]}" if whole else f.line for f in places] for r, places in row["rules"].items()}
    result = {"units_with_findings": shown, "why": {r: RULES[r][2] for r in rules}}
    if whole:
        result["how_to_fix"] = {r: FIX[r] for r in rules}
    result |= {"no_pattern_found": clean[:MAX_UNITS],
               "note": ("Each place has its line and code. " if whole else "Numbers are lines. Analyze each of these units for the "
                        "code and how to correct it. ") + "Correct all that your task covers. The rules know only common patterns, so "
                       "read the units under no_pattern_found too, line by line: a trap without a warning is the one that gets missed."}
    if large := project.too_large():
        result["not_read_because_too_large"] = large
    if letters := project.broken_letters():
        result["broken_letters"] = letters
    if max(len(rows), len(clean)) > MAX_UNITS:
        result["not_listed"] = max(0, len(rows) - MAX_UNITS) + max(0, len(clean) - MAX_UNITS)
    return result


def report(project, relative):
    full = project.find(relative, {".pas", ".dpr", ".inc"})
    texts = {f: project.read(f).text for f in project.files({".pas", ".dpr", ".inc"})}
    text = texts.get(full) or project.read(full).text
    aliases = int32_aliases(texts.values())
    shared = shared_by(tuple(texts.values()))
    findings = analyze(text, aliases, shared) + across_units(texts | {full: text}).get(full, [])
    findings.sort(key=lambda finding: finding.line)
    unit = full.stem.lower()
    wanted = {u.lower() for u in used_units(text)}
    others = {f: t for f, t in texts.items() if f != full}
    result = {
        "file": project.name(full),
        "findings": grouped(findings),
        "uses_from_project": [project.name(f) for f in others if f.stem.lower() in wanted],
        "used_by": [project.name(f) for f, t in others.items()
                    if unit in {u.lower() for u in used_units(t)}],
    }
    ansi = sorted({code.count("\n", 0, m.start()) + 1 for code in [blank(text)]
                   for m in re.finditer(r"\bAnsiString\b(?!\s*\(\s*\d)", code, re.I)})
    if ansi:
        result["ansi_text"] = {"lines": ansi[:30], "note": "AnsiString without a code page follows the machine, as in "
                               "Delphi 7. If this text goes to a file or a device, check which code page the reader "
                               "expects, and name it: type TText1252 = type AnsiString(1252)."}
    risks = lambda t: sorted({x.rule for x in analyze(t, aliases, shared)})
    inherited = {project.name(f): risks(t) for f, t in others.items() if f.stem.lower() in wanted}
    result["risks_in_used_units"] = {name: rules for name, rules in inherited.items() if rules}
    if re.search(r"\.Tag\b", blank(text), re.I):
        # These units may share a convention without using each other, so show their risks too.
        result["also_use_tag"] = {project.name(f): risks(t) for f, t in others.items()
                                  if re.search(r"\.Tag\b", blank(t), re.I)}
    result["note"] = ("Pattern matching only. No findings does not mean safe. Search the "
                      "project for file formats, protocols and conventions before editing.")
    return result
