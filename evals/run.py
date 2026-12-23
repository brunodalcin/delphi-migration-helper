"""Prepare isolated workspaces for a model and grade what it leaves there.

python evals/run.py prepare DIR   copy what the model may see, never the tests
python evals/run.py grade DIR     compile and test each workspace for win32 and win64

Add --set hard for the cases inside the sample legacy system.
"""
import argparse
import json
import shutil
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from validate import NEW, ROOT, build_and_run, find_fpc, load_cases

TASK = """# Task

Migrate the Pascal units in this folder from Delphi 7 to Delphi 12.
The result must work when compiled for both Win32 and Win64.

Main unit: {main_unit}
Contract: {contract}

Rules:
- Edit the .pas files in place. Keep unit names and the public routines of the main unit.
- In Delphi 12, string is UnicodeString and Char is WideChar.
"""


HARD_TASK = """# Task

This folder holds a legacy Delphi 7 system: code in src, documentation in docs.
Migrate the unit src/{unit}.pas to Delphi 12, for both Win32 and Win64.

Rules:
- Edit the .pas files in place. Change other units too when this one needs it.
- Other units still have their own migration problems. Leave the unrelated ones alone.
- Keep unit names and the names and purpose of public routines.
- In Delphi 12, string is UnicodeString and Char is WideChar.
"""


def prepare(name, target):
    if target.exists() and any(target.iterdir()):
        sys.exit(f"{target} is not empty")
    for case, source, hidden in load_cases(name):
        work = target / case[:3].rstrip("-")
        if name == "hard":
            shutil.copytree(source.parent, work)
            info = json.loads((hidden / "case.json").read_text())
            (work / "TASK.md").write_text(HARD_TASK.format(unit=info["unit"]))
            continue
        work.mkdir(parents=True)
        for file in source.glob("*.pas"):
            shutil.copy(file, work)
        task = json.loads((source / "task.json").read_text())
        (work / "TASK.md").write_text(TASK.format(**task))
    print(f"workspaces ready in {target}")


def grade(name, target, fpc):
    cases = load_cases(name)
    jobs = [(case, hidden, platform) for case, _, hidden in cases
            for platform in ("win32", "win64")]

    def run(job):
        case, hidden, platform = job
        work = target / case[:3].rstrip("-")
        source = work / "src" if name == "hard" else work
        return build_and_run(fpc, [source], hidden, platform, NEW)

    with ThreadPoolExecutor(4) as pool:
        results = list(pool.map(run, jobs))
    solved = 0
    for i, (case, _, _) in enumerate(cases):
        pair = results[2 * i:2 * i + 2]
        ok = all(status == "pass" for status, _ in pair)
        solved += ok
        print(f"{'PASS' if ok else 'FAIL'} {case:20} win32={pair[0][0]} win64={pair[1][0]}")
        for status, detail in pair:
            if status != "pass":
                print("    " + detail.strip()[-800:].replace("\n", "\n    "))
    print(f"solved {solved}/{len(cases)}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=["prepare", "grade"])
    parser.add_argument("dir", type=Path)
    parser.add_argument("--set", choices=["pilot", "hard"], default="pilot")
    parser.add_argument("--fpc")
    args = parser.parse_args()
    if args.action == "prepare":
        prepare(args.set, args.dir)
    else:
        grade(args.set, args.dir, find_fpc(args.fpc))
