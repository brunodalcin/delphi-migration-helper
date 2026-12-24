"""Run every check that needs only Python, Git and Free Pascal. This is what CI runs."""
import os
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
from delphi_migration_helper import compiler     # noqa: E402

# The slowest first, so that none of them is left running alone at the end.
CHECKS = """
evals/validate.py --set hard
evals/stress/stress.py validate
evals/stress/stress.py validate --set holdout
evals/validate.py
evals/stress/stress.py validate --set lists
-m unittest tests/test_server.py
evals/stress/stress.py report
-m unittest tests/test_report.py tests/test_analyzer.py tests/test_ide.py
delphi/generate.py --check
evals/analyzer_check.py
evals/charts.py --check
demo/checks/judge.py logic demo/legacy/src --old
demo/checks/judge.py logic demo/migrated/src
""".strip().splitlines()


def run(check):
    start = time.time()
    done = subprocess.run([sys.executable, "-B", *check.split()], cwd=ROOT, capture_output=True,
                          text=True, encoding="utf-8", errors="replace",
                          env={**os.environ, "PYTHONIOENCODING": "utf-8"})
    return check, done.returncode, done.stdout + done.stderr, time.time() - start


def main():
    # Without the compiler some tests are skipped, and that must not look like success.
    print("Free Pascal:", compiler.find_fpc(), flush=True)
    failed = 0
    with ThreadPoolExecutor(4) as pool:
        for check, code, output, seconds in pool.map(run, CHECKS):
            print(f"{'FAIL' if code else 'ok':5}{seconds:4.0f}s  {check}", flush=True)
            if code:
                failed += 1
                print(output)
    print(f"{len(CHECKS) - failed} of {len(CHECKS)} checks passed")
    sys.exit(bool(failed))


if __name__ == "__main__":
    main()
