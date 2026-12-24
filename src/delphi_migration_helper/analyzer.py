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
    "ansi-codepage": ("unicode", "2009", "AnsiString without a code page depends on the "
                      "machine. Check which encoding the reader expects.", UNICODE),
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
    "window-long": ("win64", "XE2", "Use the LongPtr version of this call for pointers.", WIN64),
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
    "bde": ("out of scope", "XE7", "The unit uses the BDE. This tool only warns about it.", WIN64),
}
INT32 = {"integer", "longint", "cardinal", "longword", "dword"}
OBJECTS = r"Pointer|P[A-Z]\w*|TObject|TComponent|TControl|TForm|TStringList|TList"


@dataclass
class Finding:
    rule: str
    line: int
    code: str

    def as_dict(self):
        kind, since, message, source = RULES[self.rule]
        return {"rule": self.rule, "kind": kind, "breaks_since": since, "line": self.line,
                "code": self.code, "why": message, "source": source}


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
              "ptrint": "number", "ptruint": "number", "nativeint": "number",
              "nativeuint": "number"}

    def __init__(self, code, aliases):
        self.code, self.aliases = code, aliases
        self.types = {m[1].lower(): m[2] for m in re.finditer(
            r"\b(\w+)\s*=\s*(?:type\s+|packed\s+)*(record\b|class\b|\^\s*\w+|string\s*\[|"
            r"(?:procedure|function)\b|array\b[^;]*|\w+)", code, re.I)}

    def of_type(self, name, depth=0):
        name = name.strip().lower()
        array = re.match(r"(?:packed\s+)?array\b.*?\bof\s+(.+)", name, re.S)
        if array:
            inner = self.of_type(array[1], depth)
            return {"char": "chars", "byte": "bytes", "pointer": "pointers",
                    "object": "pointers"}.get(inner, "array")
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
        pattern = re.compile(rf"\b{re.escape(name)}\b(?:\s*,\s*\w+)*\s*:\s*(?!=)"
                             r"(string\s*\[|(?:packed\s+)?array\b[^;)]*|\^?\s*\w+)", re.I)
        found = list(pattern.finditer(self.code))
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


def analyze(text, aliases=INT32):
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
    unlike_text = {"bytes", "array", "short text", "record", "pointers"}
    scaled = re.compile(r"\bSizeOf\s*\(\s*(?:Wide)?Char\s*\)", re.I)

    old_bytes = lambda m: (name := re.search(r"(\w+)\[1\]", m[0])) is None or types.of(
        name[1], m.start()) in ("text", "chars", "unknown") and not declared(
        code, name[1], "AnsiString|RawByteString")
    scan("string-bytes", io + r"[^;]*?(?:\w+\[1\]|PChar\s*\()", old_bytes)
    for match, given in calls(code, r"\.\s*(?:Read|Write|ReadBuffer|WriteBuffer)|"
                                    r"\bBlock(?:Read|Write)"):
        data = given[1:2] if match[0].lower().startswith("block") else given[:1]
        if len(given) > 1 and data and root(data[0], match) in ("text", "chars", "pchar"):
            add("string-bytes", match.start())
    for match, given in calls(code, r"\b(?:Move|FillChar|GetMem|ReallocMem|CompareMem)"):
        whole = ", ".join(given)
        kinds = {root(g, match) for g in given[:1 if "fill" in match[0].lower() else 2]}
        if scaled.search(whole):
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
    scan("char-count", r"\b(?:StrLCopy|StrPLCopy|SetString|StrLCat)\s*\([^;]*\bSizeOf\s*\(")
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
    scan("ansi-codepage", r"\bAnsiString\b(?!\s*\(\s*\d)")

    pointers = lambda name: name.lower() == "self" or declared(code, name, OBJECTS)
    names = "|".join(sorted(map(re.escape, aliases), key=len, reverse=True))
    scan("pointer-cast", rf"\b(?:{names})\s*\(\s*@?(\w+)\s*\)",
         lambda m: "@" in m[0] or pointers(m[1]))
    scan("pointer-cast", r"\bPointer\s*\(\s*(\w+)",
         lambda m: m[1].lower() not in {"nil", "nativeint", "nativeuint"} and not pointers(m[1])
         and types.of(m[1], m.start()) in ("int32", "unknown"))
    for match, given in calls(code, rf"\b(?:{names})"):
        if len(given) == 1 and (root(given[0], match) in ("pointer", "object")
                                and not given[0].endswith("^")):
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
    scan("tag-32bit", r"\.Tag\s*:=\s*(\w+)\s*;", lambda m: declared(code, m[1], names))
    scan("list-type", r"\b[PT](?:Pointer|StringItem)List\b",
         lambda m: m[0].lower() not in types.types)
    scan("list-type", r"\.\s*List\s*\^\s*\[")
    scan("inline-asm", r"\basm\b")
    scan("window-long", r"\b[GS]etWindowLong\b")
    scan("bde", r"\b(?:DBTables|BDE)\s*[,;]")
    scan("char-layout", r"\barray\s*\[\s*Char\s*\]")
    for record in re.finditer(r"(\bpacked\s+)?\brecord\b(.*?)\bend\b", code, re.I | re.S):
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
    found = {}
    for full, code in codes.items():
        spots = []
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
LEFT = ("system-overload", "two-units", "list-type", "one-codepage", "pointer-cast", "tag-32bit", "window-long", "pointer-stride", "pchar-step",
        "string-bytes", "char-count", "char-as-byte")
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
    result = {"places": shown, "why": {r: RULES[r][2] for r in dict.fromkeys(
        row["rule"] for row in shown)}}
    if len(rows) > MAX_LEFT:
        result["not_listed"] = len(rows) - MAX_LEFT
    return result, sorted({row["file"] for row in rows if hidden(row)})


def report(project, relative):
    full = project.path(relative)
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
        "findings": [f.as_dict() for f in findings],
        "uses_from_project": [project.name(f) for f in others if f.stem.lower() in wanted],
        "used_by": [project.name(f) for f, t in others.items()
                    if unit in {u.lower() for u in used_units(t)}],
    }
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
