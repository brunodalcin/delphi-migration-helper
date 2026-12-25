"""Find code that Unicode strings or 64-bit pointers may break.

This is pattern matching, not a compiler. It points at lines worth reading; it neither
proves a bug nor proves that unflagged code is safe.
"""
import re
from dataclasses import dataclass
from functools import lru_cache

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
    "bde": "Tell the user. Replacing the BDE is a project of its own.",
}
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


@lru_cache(maxsize=4096)     # one report needs the same text many times, and libraries are large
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


def declared(code, name, types):
    return re.search(rf"\b{re.escape(name)}\b(?:\s*,\s*\w+)*\s*:\s*(?:{types})\b", code, re.I)


class Types:
    """Guess what a name holds from the declaration nearest above it. Reads one unit only."""

    ROUTINE = re.compile(r"\b(?:function|procedure|constructor|destructor)\b", re.I)
    SIMPLE = {"string": "text", "char": "char", "pchar": "pchar", "pointer": "pointer",
              "pbyte": "bytes", "pbytearray": "bytes", "byte": "byte", "extended": "extended",
              "ansistring": "ansi", "rawbytestring": "ansi", "utf8string": "ansi", "ansichar": "ansi",
              "pansichar": "ansi", "tmethod": "object", "tbytes": "bytes", "file": "file",
              "ptrint": "number", "ptruint": "number", "nativeint": "number",
              "nativeuint": "number"}

    def __init__(self, code, aliases):
        self.code, self.aliases, self.found = code, aliases, {}
        self.types = {m[1].lower(): m[2] for m in re.finditer(
            r"\b(\w+)\s*=\s*(?:type\s+|packed\s+)*(record\b|class\b|\^\s*\w+|string\s*\[|"
            r"(?:procedure|function)\b|array\b[^;]*|\w+)", code, re.I)}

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
            heads = re.findall(r"\bfunction\b[^;()]*(?:\([^)]*\))?\s*:\s*(\w+)",
                               self.code[:position], re.I)
            return self.of_type(heads[-1]) if heads else "unknown"
        if name.lower() not in self.found:      # the same few names are asked for thousands of times
            pattern = re.compile(rf"\b{re.escape(name)}\b(?:\s*,\s*\w+)*\s*:\s*(?!=)"
                                 r"(string\s*\[|(?:packed\s+)?array\b[^;)]*|\^?\s*\w+)", re.I)
            self.found[name.lower()] = list(pattern.finditer(self.code))
        found = self.found[name.lower()]
        if not found:
            return "unknown"
        above = [m for m in found if m.start() < position]
        return self.of_type((above[-1] if above else found[0])[1])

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
        return self.of(name[1], position) if name else "unknown"

    def routine(self, position):
        """Return the text from the routine's heading to the next heading."""
        starts = [m.start() for m in self.ROUTINE.finditer(self.code)]
        begin = max((s for s in starts if s <= position), default=0)
        body = self.code[begin:min((s for s in starts if s > position), default=len(self.code))]
        # Declarations after the routine are not part of it.
        return re.split(r"^end\s*;[^\n]*\n\s*(?=(?:type|const|var)\b)", body, maxsplit=1,
                        flags=re.I | re.M)[0]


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
    """Is a record that is not packed written, sent, or laid over other bytes? Otherwise its size may change freely."""
    if re.search(r"^\s*case\b", record[2], re.I | re.M):
        return True
    name = re.search(r"(\w+)\s*=\s*$", code[max(0, record.start() - 200):record.start()])
    if not name:
        return False
    words, imported, holders, pointers, laid, files = leaving(code)
    name = name[1].lower()
    pointer = pointers.get(name, "")
    used = {name} | holders.get(name, set()) | holders.get(pointer, set())
    return name in files or pointer in laid or bool({name, pointer} & imported) or bool(used & words)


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
        if re.search(rf"@\s*{match[1]}\b", code):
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
    scan("changed-type", r"\b(?:function|procedure)\s+\w+\s*\([^)]*\bBuffer\s*:\s*PChar\b[^)]*\)[^;]*;\s*override\b")


def analyze(text, aliases=INT32):
    return list(findings_of(text, frozenset(aliases)))


@lru_cache(maxsize=1024)     # one session asks for the same unchanged units again and again
def findings_of(text, aliases):
    code = blank(text)
    lines = text.split("\n")
    found = {}

    def add(rule, position):
        line = code.count("\n", 0, position) + 1
        found.setdefault((line, rule), Finding(rule, line, lines[line - 1].strip()))

    def scan(rule, pattern, when=lambda match: True):
        for match in re.finditer(pattern, code, re.I):
            if when(match):
                add(rule, match.start())

    io = r"\b(?:Read|Write|ReadBuffer|WriteBuffer|BlockRead|BlockWrite)\s*\("
    types = Types(code, aliases)
    root = lambda expression, match: types.root(expression, match.start())
    unlike_text = {"bytes", "array", "short text", "record", "pointers", "ansi"}
    scaled = re.compile(r"\bSizeOf\s*\(\s*(?:Wide)?Char\s*\)", re.I)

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
    scan("char-as-byte", r"\bOrd\s*\(\s*(\w+)\s*\[[^\]]*\]\s*\)(?!\s*-\s*(?:Ord\s*\(\s*'|48\b))",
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
    low_bits = lambda end: re.match(r"\s*\)*\s*(?:and\s+(?:\d{1,3}|\$[0-9a-f]{1,3})|mod\s+\d+)\b", code[end:end + 40], re.I)
    pointers = lambda name: name.lower() == "self" or declared(code, name, OBJECTS)
    names = "|".join(sorted(map(re.escape, aliases), key=len, reverse=True))
    scan("pointer-cast", rf"\b(?:{names})\s*\(\s*@?(\w+)\s*\)",
         lambda m: ("@" in m[0] or pointers(m[1])) and not low_bits(m.end()))
    scan("pointer-cast", r"\bPointer\s*\(\s*(\w+)",
         lambda m: m[1].lower() not in {"nil", "nativeint", "nativeuint"} and not pointers(m[1])
         and types.of(m[1], m.start()) in ("int32", "unknown") and not re.search(
             r"(?:\.\s*(?:Add|AddObject|Insert|InsertObject)\s*\([^;]*|\.\s*Data\s*:=\s*|\bObjects\s*\[[^\]]*\]\s*:=\s*)$",
             code[code.rfind(";", 0, m.start()) + 1:m.start()], re.I))
    for match, given in calls(code, rf"\b(?:{names})"):
        close = code.find(")", match.end() + len(given[0]) - 1) + 1
        if len(given) == 1 and (root(given[0], match) in ("pointer", "object")
                                and not given[0].endswith("^")) and not low_bits(close):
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
    scan("window-long", r"\b[GS]etWindowLong\b")
    scan("bde", r"\b(?:DBTables|BDE)\s*[,;]")
    scan("char-layout", r"\barray\s*\[\s*Char\s*\]")
    for record in re.finditer(r"(\bpacked\s+)?\brecord\b(.*?)\bend\b", code, re.I | re.S):
        if not record[1] and not leaves_memory(code, record):
            continue
        for field in re.finditer(r":\s*(string\s*\[|array\b[^;]*|\^?\w+)", record[2], re.I):
            kind = types.of_type(field[1])
            rule = {"char": "char-layout", "chars": "char-layout", "pointer": "pointer-layout",
                    "pointers": "pointer-layout", "extended": "extended-size"}.get(kind)
            if record[1] and (kind in ("object", "text") or re.fullmatch(r"T\w+Event", field[1])):
                rule = "pointer-layout"     # only packed records are likely to be stored
            if rule:
                add(rule, record.start(2) + field.start())
        for rule, pattern in (("char-layout", r"\bof\s+Char\b|:\s*Char\b"),
                              ("pointer-layout", r":\s*(?:Pointer|P[A-Z]\w*)\s*;")):
            for field in re.finditer(pattern, record[2], re.I if rule == "char-layout" else 0):
                add(rule, record.start(2) + field.start())
    return [found[key] for key in sorted(found)]


@lru_cache(maxsize=4096)
def used_units(text):
    units = []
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
    found = {}
    for full, code in codes.items():
        spots = []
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
        "one-codepage", "pointer-cast", "callback-32bit", "tag-32bit", "window-long", "pointer-stride", "utf8-undone",
        "constant-command", "pchar-step", "string-bytes", "char-count", "char-as-byte")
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
    for full, relation in related.items():
        if full.suffix.lower() != ".pas":
            continue
        lines = {}
        for finding in analyze(texts[full], aliases) + wider.get(full, []):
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


def overview(project):
    """The findings of every unit in few words, so that nobody has to guess which unit to read first."""
    texts = {f: project.read(f).text for f in project.files({".pas", ".dpr", ".inc"})}
    aliases, wider, rows, clean = int32_aliases(texts.values()), across_units(texts), [], []
    for full, text in texts.items():
        lines = {}
        for f in analyze(text, aliases) + wider.get(full, []):
            lines.setdefault(f.rule, []).append(f.line)
        if lines:
            rows.append({"file": project.name(full), "rules": lines})
        else:
            clean.append(project.name(full))
    rows.sort(key=lambda row: -sum(len(v) for v in row["rules"].values()))
    shown = rows[:MAX_UNITS]
    result = {"units_with_findings": shown, "why": {r: RULES[r][2] for r in dict.fromkeys(
        r for row in shown for r in row["rules"])}, "no_pattern_found": clean[:MAX_UNITS],
        "note": "Numbers are lines. Analyze each of these units for the code and how to correct it, and correct all "
                "that your task covers. No pattern found does not mean safe: read those units too."}
    if max(len(rows), len(clean)) > MAX_UNITS:
        result["not_listed"] = max(0, len(rows) - MAX_UNITS) + max(0, len(clean) - MAX_UNITS)
    return result


def report(project, relative):
    full = project.find(relative, {".pas", ".dpr", ".inc"})
    texts = {f: project.read(f).text for f in project.files({".pas", ".dpr", ".inc"})}
    text = texts.get(full) or project.read(full).text
    aliases = int32_aliases(texts.values())
    findings = analyze(text, aliases) + across_units(texts | {full: text}).get(full, [])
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
    risks = lambda t: sorted({x.rule for x in analyze(t, aliases)})
    inherited = {project.name(f): risks(t) for f, t in others.items() if f.stem.lower() in wanted}
    result["risks_in_used_units"] = {name: rules for name, rules in inherited.items() if rules}
    if re.search(r"\.Tag\b", blank(text), re.I):
        # These units may share a convention without using each other, so show their risks too.
        result["also_use_tag"] = {project.name(f): risks(t) for f, t in others.items()
                                  if re.search(r"\.Tag\b", blank(t), re.I)}
    result["note"] = ("Pattern matching only. No findings does not mean safe. Search the "
                      "project for file formats, protocols and conventions before editing.")
    return result
