"""Keep the analyzer at the level measured in evals/stress. No compiler needed."""
import contextlib
import io
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "evals/stress"))
import stress     # noqa: E402
from delphi_migration_helper.analyzer import across_units     # noqa: E402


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


class AcrossUnitsTest(unittest.TestCase):
    """Traps that Free Pascal does not show. Each one stopped or broke a real migration in Delphi 13."""

    def rules(self, **units):
        found = across_units({Path(f"{n}.pas"): f"unit {n};\n{t}\nend.\n" for n, t in units.items()})
        return {(f.stem, x.rule, x.line) for f, rows in found.items() for x in rows}

    BASE = ("interface\nfunction UpCase(C: AnsiChar): AnsiChar; overload;\n"
            "function UpCase(C: WideChar): WideChar; overload;\nimplementation\n"
            "function UpCase(C: AnsiChar): AnsiChar;\nbegin\nend;\n")

    def test_overload_that_system_has(self):
        user = "interface\nimplementation\nuses Base;\nbegin\n  if {}UpCase(C) = 'X' then Exit;"
        self.assertEqual(self.rules(Base=self.BASE + "begin\n  C := UpCase(C);", User=user.format("")),
                         {("Base", "system-overload", 10), ("User", "system-overload", 6)})
        self.assertEqual(self.rules(Base=self.BASE, User=user.format("Base.")), set())
        self.assertEqual(self.rules(User=user.format("")), set())
        hides = self.BASE.replace(" overload;", "") + "begin\n  C := UpCase(C);"
        self.assertEqual(self.rules(Base=hides), set())

    def test_routine_in_two_units(self):
        unit = ("interface\nimplementation\nuses {};\nvar A: array[0..9] of AnsiChar; W: array[0..9] of Char;\n"
                "begin\n  {}({}, S, 9);")
        both = "SysUtils{$IFNDEF FPC}, System.AnsiStrings{$ENDIF}"
        cases = ((both, "StrPLCopy", "A", {("U", "two-units", 7)}), (both, "AnsiStrings.StrPLCopy", "A", set()),
                 (both, "StrPLCopy", "W", set()), ("SysUtils", "StrPLCopy", "A", set()))
        for *parts, wanted in cases:
            text = unit
            for part in parts:
                text = text.replace("{}", part, 1)
            self.assertEqual(self.rules(U=text), wanted)

    def test_east_asian_text(self):
        fonts = "interface\nconst Map = '90ms-RKSJ-H'; Widths: array[0..2] of Integer = (500, 932, 610);{}\nimplementation"
        text = "interface\nimplementation\nbegin\n  B := AnsiString(S);"
        self.assertEqual(self.rules(Fonts=fonts.format(""), Text=text), {("Text", "one-codepage", 5)})
        self.assertEqual(self.rules(Fonts=fonts.format(" Page = 932;"), Text=text), set())
        self.assertEqual(self.rules(Text=text), set())


if __name__ == "__main__":
    unittest.main()
