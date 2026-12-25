"""Run every check that needs only Python, Git and Free Pascal. This is what CI runs."""
import os
import subprocess
import sys
import time
import unittest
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
evals/stress/stress.py validate --set blind
evals/validate.py
evals/stress/stress.py validate --set lists
evals/stress/stress.py report
-m unittest tests/test_report.py tests/test_analyzer.py tests/test_ide.py
-m unittest tests/test_robust.py
delphi/generate.py --check
evals/analyzer_check.py
evals/charts.py --check
demo/checks/judge.py logic demo/legacy/src --old
demo/checks/judge.py logic demo/migrated/src
""".strip().splitlines()


def server_tests(parts=4):
    """The tests of the server wait for compilers, so they run in parts that do not depend on each other."""
    names = [t.id() for group in unittest.TestLoader().discover(str(ROOT / "tests"), "test_server.py") for case in group
             for t in case]
    return ["-m unittest " + " ".join(f"tests.{n}" for n in names[i::parts]) for i in range(parts)]


def run(check):
    start = time.time()
    done = subprocess.run([sys.executable, "-B", *check.split()], cwd=ROOT, capture_output=True,
                          text=True, encoding="utf-8", errors="replace",
                          env={**os.environ, "PYTHONIOENCODING": "utf-8"})
    return check, done.returncode, done.stdout + done.stderr, time.time() - start


def main():
    # Without the compiler some tests are skipped, and that must not look like success.
    print("Free Pascal:", compiler.find_fpc(), flush=True)
    failed, checks = 0, server_tests() + CHECKS
    # Half of the processors, so that the machine stays usable.
    with ThreadPoolExecutor(max(4, (os.cpu_count() or 4) // 2)) as pool:
        for check, code, output, seconds in pool.map(run, checks):
            print(f"{'FAIL' if code else 'ok':5}{seconds:4.0f}s  {check[:110]}", flush=True)
            if code:
                failed += 1
                print(output)
    print(f"{len(checks) - failed} of {len(checks)} checks passed")
    sys.exit(bool(failed))


if __name__ == "__main__":
    main()
