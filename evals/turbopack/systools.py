"""Check non-visual units of a copy of SysTools: MIME, text search in files, helpers and mail merge.

python evals/turbopack/systools.py SOURCE_FOLDER [--old] [--json FILE]

--old builds as Delphi 7 would, for Win32 only, with the legacy copy. The default builds as Delphi 13
would, for Win32 and Win64. The expected results come from Python (base64, quopri, binascii, email, re)
and never from the code under test.
"""
import argparse
import base64
import binascii
import email
import json
import quopri
import random
import re
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from email.message import EmailMessage
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "src"))
from delphi_migration_helper.compiler import find_fpc, run     # noqa: E402

SIZES = (1, 2, 3, 44, 45, 46, 90, 1000)      # a line holds 45 bytes
NOTE = "Olá, João!\r\nPreço: 100 € = \t caro\r\n\r\nlinha comprida " + "abc déf " * 20 + "z\r\nfim\r\n"
LINES = ["Pedido 1042 de João", "", "pedido 7: 3 caixas", "Sem número", "Preço 15 € e 20 €",
         "PEDIDO 99", "x" * 300 + " 5"]
UNITS = ("StConst StBase StStrL StStrS StStrZ StStrW StStrms StOStr StUtils StLArr StMime StRegEx "
         "StMerge StDate StDateSt StMath StSort StSystem").lower().split()


def hexed(text):
    return text.encode("utf-16-be").hex() or "-"


def unhexed(text):
    return bytes.fromhex(text).decode("utf-16-be")


def checks(tool, base):
    """Return two sets of {name: function(folder)}: scored and extra. Each raises on a wrong result."""
    data = random.Random(7)
    samples = [data.randbytes(n) for n in SIZES]

    def call(*args):
        code, output = run([str(tool), *map(str, args)], base, 20)
        assert code == 0, f"exit {code}: {output[-200:]}"
        return output

    def equal(got, wanted):
        assert got == wanted, f"got {got!r}"[:140] + f", expected {wanted!r}"[:140]

    def convert(d, action, encoding, source):
        (d / "in").write_bytes(source)
        call(action, encoding, d / "in", d / "out")
        return (d / "out").read_bytes()

    def lines60(raw):
        return b"".join(base64.b64encode(raw[i:i + 45]) + b"\r\n" for i in range(0, len(raw), 45))

    def uu(raw, name="data.bin"):
        body = b"".join(binascii.b2a_uu(raw[i:i + 45], backtick=True).rstrip(b"\n") + b"\r\n"
                        for i in range(0, len(raw), 45))
        return f"begin 600 {name}\r\n".encode() + body + b"`\r\nend\r\n"

    def encode64(d):
        for raw in samples:
            equal(convert(d, "encode", "base64", raw), lines60(raw))

    def encode_uu(d):
        # The padding of an incomplete last line is free, so the lines are decoded and compared.
        for raw in samples:
            rows = convert(d, "encode", "uuencoded", raw).split(b"\r\n")
            equal((rows[0], rows[-3:]), (b"begin 600 data.bin", [b"`", b"end", b""]))
            equal(b"".join(binascii.a2b_uu(r) for r in rows[1:-3]), raw)

    def encode_quoted(d):
        made = convert(d, "encode", "quoted-printable", NOTE.encode("cp1252"))
        assert max(map(len, made.split(b"\r\n"))) <= 76, "line too long"
        equal(quopri.decodestring(made).replace(b"\r\n", b"\n"),
              NOTE.encode("cp1252").replace(b"\r\n", b"\n"))

    def decode64(d):
        for raw in samples:
            equal(convert(d, "decode", "base64", lines60(raw)), raw)

    def decode_quoted(d):
        text = b"Pre=E7o: 100 =80 =3D caro\r\nfim\r\n"
        equal(convert(d, "decode", "quoted-printable", text), "Preço: 100 € = caro\r\nfim\r\n"
              .encode("cp1252"))

    def message(names):
        def check(d):
            files = {name: samples[i - 2] for i, name in enumerate(names)}
            for name, raw in files.items():
                (d / name).write_bytes(raw)
            call("message", d / "out", "base64", *(hexed(str(d / n)) for n in names))
            made = (b'MIME-Version: 1.0\r\nContent-Type: multipart/mixed; boundary="frontier"\r\n'
                    + (d / "out").read_bytes())
            parts = email.message_from_bytes(made.replace(b"\xe1", b"%")).get_payload()
            assert isinstance(parts, list), "no attachment can be read"
            equal({p.get_filename(): p.get_payload(decode=True) for p in parts},
                  {n.replace("á", "%"): raw for n, raw in files.items()})
        return check

    def extract(d):
        mail = EmailMessage()
        mail["Subject"] = "Two files"
        mail.set_content("See the files.")
        wanted = {"first.bin": samples[-1], "second.dat": samples[-2]}
        for name, raw in wanted.items():
            mail.add_attachment(raw, maintype="application", subtype="octet-stream", filename=name)
        mail.set_boundary("----=_Part_1")
        (d / "in").write_bytes(mail.as_bytes().replace(b"\n", b"\r\n"))
        rows = [r.split(" ") for r in call("extract", d / "in", d).split("\n")]
        got = {unhexed(r[0]): (d / str(i)).read_bytes() for i, r in enumerate(rows)}
        equal({r[1] for r in rows}, {"base64"})
        equal(got, wanted)

    def extract_uu(d):
        # 90 bytes: the original decoder adds bytes to a last line that is not a multiple of 3.
        (d / "in").write_bytes(b"Hello,\r\nhere it is:\r\n\r\n" + uu(samples[-2], "old.bin"))
        name, encoding = call("extract", d / "in", d).split(" ")[:2]
        equal((unhexed(name), encoding), ("old.bin", "uuencoded"))
        equal((d / "0").read_bytes(), samples[-2])

    def grep(options, match, replace, select, wanted, counts=None):
        def check(d):
            (d / "in").write_bytes("".join(s + "\r\n" for s in LINES).encode("cp1252"))
            got = call("grep", d / "in", d / "out", options, *map(hexed, (match, replace, select)))
            equal((d / "out").read_bytes().decode("cp1252"), "".join(s + "\r\n" for s in wanted))
            if counts:
                equal(got, counts)
        return check

    def matching(pattern, flags=0):
        return [s for s in LINES if re.search(pattern, s, flags)]

    def in_string(d):
        equal(unhexed(call("string", "-", hexed("[0-9]+"), hexed("N€"), hexed("João 15 e 20"))),
              "João N€ e N€")
        equal(call("string", "i", hexed("PEDIDO"), "-", hexed("um pedido")), "1")

    def numbers(d):
        given = {"1234": 1234, "0x1F": 31, "$ff": 255, "1FH": 31, "12345h": 0x12345, "7ABCDEFH":
                 0x7ABCDEF, "FFh": 255, "42  ": 42, "1FH ": 31, "12x": "invalid", "H": "invalid"}
        equal(call("number", *map(hexed, given)).split("\n"), [str(v) for v in given.values()])

    def words(d):
        text = 'um "dois três" quatro'
        equal([unhexed(call("word", n, hexed(text))) for n in (1, 2, 3)],
              ["um", '"dois três"', "quatro"])

    def positions(d):
        # Counted from 0, unless the property OneBased is set.
        equal(call("find", hexed("Def"), hexed("um def Def")).split("\n"), ["TRUE 7", "TRUE 3"])

    def lists(d):
        for args, wanted in ((("array", 1000, 4), "created 1000"),
                             (("matrix", 50, 60, 8), "created 50 60")):
            equal(call(*args), wanted)
        # 100,000 x 100,000 does not fit in 32 bits, so the class must refuse it.
        code, output = run([str(tool), "array", "100000", "100000"], base, 20)
        assert code == 1 and "EStContainerError".lower() in output.lower(), (
            f"an array of 10 GB was not refused: exit {code}, {output[-100:]}")

    def swaps(d):
        equal(call("bytes").split("\n"), ["56781234", "TRUE", "2 1"])

    def merge(d):
        (d / "in").write_bytes("Olá <nome>,\r\nvalor: <v> €\r\nfim\r\n".encode("cp1252"))
        call("merge", d / "in", d / "out", hexed("nome=João"), hexed("v=15"))
        equal((d / "out").read_bytes().decode("cp1252"), "Olá João,\r\nvalor: 15 €\r\nfim\r\n")

    scored = {
        "MIME: base64, write": encode64, "MIME: uuencode, write": encode_uu,
        "MIME: quoted-printable, write": encode_quoted, "MIME: base64, read": decode64,
        "MIME: quoted-printable, read": decode_quoted,
        "MIME: message, write": message(["a.bin", "b c.txt"]),
        "MIME: accent in file name": message(["olá.bin"]),
        "MIME: message, read": extract,
        "Search: lines that match": grep("-", "[0-9]+", "", "", matching("[0-9]+")),
        "Search: accents": grep("-", "ã|ç|€", "", "", matching("ã|ç|€")),
        "Search: ignore case, line numbers": grep(
            "in", "pedido", "", "", [f"{i:6}  {s}" for i, s in enumerate(LINES, 1)
                                     if re.search("pedido", s, re.I)]),
        "Search: ignore case, accents": grep("i", "JOÃO", "", "", matching("João")),
        "Search: replace": grep("-", "[0-9]+", "<&>", "",
                                [re.sub("[0-9]+", r"<\g<0>>", s) for s in LINES]),
        "Search: avoid": grep("v", "", "", "[0-9]", [s for s in LINES if not re.search("[0-9]", s)]),
        "Search: count only": grep("c", "[0-9]+", "", "", [], f"{len(LINES)} "
                                   f"{len(matching('[0-9]+'))} 0"),
        "Search: in a string": in_string,
        "Helpers: numbers such as 1FH": numbers, "Helpers: quoted words": words,
        "Helpers: position in TStString": positions,
        "Helpers: array and matrix": lists, "Helpers: bytes and pointers": swaps,
        "Merge: text with accents": merge}
    # The first commit of the repository crashes here, so there is no old result to compare with.
    return scored, {"MIME: old uuencoded mail, read": extract_uu}


def judge(tool, base):
    """Run every check with a built StTool. base must be a scratch folder."""
    def one(item):
        number, (label, function) = item
        folder = base / f"c{number}"
        folder.mkdir()
        try:
            function(folder)
            return label, "pass"
        except Exception as error:      # any failure to read a file counts as a failure
            return label, f"{type(error).__name__}: {error}"[:300]
    scored, extra = checks(tool, base)
    with ThreadPoolExecutor(4) as pool:
        states = dict(pool.map(one, enumerate({**scored, **extra}.items())))
    return {k: states[k] for k in scored}, {k: states[k] for k in extra}


ANSI = """unit AnsiStrings;
{ The few routines of System.AnsiStrings that SysTools uses, for Free Pascal. }
interface
function StrLen(S: PAnsiChar): Cardinal;
function StrLCopy(Dest, Source: PAnsiChar; Max: Cardinal): PAnsiChar;
function StrPas(S: PAnsiChar): AnsiString;
function UpperCase(const S: AnsiString): AnsiString;
implementation
uses SysUtils;
function StrLen(S: PAnsiChar): Cardinal; begin Result := SysUtils.StrLen(S); end;
function StrLCopy(Dest, Source: PAnsiChar; Max: Cardinal): PAnsiChar;
begin Result := SysUtils.StrLCopy(Dest, Source, Max); end;
function StrPas(S: PAnsiChar): AnsiString; begin Result := S; end;
function UpperCase(const S: AnsiString): AnsiString;
var I: Integer;
begin
  Result := S;
  for I := 1 to Length(Result) do
    if Result[I] in ['a'..'z'] then Dec(Result[I], 32);
end;
end.
"""


# Only the ancestor of a class that is never created here.
EDIT = """unit StdCtrls;
interface
uses Classes;
type TEdit = class(TComponent) end;
implementation
end.
"""


def adapt(source, folder, old=False):
    """Copy the units for Free Pascal 3.2.2. Only what it lacks is changed, never an algorithm:
    screen units that these units name but do not need, texts of messages as constants, and
    methods on simple types (S.Length)."""
    folder.mkdir()
    for file in source.iterdir():
        if file.is_file() and (file.stem.lower() in UNITS or file.suffix.lower() == ".inc"):
            code = file.read_bytes()
            code = re.sub(rb"(?im)^resourcestring\b", b"const", code)
            code = re.sub(rb"(?i),\s*(?:Graphics|Controls|Forms|Dialogs)\b", b"", code)
            code = re.sub(rb"(?i)\{\$MODE Delphi\}", b"", code)
            code = re.sub(rb"\bS\.Length\b", b"Length(S)", code)
            code = re.sub(rb"(\w+(?:\[\w+(?:\+1)?\])?)\.ToUpper\b", rb"UpCase(\1)", code)
            code = re.sub(rb"\b(\w+)\.IsLetter\b", rb"TCharacter.IsLetter(\1)", code)
            code = re.sub(rb"(?i),\s*Delphi\.Character", b"", code)
            code = re.sub(rb"(?i)(Tokens\s*:\s*TStrings\) : Cardinal;) overload;", rb"\1", code)
            code = re.sub(rb"\bS\.Replace\(", b"StringReplace(S, ", code)
            code = code.replace(b"Pos + FCursor - FString", b"Pos + (FCursor - FString)")
            code = code.replace(b"(FCursor - FString) + FTemp", b"FTemp + (FCursor - FString)")
            # Delphi accepts an untyped pointer as the source; here the overloads are ambiguous.
            code = code.replace(b"StrLCopy(TempBuf, ScanStream.Memory", b"StrLCopy(TempBuf, "
                                + (b"PAnsiChar" if old else b"PChar") + b"(ScanStream.Memory)")
            if not old:      # the TStringList of Free Pascal holds one-byte strings
                code = code.replace(b"Move(SL[I][1],", b"Move(PChar(string(SL[I]))^,")
            code = code.replace(b"(Ptr - TempBuf)", b"(Ptr - @TempBuf[0])")
            (folder / file.name).write_bytes(code)
    (folder / "StdCtrls.pas").write_text(EDIT)
    if not old:      # there, these names always mean the one-byte versions
        for unit, names in (("StOStr", rb"(StrAlloc)"), ("StStrms", rb"(CreateFile|CreateFileMapping)")):
            text = (folder / f"{unit}.pas").read_bytes()
            text = re.sub(rb"\b" + names + rb"\b(?=\()", lambda m: b"WideStrAlloc"
                          if m[1] == b"StrAlloc" else m[1] + b"W", text)
            (folder / f"{unit}.pas").write_bytes(text)
        (folder / "AnsiStrings.pas").write_text(ANSI)
    return folder


def check(source, target, dialect):
    cpu = {"win32": "i386", "win64": "x86_64"}[target]
    old = dialect == "delphi"
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        base = Path(temp).resolve()
        units = adapt(source, base / "units", old)
        code, output = run([find_fpc(), f"-P{cpu}", f"-T{target}", f"-M{dialect}", "-Rintel", "-Sm",
                            f"-dCompilerVersion:={15 if old else 37}", "-l-", "-ve", f"-FE{base}",
                            f"-FU{base}", f"-Fu{units}", f"-Fi{units}", str(HERE / "StTool.dpr")],
                           base, 60)
        if code:
            return {"target": target, "tool": output[-1500:], "checks": {}, "extra": {}}
        scored, extra = judge(base / "StTool.exe", base)
        return {"target": target, "checks": scored, "extra": extra}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("source", type=Path, help="the folder with StBase.pas")
    parser.add_argument("--old", action="store_true")
    parser.add_argument("--json", type=Path)
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    jobs = [("win32", "delphi")] if args.old else [("win32", "delphiunicode"),
                                                   ("win64", "delphiunicode")]
    with ThreadPoolExecutor(2) as pool:
        results = list(pool.map(lambda job: check(args.source.resolve(), *job), jobs))
    good, total = 0, len(jobs) * len(checks(Path(), Path())[0])
    for r in results:
        print(r["target"])
        if "tool" in r:
            print("  test program does not build:", r["tool"])
        for label, state in [*r["checks"].items(), *((f"({k})", v) for k, v in r["extra"].items())]:
            print(f"  {label:36}{state}")
        good += sum(s == "pass" for s in r["checks"].values())
    print(f"{good}/{total} checks pass")
    if args.json:
        args.json.write_text(json.dumps({"results": results}, indent=1, ensure_ascii=False) + "\n",
                             encoding="utf-8", newline="\n")
    sys.exit(good < total)
