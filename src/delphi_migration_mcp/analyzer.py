"""Find code that Unicode strings or 64-bit pointers may break.

This is pattern matching, not a compiler. It points at lines worth reading; it neither
proves a bug nor proves that unflagged code is safe.
"""
import re
from dataclasses import dataclass

DOCS = "https://docwiki.embarcadero.com/RADStudio/"
UNICODE = DOCS + "Alexandria/en/Unicode_in_RAD_Studio"
WIN64 = DOCS + "Sydney/en/Converting_32-bit_Delphi_Applications_to_64-bit_Windows"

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
    "inline-asm": ("win64", "XE2", "Inline assembly for 32 bits does not build for Win64.", WIN64),
    "window-long": ("win64", "XE2", "Use the LongPtr version of this call for pointers.", WIN64),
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
    scan("string-bytes", io + r"[^;]*?(?:\w\[1\]|PChar\s*\()")
    scan("char-count", r"\b(?:Move|FillChar|GetMem|ReallocMem)\s*\([^;]*\bLength\s*\(")
    scan("char-count", r"\b(?:FillChar|Move)\s*\(\s*\w+\[1\]")
    scan("char-count", r"\b(?:StrLCopy|StrPLCopy|SetString|StrLCat)\s*\([^;]*\bSizeOf\s*\(")
    scan("char-count", r"\bPChar\s*\(\s*(\w+)\s*\)\s*,\s*Length\s*\(\s*\1\b")
    scan("char-as-byte", r"\bOrd\s*\(\s*\w+\s*\[")
    scan("char-as-byte", r"\bPByte\s*\(\s*(?:PChar\s*\(|@?\w+\[1\])")
    scan("char-as-byte", r"\bin\s*\[\s*(?:'|#)")
    scan("pchar-step", r"\bPChar\s*\(\s*(\w+)", lambda m: declared(code, m[1], "Pointer"))
    scan("pchar-step", r"\bPChar\s*\(\s*\w+\s*\)\s*[-+]")
    scan("pchar-step", r"\b(\w+)\s*:\s*PChar\b",
         lambda m: re.search(rf"\bInc\s*\(\s*{m[1]}\s*,|\b{m[1]}\s*\+", code, re.I))
    scan("ansi-codepage", r"\bAnsiString\b(?!\s*\(\s*\d)")

    pointers = lambda name: name.lower() == "self" or declared(code, name, OBJECTS)
    names = "|".join(sorted(map(re.escape, aliases), key=len, reverse=True))
    scan("pointer-cast", rf"\b(?:{names})\s*\(\s*@?(\w+)\s*\)",
         lambda m: "@" in m[0] or pointers(m[1]))
    scan("pointer-cast", r"\bPointer\s*\(\s*(\w+)",
         lambda m: m[1].lower() not in {"nil", "nativeint", "nativeuint"} and not pointers(m[1]))
    scan("tag-32bit", r"\b(\w+)\s*:=\s*[\w.]*\.Tag\b", lambda m: declared(code, m[1], names))
    scan("tag-32bit", r"\.Tag\s*:=\s*(\w+)\s*;", lambda m: declared(code, m[1], names))
    scan("inline-asm", r"\basm\b")
    scan("window-long", r"\b[GS]etWindowLong\b")
    scan("bde", r"\b(?:DBTables|BDE)\s*[,;]")
    for record in re.finditer(r"\brecord\b(.*?)\bend\b", code, re.I | re.S):
        for rule, pattern in (("char-layout", r"\bof\s+Char\b|:\s*Char\b"),
                              ("pointer-layout", r":\s*(?:Pointer|P[A-Z]\w*)\s*;")):
            for field in re.finditer(pattern, record[1], re.I if rule == "char-layout" else 0):
                add(rule, record.start(1) + field.start())
    return [found[key] for key in sorted(found)]


def used_units(text):
    units = []
    for clause in re.findall(r"\buses\b(.*?);", blank(text), re.I | re.S):
        for item in clause.split(","):
            words = item.split()
            if words:
                units.append(words[0])
    return units


def report(project, relative):
    full = project.path(relative)
    texts = {f: project.read(f).text for f in project.files({".pas", ".dpr", ".inc"})}
    text = texts.get(full) or project.read(full).text
    aliases = int32_aliases(texts.values())
    findings = analyze(text, aliases)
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
