"""Check that every eval case is fair, using Free Pascal.

legacy + old mode (win32, AnsiString)          must PASS: the old code really worked
legacy + new mode (win64, UnicodeString)       must FAIL: the trap is real
solution + new mode (win32 and win64)          must PASS: the case can be solved
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent
OLD, NEW = "delphi", "delphiunicode"
CHECKS = [
    ("legacy-old", False, "win32", OLD, True),
    ("legacy-new", False, "win64", NEW, False),
    ("solution-new32", True, "win32", NEW, True),
    ("solution-new64", True, "win64", NEW, True),
]


def load_cases(name):
    """Return (case, source folder, hidden folder) for a case set."""
    if name == "pilot":
        return [(c.name, c, ROOT / "hidden" / c.name) for c in sorted((ROOT / "cases").iterdir())]
    hard = ROOT / "hard"
    return [(h.name, hard / "system" / "src", h) for h in sorted((hard / "hidden").iterdir())]


def find_fpc(explicit):
    options = [explicit, os.environ.get("FPC"), shutil.which("fpc")]
    options += sorted(Path("C:/FPC").glob("*/bin/i386-win32/fpc.exe"), reverse=True)
    for item in options:
        if item and Path(item).is_file():
            return str(item)
    sys.exit("Free Pascal not found. Install it, or pass --fpc or set FPC.")


def build_and_run(fpc, sources, hidden, target, mode, timeout=30):
    """Return (status, detail); status is pass, wrong, compile or toolchain."""
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        work = Path(tmp)
        for folder in sources:
            for file in folder.glob("*.pas"):
                shutil.copy(file, work)
        shutil.copy(ROOT / "hidden" / "TestKit.pas", work)
        shutil.copy(hidden / "CaseTest.dpr", work)
        cpu = "x86_64" if target == "win64" else "i386"
        cmd = [fpc, f"-P{cpu}", f"-T{target}", f"-M{mode}", "-Rintel", "-vew", "-l-", "CaseTest.dpr"]
        try:
            done = subprocess.run(cmd, cwd=work, capture_output=True, text=True,
                                  errors="replace", timeout=timeout)
            output = done.stdout + done.stderr
            if done.returncode:
                missing = "Can't find unit system" in output or "can't be executed" in output
                return ("toolchain" if missing else "compile"), output
            ran = subprocess.run([str(work / "CaseTest.exe")], cwd=work, capture_output=True,
                                 text=True, errors="replace", timeout=timeout)
        except subprocess.TimeoutExpired:
            return "wrong", "timeout"
        ok = ran.returncode == 0 and ran.stdout.strip() == "PASS"
        return ("pass" if ok else "wrong"), f"exit {ran.returncode}: {ran.stdout}{ran.stderr}"


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--set", choices=["pilot", "hard"], default="pilot")
    parser.add_argument("--fpc")
    parser.add_argument("--jobs", type=int, default=min(4, os.cpu_count() or 1))
    args = parser.parse_args()
    fpc = find_fpc(args.fpc)
    jobs = []
    for case, source, hidden in load_cases(args.set):
        for name, solved, target, mode, want_pass in CHECKS:
            sources = [source, hidden / "solution"] if solved else [source]
            jobs.append((case, name, want_pass, (fpc, sources, hidden, target, mode)))
    with ThreadPoolExecutor(args.jobs) as pool:
        results = list(pool.map(lambda job: build_and_run(*job[3]), jobs))
    bad = 0
    for (case, name, want_pass, _), (status, detail) in zip(jobs, results):
        ok = status != "toolchain" and (status == "pass") == want_pass
        bad += not ok
        print(f"{'ok ' if ok else 'BAD'} {case:20} {name:15} {status}")
        if not ok:
            print("    " + detail.strip().replace("\n", "\n    ")[-1500:])
    print(f"{len(jobs) - bad}/{len(jobs)} checks as expected")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
