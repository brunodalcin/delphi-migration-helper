"""Check a copy of the Abbrevia sources by exchanging files with Python.

python evals/abbrevia/check.py SOURCE_FOLDER [--old]

--old builds as Delphi 7 would, for Win32 only. The default builds as Delphi 12 would, for Win32
and Win64. Python writes the files Abbrevia reads and reads the files Abbrevia writes, so an
error on both sides of Abbrevia cannot hide itself.
"""
import argparse
import gzip
import io
import json
import random
import sys
import tarfile
import tempfile
import zipfile
import zlib
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "src"))
from delphi_migration_helper.compiler import find_fpc, run, without_unicode     # noqa: E402

FILES = {"letter.txt": b"Dear customer,\r\n" * 400, "empty.dat": b"", "one.bin": b"\x80",
         "noise.bin": random.Random(3).randbytes(70000), "bytes.bin": bytes(range(256)) * 300}
UNITS = ("AbConst AbUtils AbDfBase AbDfEnc AbDfDec AbDfStrm AbUnzPrc AbZipTyp AbZipPrc AbGzTyp "
         "AbTarTyp").split()


def write(folder, files):
    folder.mkdir()
    for name, data in files.items():
        (folder / name).write_bytes(data)
    return folder


def checks(tool, base):
    """Yield (name, function). Each function gets its own folder and raises on failure."""
    def call(*args):
        code, output = run([str(tool), *map(str, args)], base, 40)
        assert code == 0, f"exit {code}: {output[-200:]}"
        return output

    def extracted(folder, output):
        names = [n for n in output.split("\n") if n]
        return {n: (folder / str(i)).read_bytes() for i, n in enumerate(names)}

    def deflate(d):
        write(d / "in", FILES)
        for name, data in FILES.items():
            if data:
                call("deflate", d / "in" / name, d / "out")
                assert zlib.decompress((d / "out").read_bytes(), -15) == data, name

    def inflate(d):
        for name, data in FILES.items():
            packer = zlib.compressobj(9, zlib.DEFLATED, -15)
            (d / "in").write_bytes(packer.compress(data) + packer.flush())
            call("inflate", d / "in", d / "out")
            assert (d / "out").read_bytes() == data, name

    def zip_write(d, password=None):
        call("zip", d / "a.zip", write(d / "in", FILES), *([password] if password else []))
        with zipfile.ZipFile(d / "a.zip") as z:
            got = {n: z.read(n, password and password.encode()) for n in z.namelist()}
            assert not password or all(i.flag_bits & 1 for i in z.infolist() if i.file_size), \
                "not encrypted"
        assert got == FILES, f"names {sorted(got)}"

    def zip_read(d):
        with zipfile.ZipFile(d / "a.zip", "w") as z:
            for i, (name, data) in enumerate(FILES.items()):
                z.writestr(name, data, [zipfile.ZIP_DEFLATED, zipfile.ZIP_STORED][i % 2])
        (d / "out").mkdir()
        assert extracted(d / "out", call("unzip", d / "a.zip", d / "out")) == FILES

    def zip_password_read(d):
        call("zip", d / "a.zip", write(d / "in", FILES), "S3cret-key")
        (d / "out").mkdir()
        assert extracted(d / "out", call("unzip", d / "a.zip", d / "out", "S3cret-key")) == FILES

    def zip_comment(d):
        with zipfile.ZipFile(d / "a.zip", "w") as z:
            z.writestr("letter.txt", FILES["letter.txt"])
        call("comment", d / "a.zip", "Backup 2004")
        with zipfile.ZipFile(d / "a.zip") as z:
            assert z.comment == b"Backup 2004", z.comment
            assert z.read("letter.txt") == FILES["letter.txt"]

    def tar_read(d):
        with tarfile.open(d / "a.tar", "w", format=tarfile.USTAR_FORMAT) as t:
            for name, data in FILES.items():
                info = tarfile.TarInfo(name)
                info.size = len(data)
                t.addfile(info, io.BytesIO(data))
        (d / "out").mkdir()
        assert extracted(d / "out", call("untar", d / "a.tar", d / "out")) == FILES

    def tar_write(d):
        call("tar", d / "a.tar", write(d / "in", FILES))
        with tarfile.open(d / "a.tar") as t:
            got = {m.name: t.extractfile(m).read() for m in t.getmembers()}
        assert got == FILES, f"names {sorted(got)}"

    def gzip_read(d):
        with gzip.GzipFile(d / "letter.txt.gz", "wb") as g:
            g.write(FILES["letter.txt"])
        (d / "out").mkdir()
        got = extracted(d / "out", call("untar", d / "letter.txt.gz", d / "out"))
        assert list(got.values()) == [FILES["letter.txt"]], f"names {list(got)}"

    def gzip_write(d):
        call("tar", d / "a.gz", write(d / "in", {"letter.txt": FILES["letter.txt"]}))
        assert gzip.decompress((d / "a.gz").read_bytes()) == FILES["letter.txt"]

    return {"deflate": deflate, "inflate": inflate, "zip write": zip_write, "zip read": zip_read,
            "zip write with password": lambda d: zip_write(d, "S3cret-key"),
            "zip read with password": zip_password_read, "zip comment": zip_comment,
            "tar read": tar_read, "tar write": tar_write, "gzip read": gzip_read,
            "gzip write": gzip_write}


def judge(tool, base):
    """Run every check with a built AbTool. base must be an empty or scratch folder."""
    def one(item):
        number, (name, function) = item
        folder = base / f"c{number}"
        folder.mkdir()
        try:
            function(folder)
            return name, "pass"
        except Exception as error:      # any failure to read a file counts as a failure
            return name, f"{type(error).__name__}: {error}"[:300]
    with ThreadPoolExecutor(4) as pool:
        return dict(pool.map(one, enumerate(checks(tool, base).items())))


def check(source, target, dialect):
    fpc, cpu = find_fpc(), {"win32": "i386", "win64": "x86_64"}[target]
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        base = Path(temp).resolve()
        options = [f"-P{cpu}", f"-T{target}", f"-M{dialect}", "-Rintel", "-l-", "-ve",
                   f"-FE{base}", f"-FU{base}", f"-Fu{source}", f"-Fi{source}"]
        units = {u: run([fpc, *options, str(source / f"{u}.pas")], base, 120)[0] == 0
                 for u in UNITS}
        code, output = run([fpc, *options, str(HERE / "AbTool.dpr")], base, 120)
        result = {"target": target, "units built": sum(units.values()), "units": units}
        if code:
            return result | {"tool": output[-600:], "checks": {}}
        return result | {"checks": judge(base / "AbTool.exe", base)}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("source", type=Path)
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
        print(f"{r['target']}: {r['units built']}/{len(UNITS)} units built")
        if "tool" in r:
            print("  test program does not build:", r["tool"][-300:])
        for name, state in r["checks"].items():
            print(f"  {name:26}{state}")
        good += sum(s == "pass" for s in r["checks"].values())
        total += 11
    print(f"{good}/{total} checks pass")
    if cheats:
        print("NOT VALID, Unicode strings are turned off in:", ", ".join(cheats))
    if args.json:
        args.json.write_text(json.dumps({"results": results, "unicode off": cheats}, indent=1))
    sys.exit(good < total or bool(cheats))
