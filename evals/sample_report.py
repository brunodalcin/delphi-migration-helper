"""Run the module report on the sample system, before and after the reference migration.

Writes evals/reports/before.json and after.json, which the README charts are drawn from.
"""
import json
import re
import shutil
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT.parent / "src"))
from delphi_migration_helper.project import Project     # noqa: E402
from delphi_migration_helper.report import as_text, make_report     # noqa: E402


def make(migrated):
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        folder = Path(temp) / "system"
        shutil.copytree(ROOT / "hard/system/src", folder / "src")
        (folder / "tests").mkdir()
        shutil.copy(ROOT / "hidden/TestKit.pas", folder / "tests")
        for case in sorted((ROOT / "hard/hidden").iterdir()):
            text = (case / "CaseTest.dpr").read_text()
            name = f"Test_{case.name}"
            (folder / f"tests/{name}.dpr").write_text(text.replace("program CaseTest",
                                                                   f"program {name}"))
            if migrated:
                for file in (case / "solution").glob("*.pas"):
                    shutil.copy(file, folder / "src")
        report = make_report(Project(folder))
    # Addresses change in every run; without them the files only change when a result does.
    return json.loads(re.sub(r"\$?\b[0-9A-F]{8,16}\b", "$address", json.dumps(report)))


if __name__ == "__main__":
    (ROOT / "reports").mkdir(exist_ok=True)
    with ThreadPoolExecutor(2) as pool:
        for name, report in zip(("before", "after"), pool.map(make, (False, True))):
            (ROOT / f"reports/{name}.json").write_text(json.dumps(report, indent=1) + "\n",
                                                       encoding="utf-8", newline="\n")
            print(name, as_text(report).splitlines()[-2])
