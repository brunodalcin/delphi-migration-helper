"""Would the server's warnings have caught the runs that Free Pascal passed and Delphi 13 refused?

python evals/delphi_traps.py DIR [--json evals/results/delphi-traps.json]

DIR is the folder that evals/harness.py filled. The rules were written after seeing these failures, so this
measures false alarms and shows that the known traps are caught. It does not estimate what new code would show.
"""
import argparse
import json
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "src"))
from delphi_migration_helper.analyzer import HIDDEN, RULES, across_units, analyze     # noqa: E402
from delphi_migration_helper.project import Project     # noqa: E402

WANTED = {r for r in RULES if RULES[r][0] in HIDDEN} | {"one-codepage"}


def scan(folder):
    """Return the lines that each rule points at in the migrated code of one run."""
    project = Project(folder)
    texts = {f: project.read(f).text for f in project.files({".pas", ".inc"})
             if "legacy" not in f.relative_to(project.root).parts}
    wider, found = across_units(texts), {}
    for full, text in texts.items():
        for finding in analyze(text) + wider.get(full, []):
            if finding.rule in WANTED:
                found.setdefault(finding.rule, []).append(f"{full.name}:{finding.line}")
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("folder", type=Path)
    parser.add_argument("--json", type=Path)
    args = parser.parse_args()
    runs = json.loads((HERE / "results/delphi13.json").read_text("utf-8"))["runs"]
    folders = [args.folder / f"{r['model']}-{r['arm']}-{r['round']}" / r["task"] for r in runs]
    with ProcessPoolExecutor(6) as pool:
        warnings = list(pool.map(scan, folders))
    rows = []
    for run, found in zip(runs, warnings):
        good = all(isinstance(c, dict) and all(s == "pass" for s in c.values()) for c in run["checks"].values())
        rows.append({"task": run["task"], "arm": run["arm"], "round": run["round"], "passed": good,
                     "warned": found})
        if found or not good:
            print(f"{run['task']:20} {run['arm']:8} {run['round']}  {'passed' if good else 'FAILED':7}",
                  {rule: places[:4] for rule, places in found.items()} or "no warning")
    failed = [r for r in rows if not r["passed"]]
    fine = [r for r in rows if r["passed"]]
    print(f"failed in Delphi and warned: {sum(bool(r['warned']) for r in failed)} of {len(failed)}")
    print(f"passed in Delphi and warned: {sum(bool(r['warned']) for r in fine)} of {len(fine)}")
    if args.json:
        args.json.write_text(json.dumps({"runs": rows}, indent=1) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
