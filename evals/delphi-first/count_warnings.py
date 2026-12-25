"""In how many units with a planted problem does analyze say something? And in how many of the others?

python evals/delphi-first/count_warnings.py OLD_SRC NEW_SRC --json evals/delphi-first/warnings.json

OLD_SRC and NEW_SRC are the folders src of two versions of the server.
"""
import argparse
import json
import subprocess
import sys
from pathlib import Path

EVALS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(EVALS / "improvement"))
from compare import mcnemar     # noqa: E402

READ = """import json, sys
sys.path.insert(0, sys.argv[1])
from delphi_migration_helper import analyzer, project
print(json.dumps([r["file"] for r in analyzer.overview(project.Project(sys.argv[2]))["units_with_findings"]]))"""


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("old")
    parser.add_argument("new")
    parser.add_argument("--json", type=Path, required=True)
    args = parser.parse_args()
    rows = []
    for case in sorted((EVALS / "blind/cases").iterdir()):
        if not 31 <= int(case.name[:2]) <= 46:
            continue
        problems = json.loads((EVALS / "blind/hidden" / case.name / "case.json").read_text("utf-8"))["problems"]
        bad = {Path(p["unit"]).stem.lower() for p in problems}
        seen = {}
        for version in ("old", "new"):
            out = subprocess.run([sys.executable, "-I", "-c", READ, getattr(args, version), str(case)], check=True, capture_output=True,
                                 text=True).stdout
            seen[version] = {Path(f).stem.lower() for f in json.loads(out)}
        rows += [{"case": case.name, "unit": unit, "problem": unit in bad, "old": unit in seen["old"], "new": unit in seen["new"]}
                 for unit in sorted(f.stem.lower() for f in case.rglob("*.pas"))]
    args.json.write_text(json.dumps(rows, indent=1) + "\n", "utf-8", newline="\n")
    for name, wanted in (("with a problem", True), ("without", False)):
        mine = [r for r in rows if r["problem"] == wanted]
        print(f"units {name}: a warning in {sum(r['old'] for r in mine)} -> {sum(r['new'] for r in mine)} of {len(mine)}")
    pairs = [(r["old"], r["new"]) for r in rows if r["problem"]]
    gained, lost = pairs.count((False, True)), pairs.count((True, False))
    print(f"{gained} gained, {lost} lost, p = {mcnemar(gained, lost):.4g}")


if __name__ == "__main__":
    main()
