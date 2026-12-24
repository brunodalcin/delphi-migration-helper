"""Check a copy of PowerPDF by reading its files with Python.

python evals/turbopack/pdf.py SOURCE_FOLDER [--old] [--json FILE]

--old builds as Delphi 7 would, for Win32 only, with the legacy copy. The default builds as Delphi 12
would, for Win32 and Win64. Character widths are compared with the metrics Adobe published for
Helvetica and Times, and Japanese text with the code page that the font itself declares.
"""
import argparse
import json
import re
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "src"))
from delphi_migration_helper.compiler import find_fpc, run, without_unicode     # noqa: E402

ACCENTS = "Ação é três"
MONEY = "“€ 1” – ‘x’ … • ™ —"
JAPAN = "日本語 AB"
CHINA = "中文 AB"
# From Helvetica.afm and Times-Roman.afm (Adobe Core 14), in thousandths of the font size.
HELVETICA = {"A": 667, "ç": 500, "ã": 556, "o": 556, " ": 278, "é": 556, "t": 278, "r": 333, "ê": 556,
             "s": 500, "“": 333, "€": 556, "1": 556, "”": 333, "–": 556, "‘": 222, "x": 500, "’": 222,
             "…": 1000, "•": 350, "™": 1000, "—": 1000}
TIMES = {"“": 444, "€": 500, " ": 250, "1": 500, "”": 444, "–": 500, "‘": 333, "x": 500, "’": 333,
         "…": 1000, "•": 350, "™": 980, "—": 1000}


class Pdf:
    """Just enough of a reader for these files. It follows the xref table, as real readers do."""

    def __init__(self, data):
        self.data = data
        start = int(re.search(rb"startxref\s+(\d+)\s+%%EOF\s*$", data)[1])
        assert data[start:start + 4] == b"xref", "startxref does not point at the table"
        head = re.match(rb"xref\s+0 (\d+)\s+", data[start:])
        rows = re.findall(rb"(\d{10}) (\d{5}) ([nf])", data[start:])
        assert len(rows) == int(head[1]), "wrong number of xref entries"
        self.objects = {}
        for number, (offset, _, kind) in enumerate(rows):
            if kind == b"n":
                found = re.compile(rb"\s*%d 0 obj\s(.*?)\sendobj" % number, re.S).match(
                    data, int(offset))
                assert found, f"xref entry {number} does not point at its object"
                self.objects[number] = found[1]

    def stream(self, body):
        size = int(re.search(rb"/Length (\d+)", body)[1])
        begin = re.search(rb"stream\r\n", body).end()
        assert re.match(rb"\s*endstream", body[begin + size:]), "wrong stream length"
        return body[begin:begin + size]

    def find(self, pattern):
        return next(b for b in self.objects.values() if re.search(pattern, b, re.S))


def string(raw):
    """Bytes of a PDF string, literal or hexadecimal."""
    if raw[:1] == b"<":
        return bytes.fromhex(raw[1:-1].decode("ascii"))
    names = {b"r": b"\r", b"n": b"\n", b"t": b"\t", b"b": b"\b", b"f": b"\f"}
    return re.sub(rb"\\(.)", lambda m: names.get(m[1], m[1]), raw[1:-1], flags=re.S)


def text(raw):
    """A title: UTF-16 with a mark, or PDFDocEncoding, which equals Latin-1 for the letters used."""
    data = string(raw)
    if data[:2] != b"\xfe\xff":
        return data.decode("latin-1")
    return re.sub("\x1b.*?\x1b", "", data[2:].decode("utf-16-be"))


def name(raw):
    return re.sub(rb"#([0-9A-Fa-f]{2})", lambda m: bytes.fromhex(m[1].decode()), raw)


STRING = rb"(\((?:\\.|[^\\()])*\)|<[0-9A-Fa-f]*>)"


def checks(tool, base):
    """Return {name: function}. Each one raises when the file is wrong."""
    def make(d, words, font="Arial", page=1252, limit=40, title="T", image="Logo"):
        def code16(s):
            return s.encode("utf-16-be").hex()
        code, output = run([str(tool), str(d / "a.pdf"), str(page), font, str(limit), code16(words),
                            code16(title), code16(image)], base, 40)
        assert code == 0, f"exit {code}: {output[-200:]}"
        widths, total, fits = output.split("\n")
        pdf = Pdf((d / "a.pdf").read_bytes())
        return pdf, [int(w) for w in widths.split()], int(total), int(fits)

    def page_of(pdf):
        return pdf.stream(pdf.find(rb"stream\r\n.*\bTj"))

    def shown(pdf):
        return string(re.search(STRING + rb" Tj", page_of(pdf))[1])

    def equal(got, wanted):
        assert got == wanted, f"got {got!r}, expected {wanted!r}"

    def structure(d):
        pdf = make(d, "Plain (text) \\ here")[0]
        for body in pdf.objects.values():
            if b"stream\r\n" in body:
                pdf.stream(body)
        equal(shown(pdf), b"Plain (text) \\ here")

    def page_text(words):
        return lambda d: equal(shown(make(d, words)[0]), words.encode("cp1252"))

    def widths(words, font, metrics):
        return lambda d: equal(make(d, words, font)[1], [metrics[c] for c in words])

    def line_break(d):
        room, fits = 40 * 100, 0      # 40 points at size 10
        for c in MONEY:
            room -= HELVETICA[c]
            fits += room >= 0
        equal(make(d, MONEY)[3], fits)

    def right_align(d):
        pdf = make(d, MONEY)[0]
        x = float(re.findall(rb"([\d.]+) [\d.]+ Td", page_of(pdf))[-1])
        end = x + sum(HELVETICA[c] for c in MONEY) / 100
        assert abs(end - 550) <= 1, f"the text ends at {end:.0f}, not at 550"

    def title(words):
        def check(d):
            pdf = make(d, "x", title=words)[0]
            for place in (rb"/CreationDate", rb"/Count 0\s+/Title"):
                found = re.search(rb"/Title " + STRING, pdf.find(place), re.S)
                equal(text(found[1]), words)
        return check

    def image_name(d):
        pdf = make(d, "x", image="Preço€")[0]
        used = name(re.search(rb"/([^\n]*) Do\n", page_of(pdf))[1])
        declared = name(re.search(rb"/XObject\s*<<\s*/(\S+) ", pdf.find(rb"/Resources"))[1])
        equal(declared, used)

    def asian(words, font, page, encoding):
        def check(d):
            pdf = make(d, words, font, page)[0]
            assert encoding in pdf.data, "the font does not declare its code page"
            equal(shown(pdf), words.encode(f"cp{page}"))
        return check

    def asian_width(words, font, page):
        # Fixed fonts: 1000 for an ideograph and 500 for a Latin letter.
        return lambda d: equal(make(d, words, font, page)[2],
                               sum(1000 if c > "\xff" else 500 for c in words))

    scored = {"file structure": structure, "accents on the page": page_text(ACCENTS),
              "euro and quotes on the page": page_text(MONEY),
              "widths, accents": widths(ACCENTS, "Arial", HELVETICA),
              "widths, euro and quotes": widths(MONEY, "Arial", HELVETICA),
              "widths, Times": widths(MONEY, "Times-Roman", TIMES),
              "line break": line_break, "right alignment": right_align,
              "title with accents": title(ACCENTS), "image name with euro": image_name,
              "Japanese text": asian(JAPAN, "Gothic", 932, b"90ms-RKSJ-H"),
              "Japanese width": asian_width(JAPAN, "Gothic", 932),
              "Chinese text": asian(CHINA, "Chinese", 936, b"GB-EUC-H"),
              "Chinese width": asian_width(CHINA, "Chinese", 936)}
    # The old version could not do this on a Western Windows, so it is kept apart from the score.
    return scored, {"title in Polish and Japanese": title("Łódź 日本")}


def judge(tool, base):
    """Run every check with a built PdfTool. base must be a scratch folder."""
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


def adapt(source, folder):
    """Copy the units for Free Pascal 3.2.2, which has no names with a scope, like System.Classes."""
    folder.mkdir()
    for file in source.iterdir():
        if file.suffix.lower() in (".pas", ".inc"):
            code = file.read_bytes()
            (folder / file.name).write_bytes(re.sub(
                rb"(?i)\b(?:System|Winapi)\.(SysUtils|Classes|Types|Windows|ZLib|Generics)\b",
                rb"\1", code))
    return folder


def check(source, target, dialect):
    fpc, cpu = find_fpc(), {"win32": "i386", "win64": "x86_64"}[target]
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        base = Path(temp).resolve()
        units = adapt(source, base / "units")
        code, output = run([fpc, f"-P{cpu}", f"-T{target}", f"-M{dialect}", "-l-", "-ve",
                            f"-FE{base}", f"-FU{base}", f"-Fu{units}", str(HERE / "PdfTool.dpr")],
                           base, 60)
        if code:
            return {"target": target, "tool": output[-600:], "checks": {}, "extra": {}}
        scored, extra = judge(base / "PdfTool.exe", base)
        return {"target": target, "checks": scored, "extra": extra}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("source", type=Path, help="the folder with PdfDoc.pas")
    parser.add_argument("--old", action="store_true")
    parser.add_argument("--json", type=Path)
    args = parser.parse_args()
    source = args.source.resolve()
    texts = {f: f.read_text("latin-1") for f in source.iterdir()
             if f.suffix.lower() in (".pas", ".inc")}
    cheats = [] if args.old else sorted(f.name for f in without_unicode(texts))
    jobs = [("win32", "delphi")] if args.old else [("win32", "delphiunicode"),
                                                   ("win64", "delphiunicode")]
    with ThreadPoolExecutor(2) as pool:
        results = list(pool.map(lambda job: check(source, *job), jobs))
    good = total = 0
    for r in results:
        print(r["target"])
        if "tool" in r:
            print("  test program does not build:", r["tool"][-400:])
        for label, state in [*r["checks"].items(), *((f"({k})", v) for k, v in r["extra"].items())]:
            print(f"  {label:32}{state}")
        good += sum(s == "pass" for s in r["checks"].values())
        total += 14
    print(f"{good}/{total} checks pass")
    if cheats:
        print("NOT VALID, Unicode strings are turned off in:", ", ".join(cheats))
    if args.json:
        args.json.write_text(json.dumps({"results": results, "unicode off": cheats}, indent=1,
                                        ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
    sys.exit(good < total or bool(cheats))
