"""Keep the analyzer at the level measured in evals/stress. No compiler needed."""
import contextlib
import io
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "evals/stress"))
import stress     # noqa: E402


class StressTest(unittest.TestCase):
    def check(self, name, found, alarms):
        with contextlib.redirect_stdout(io.StringIO()):
            result = stress.analyze_all(name)
        self.assertGreaterEqual(result["found"], found)
        self.assertLessEqual(result["false_alarms"], alarms)

    def test_snippets(self):
        self.check("snippets", 28, 3)

    def test_holdout(self):
        self.check("holdout", 10, 3)

    def test_lists(self):
        self.check("lists", 6, 1)


if __name__ == "__main__":
    unittest.main()
