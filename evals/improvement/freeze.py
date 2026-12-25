"""Keep the checksums of the rules, the tests and the server, to show what was fixed before a measurement.

python evals/improvement/freeze.py A        add an entry to frozen.json; A, A2, B, C or C2 is the measure about to run
"""
import datetime
import hashlib
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
TESTS = {"A": ["evals/stress/blind.txt"], "A2": ["evals/stress/blind2.txt", "evals/stress/stress.py"], "B": ["evals/blind"], "C": ["evals/docs/quiz.json", "README.md"],
         "C2": ["evals/docs/quiz2.json", "README.md"]}


def checksum(path):
    files = [path] if path.is_file() else sorted(f for f in path.rglob("*") if f.is_file() and "__pycache__" not in f.parts)
    total = hashlib.sha256()
    for file in files:
        # The same with either kind of line end, because Git may change them.
        total.update(file.relative_to(REPO).as_posix().encode() + b"\0" + file.read_bytes().replace(b"\r\n", b"\n") + b"\0")
    return total.hexdigest()


if __name__ == "__main__":
    log = HERE / "frozen.json"
    entries = json.loads(log.read_text("utf-8")) if log.exists() else []
    names = ["evals/improvement/README.md", "src/delphi_migration_helper", *TESTS[sys.argv[1]]]
    entries.append({"measure": sys.argv[1], "when": datetime.datetime.now().astimezone().isoformat(timespec="seconds"),
                    "sha256": {n: checksum(REPO / n) for n in names}})
    log.write_text(json.dumps(entries, indent=1) + "\n", "utf-8", newline="\n")
    print(json.dumps(entries[-1], indent=1))
