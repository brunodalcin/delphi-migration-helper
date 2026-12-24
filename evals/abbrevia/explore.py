"""Extra questions about a migrated copy. They are not part of the score.

python evals/abbrevia/explore.py ORIGINAL_SOURCE MIGRATED_SOURCE...

ORIGINAL_SOURCE is built as Delphi 7 would, and the others as Delphi 12 would, for Win64.
"""
import io
import sys
import tarfile
import tempfile
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from check import FILES, HERE, find_fpc, run, write

NAME = "Relatório São.txt"
LONG = "a" * 120 + ".txt"


def explore(job):
    source, cpu, target, dialect = job
    source = Path(source).resolve()
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        base = Path(temp).resolve()
        code, output = run([find_fpc(), f"-P{cpu}", f"-T{target}", f"-M{dialect}", "-Rintel",
                            "-l-", "-ve", f"-FE{base}", f"-FU{base}", f"-Fu{source}",
                            f"-Fi{source}", str(HERE / "AbTool.dpr")], base, 120)
        if code:
            return {"build": output[-300:]}
        call = lambda *a: run([str(base / "AbTool.exe"), *map(str, a)], base, 40)
        result = {}
        write(base / "in", FILES)
        for name in ("letter.txt", "noise.bin", "bytes.bin"):
            call("deflate", base / "in" / name, base / f"{name}.z")
            result[f"deflate {name}"] = (base / f"{name}.z").read_bytes()
        write(base / "accent", {NAME: b"abc"})
        write(base / "long", {LONG: b"abc"})

        def attempt(label, function):
            try:
                result[label] = function()
            except Exception as error:      # an unreadable file is an answer too
                result[label] = f"{type(error).__name__}: {error}"[:120]

        def zip_name():
            code, output = call("zip", base / "n.zip", base / "accent")
            with zipfile.ZipFile(base / "n.zip") as z:
                info = z.infolist()[0]
                return f"{info.filename!r}, UTF-8 flag {bool(info.flag_bits & 0x800)}"

        def tar_name(folder, archive):
            code, output = call("tar", base / archive, base / folder)
            if code:
                return output[:120]
            with tarfile.open(base / archive) as t:
                return ", ".join(f"{m.name!r} ({len(m.name)})" for m in t.getmembers())

        def read_zip():
            with zipfile.ZipFile(base / "p.zip", "w") as z:
                z.writestr(NAME, b"abc")
            (base / "o1").mkdir()
            code, output = call("unzip", base / "p.zip", base / "o1")
            files = list((base / "o1").iterdir())
            return f"exit {code}, content ok: {[f.read_bytes() for f in files] == [b'abc']}"

        def read_long_tar():
            with tarfile.open(base / "p.tar", "w", format=tarfile.GNU_FORMAT) as t:
                info = tarfile.TarInfo(LONG)
                info.size = 3
                t.addfile(info, io.BytesIO(b"abc"))
            (base / "o2").mkdir()
            code, output = call("untar", base / "p.tar", base / "o2")
            return f"exit {code}, {output[:90]!r}"
        attempt("zip name written", zip_name)
        attempt("tar name written", lambda: tar_name("accent", "n.tar"))
        attempt("long tar name written", lambda: tar_name("long", "l.tar"))
        attempt("zip name read", read_zip)
        attempt("long tar name read", read_long_tar)
        return result


if __name__ == "__main__":
    jobs = [(sys.argv[1], "i386", "win32", "delphi")] + [
        (s, "x86_64", "win64", "delphiunicode") for s in sys.argv[2:]]
    with ThreadPoolExecutor(3) as pool:
        results = list(pool.map(explore, jobs))
    for label in results[0]:
        print(label)
        for (source, *_), r in zip(jobs, results):
            value = r.get(label, r.get("build"))
            if isinstance(value, bytes):
                same = value == results[0][label]
                value = f"{len(value)} bytes, {'same as' if same else 'differs from'} the original"
            print(f"   {Path(source).parent.name:12}{value}")
