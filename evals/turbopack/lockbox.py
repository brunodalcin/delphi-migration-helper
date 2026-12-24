"""Check the hashes and block ciphers of a copy of LockBox3.

python evals/turbopack/lockbox.py REPOSITORY_FOLDER [--json FILE]

Hashes are compared with Python and ciphers with published or OpenSSL results, for Win32 and Win64.
Free Pascal 3.2.2 cannot build TCodec, which reads attributes at run time, so the checks that need it
run only in Delphi (delphi.py).
"""
import argparse
import hashlib
import json
import random
import re
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "src"))
from delphi_migration_helper.compiler import find_fpc, run     # noqa: E402

HASHES = "md5 sha1 sha224 sha256 sha384 sha512 sha512_224 sha512_256".split()
SIZES = (0, 3, 55, 56, 63, 64, 111, 112, 127, 128, 100000)      # around the padding of each block
AES = "00112233445566778899aabbccddeeff"
COUNT = bytes(range(32)).hex()
# name: (algorithm, key, block, expected). AES is FIPS 197, appendix C. The others were made with
# OpenSSL 3.2.3, except Twofish, whose value is the first of the authors' 256-bit test vectors.
CIPHERS = {
    "AES-128": ("aes128", COUNT[:32], AES, "69c4e0d86a7b0430d8cdb78070b4c55a"),
    "AES-192": ("aes192", COUNT[:48], AES, "dda97ca4864cdfe06eaf70a0ec0d7191"),
    "AES-256": ("aes256", COUNT, AES, "8ea2b7ca516745bfeafc49904b496089"),
    "DES": ("des", "133457799bbcdff1", "0123456789abcdef", "85e813540f0ab405"),
    "3DES, 2 keys": ("3des2", "0123456789abcdeffedcba9876543210", "0123456789abcde7",
                     "7f1d0a77826b8aff"),
    "3DES, 3 keys": ("3des3", "0123456789abcdef23456789abcdef01456789abcdef0123",
                     "0123456789abcde7", "403968fe84baa9a7"),
    "Blowfish": ("blowfish", "0123456789abcdeff0e1d2c3b4a59687", "fedcba9876543210",
                 "d0042196b11308ea"),
    "Twofish": ("twofish", "00" * 32, "00" * 16, "57ff739d4dc92c1bd7fc01700cc8216f"),
}
TEXT = "Senha do João: 100 € 日本 😀 " * 3


def checks(tool, base, delphi=False):
    def call(*args):
        code, output = run([str(tool), *map(str, args)], base, 40)
        assert code == 0, f"exit {code}: {output[-200:]}"
        return output.split("\n")

    data = random.Random(5)
    files = []
    for size in SIZES:
        files.append(base / f"in{size}")
        files[-1].write_bytes(data.randbytes(size))

    def digest(name):
        def check():
            wanted = [hashlib.new(name, f.read_bytes()).hexdigest() for f in files]
            wrong = [s for s, a, b in zip(SIZES, call("hash", name, *files), wanted) if a != b]
            assert not wrong, f"wrong for sizes {wrong}"
        return check

    def cipher(algorithm, key, block, wanted):
        def check():
            got = call("cipher", algorithm, key, block)
            assert got == [wanted, block], f"got {got}"
        return check

    def codec(algorithm, chain):
        def check():
            code16 = TEXT.encode("utf-16-be").hex()
            assert call("codec", algorithm, chain, code16) == [code16], "the text changed"
        return check

    found = {name.upper().replace("_", "/"): digest(name) for name in HASHES}
    found |= {name: cipher(*data) for name, data in CIPHERS.items()}
    if delphi:
        found |= {f"text, {a} {c}": codec(f"native.{a}", f"native.{c}")
                  for a, c in (("AES-256", "CBC"), ("AES-128", "CTR"), ("Blowfish", "CFB"),
                               ("Twofish", "ECB"))}
    return found


def judge(tool, base, delphi=False):
    def one(item):
        try:
            item[1]()
            return item[0], "pass"
        except Exception as error:
            return item[0], f"{type(error).__name__}: {error}"[:300]
    with ThreadPoolExecutor(4) as pool:
        return dict(pool.map(one, checks(tool, base, delphi).items()))


def adapt(source, folder):
    """Copy the units for Free Pascal 3.2.2, without what it lacks: attributes and the
    64-bit TMemoryStream.Realloc of Delphi 11. The algorithms are not touched."""
    folder.mkdir()
    for file in source.rglob("*.pas"):
        code = file.read_bytes().decode("latin-1")
        code = re.sub(r"\[(?:DesignDescription|IntegerRange|ComponentPlatformsAttribute)\s*\("
                      r"(?:[^')]|'[^']*')*\)\]", "", code)
        code = code.replace("class( TCustomAttribute)", "class( TObject)")
        if file.stem.lower() == "utplb_memorystreampool":
            code = code.replace("NativeInt", "Longint")
        (folder / file.name).write_bytes(code.encode("latin-1"))
    return folder


def check(source, target):
    cpu = {"win32": "i386", "win64": "x86_64"}[target]
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        base = Path(temp).resolve()
        units = adapt(source, base / "units")
        code, output = run([find_fpc(), f"-P{cpu}", f"-T{target}", "-Mdelphiunicode", "-Rintel",
                            "-Sm", "-dCompilerVersion:=37", "-l-", "-ve", f"-FE{base}",
                            f"-FU{base}", f"-Fu{units}", str(HERE / "LockTool.dpr")], base, 60)
        if code:
            return {"target": target, "tool": output[-900:], "checks": {}}
        return {"target": target, "checks": judge(base / "LockTool.exe", base)}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("source", type=Path, help="the folder that holds run/")
    parser.add_argument("--json", type=Path)
    args = parser.parse_args()
    source = args.source.resolve() / "run"
    with ThreadPoolExecutor(2) as pool:
        results = list(pool.map(lambda target: check(source, target), ("win32", "win64")))
    good = 0
    for r in results:
        print(r["target"])
        if "tool" in r:
            print("  test program does not build:", r["tool"])
        for label, state in r["checks"].items():
            print(f"  {label:16}{state}")
        good += sum(s == "pass" for s in r["checks"].values())
    total = 2 * (len(HASHES) + len(CIPHERS))
    print(f"{good}/{total} checks pass")
    if args.json:
        args.json.write_text(json.dumps({"results": results}, indent=1) + "\n", encoding="utf-8",
                             newline="\n")
    sys.exit(good < total)
