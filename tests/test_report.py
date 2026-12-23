"""The module report, on a small project that has one module in each state.

The ideas of comparing with a baseline and of refusing binary forms come from the tests of
claude-delphi (https://github.com/gsut/claude-delphi, MIT). The code here is our own.
"""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
sys.path.insert(0, str(ROOT / "evals"))
import charts     # noqa: E402
from delphi_migration_helper import compiler, project, report     # noqa: E402

try:
    compiler.find_fpc()
    HAS_FPC = True
except project.ToolError:
    HAS_FPC = False


def unit(name, uses="SysUtils", body="", declare=""):
    return (f"unit {name};\ninterface\nuses {uses};\n{declare}\nimplementation\n{body}\nend.\n")


VALUE = "function Value: Integer;"
FILES = {
    "src/Good.pas": unit("Good", declare=VALUE, body="function Value: Integer; begin Result := 1; end;"),
    "src/Bad.pas": unit("Bad", declare=VALUE, body="function Value: Integer; begin Result := SizeOf(Pointer); end;"),
    "src/Broken.pas": unit("Broken", body="procedure P; begin Nothing(1) end;"),
    "src/UsesBroken.pas": unit("UsesBroken", "Broken"),
    "src/Alone.pas": unit("Alone"),
    "src/Menu.pas": unit("Menu", "Forms, Good", declare="type TMenu = class(TForm) Ok: TButton; "
                                                      "procedure OkClick(Sender: TObject); end;"),
    "src/Menu.dfm": "object Menu: TMenu\n  object Ok: TButton\n    OnClick = OkClick\n  end\n"
                    "  object Lost: TLabel\n    OnClick = LostClick\n  end\nend\n",
    "src/UsesMenu.pas": unit("UsesMenu", "Menu"),
    "src/Both.pas": unit("Both", "Menu, Broken"),
    "src/Limit.pas": unit("Limit", declare="resourcestring A = 'x'; type R = record S: string; end; "
                                           "const Q: array[0..0] of R = ((S: A));"),
    "src/options.inc": "{$MODE DELPHI}",
    "src/OldMode.pas": "{$I options.inc}\n" + unit(
        "OldMode", declare=VALUE, body="function Value: Integer; begin Result := SizeOf(Char); end;"),
    "tests/TestOldMode.dpr": "program TestOldMode; uses OldMode; begin if Value <> 1 then Halt(1); "
                             "end.",
    "tests/TestGood.dpr": "program TestGood; uses Good; begin if Value <> 1 then Halt(1); end.",
    "tests/TestBad.dpr": "program TestBad; uses Bad; begin if Value <> 4 then begin "
                         "Writeln('wrong size ', ParamStr(0)); Halt(1); end; end.",
}


class ReportTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.addCleanup(temp.cleanup)
        self.folder = Path(temp.name) / "sistema à venda"      # a space and an accent
        for name, text in FILES.items():
            (self.folder / name).parent.mkdir(parents=True, exist_ok=True)
            (self.folder / name).write_text(text, encoding="cp1252")

    @unittest.skipUnless(HAS_FPC, "needs Free Pascal")
    def test_every_state(self):
        out = self.folder / "before.json"
        command = [sys.executable, "-B", "-m", "delphi_migration_helper.report", str(self.folder)]
        run = lambda *extra: subprocess.run([*command, *extra], cwd=ROOT / "src",
                                            capture_output=True, text=True)
        first = run("--json", str(out))
        self.assertEqual(first.returncode, 1, first.stdout + first.stderr)
        data = json.loads(out.read_text(encoding="utf-8"))
        rows = {Path(r["module"]).stem: r for r in data["modules"]}
        self.assertEqual({n: r["state"] for n, r in rows.items()}, {
            "Good": "passed", "Bad": "failed", "Broken": "compile error",
            "UsesBroken": "blocked", "Alone": "untested", "Menu": "check in Delphi",
            "UsesMenu": "check in Delphi", "Both": "blocked",
            "Limit": "check in Delphi", "OldMode": "check in Delphi"})
        self.assertIn("turns Unicode strings off", rows["OldMode"]["reason"])
        self.assertEqual((rows["Bad"]["win32"], rows["Bad"]["win64"]), ("passed", "failed"))
        self.assertIn("wrong size TestBad.exe", rows["Bad"]["reason"])     # no private path
        self.assertIn("also fails in Delphi 7 mode", rows["Broken"]["reason"])
        self.assertIn("Broken.pas", rows["UsesBroken"]["reason"])
        self.assertEqual(rows["UsesMenu"]["reason"], "needs Forms, through Menu")
        self.assertEqual(len(rows["Menu"]["screen_problems"]), 2)

        bad = self.folder / "src/Alone.pas"
        bad.write_text(unit("Alone", body="procedure P; begin Nothing(1) end;"))
        second = run("--baseline", str(out), "--no-run")
        self.assertEqual(second.returncode, 1, second.stdout + second.stderr)
        self.assertIn("WORSE src/Alone.pas: untested -> compile error", second.stdout)

    @unittest.skipUnless(HAS_FPC, "needs Free Pascal")
    def test_a_pass_without_unicode_does_not_count(self):
        here = project.Project(self.folder)
        result = compiler.test(here, None, tests=["tests/TestOldMode.dpr"])
        self.assertEqual({r["status"] for r in result["results"]}, {"passed"})
        self.assertEqual(result["verdict"], "review by hand")
        self.assertIn("src/OldMode.pas", result["note"])

    def test_broken_compiler_does_not_blame_the_modules(self):
        with self.assertRaises(project.ToolError):
            report.make_report(project.Project(self.folder), sys.executable)

    def test_forms(self):
        full = self.folder / "src/Menu.pas"
        text = FILES["src/Menu.pas"]
        self.assertEqual(report.screen_problems(full, text), [
            "component Lost is in the form but not in the unit",
            "event handler LostClick is in the form but not in the unit"])
        self.assertIsNone(report.screen_problems(self.folder / "src/Good.pas", ""))
        full.with_suffix(".dfm").write_bytes(b"TPF0\x05TMenu")
        self.assertIn("binary", report.screen_problems(full, text)[0])

    def test_charts_match_the_results(self):
        self.assertEqual(charts.outdated(), [], "run python evals/charts.py")

    def test_compare(self):
        make = lambda **states: {"modules": [{"module": m, "state": s} for m, s in states.items()]}
        self.assertEqual(
            report.compare(make(a="passed", b="failed", c="untested", d="passed"),
                           make(a="failed", b="passed", c="untested", e="passed")),
            {"better": [("a", "failed", "passed")], "worse": [("b", "passed", "failed")],
             "added": ["d"], "removed": ["e"]})


if __name__ == "__main__":
    unittest.main()
