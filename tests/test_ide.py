"""The build in Delphi, with a stand-in for the IDE that reads the project and writes the log. Delphi is not opened."""
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
from delphi_migration_helper import ide     # noqa: E402
from delphi_migration_helper.project import Project, ToolError     # noqa: E402

UNIT = "unit Tray;\ninterface\nimplementation\nbegin\n  Size := SizeOf(Data);\nend.\n"
REFUSAL = ("[dcc32 Error] Tray.pas(5): E2034 Too many actual parameters\n"
           "[dcc32 Fatal Error] Shop.dpr(3): F2063 Could not compile used unit 'Tray.pas'\n")
WARNINGS = ("[dcc32 Warning] Tray.pas(2): W1000 Symbol 'Old' is deprecated\n"
            "[dcc32 Warning] Tray.pas(5): W1058 Implicit string cast with potential data loss\n"
            "[dcc32 Warning] System.Other.pas(9): W1057 Implicit string cast\n")


class FakeIde:
    """Stops at the first project that fails, as the IDE does."""
    def __init__(self, messages=None, silent=False):
        self.messages, self.silent, self.calls, self.files = messages or {}, silent, 0, {}

    def __call__(self, group, seconds):
        self.calls += 1
        log = ""
        for name in re.findall(r'Include="([^"]+)\.dproj"', group.read_text("utf-8-sig")):
            self.files |= {f.name: f.read_text("utf-8-sig") for f in group.parent.glob(f"{name}.dp*")}
            if self.silent:
                break
            log += f"Building {name}.dproj (Debug, Win32)\n" + self.messages.get(name, "")
            if "Error]" in self.messages.get(name, ""):
                return log + "Failed\nElapsed time: 00:00:01\n"
            out = group.parent / "out" / name / "Win32"
            out.mkdir(parents=True, exist_ok=True)
            (out / f"{name}.exe").write_bytes(b"MZ")
        return log + "Success\nElapsed time: 00:00:01\n"


class IdeTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve() / "It's a shop"
        for name, text in {"app/Shop.dpr": "program Shop;\nuses\n  Tray in '..\\lib\\Tray.pas';\n{$R *.res}\n"
                                           "{$R 'extra.res'}\nbegin\nend.\n",
                           "app/Tool.dpr": "program Tool;\nbegin\nend.\n", "app/extra.res": "", "app/Shop.res": "",
                           "lib/Tray.pas": UNIT, "lib/Other.pas": UNIT.replace("Tray", "Other")}.items():
            file = self.root / name
            file.parent.mkdir(parents=True, exist_ok=True)
            file.write_text(text)
        self.project = Project(self.root)
        self.before = self.state()

    def state(self):
        return {f: f.read_bytes() for f in self.root.rglob("*") if f.is_file()}

    def test_refusal_points_at_the_line(self):
        fake = FakeIde({"Shop": WARNINGS + REFUSAL})
        answer = ide.build(self.project, ["app/Shop.dpr"], ide=fake)
        self.assertEqual("refused", answer["verdict"])
        self.assertEqual({"file": "lib/Tray.pas", "line": 5, "message": "E2034 Too many actual parameters",
                          "code": "Size := SizeOf(Data);"}, answer["results"][0]["errors"][0])
        self.assertEqual("app/Shop.dpr", answer["results"][0]["errors"][1]["file"])
        # Lost letters first, and nothing about the units of Delphi itself.
        self.assertEqual(["W1058", "W1000"], [w["message"][:5] for w in answer["warnings"]])

    def test_errors_without_a_line_are_kept_in_order(self):
        missing = "[dcc32 Error] E1026 File not found: 'extra.res'"
        linker = "[ilink32 Error] Fatal: Unable to open file 'OLD.OBJ'"
        fake = FakeIde({"Shop": f"{missing}\n{REFUSAL}{linker}\n"})
        errors = ide.build(self.project, ["app/Shop.dpr"], ide=fake)["results"][0]["errors"]
        self.assertEqual([missing, "E2034", "F2063", linker],
                         [e["message"] if "line" not in e else e["message"][:5] for e in errors])

    def test_project_is_left_alone_and_paths_still_work(self):
        fake = FakeIde()
        answer = ide.build(self.project, ["app/Shop.dpr"], "win64", fake)
        self.assertEqual("built", answer["verdict"])
        self.assertIn("not that it works", answer["note"])
        self.assertEqual(self.before, self.state())
        self.assertIn(f"in '{self.root / 'lib' / 'Tray.pas'}'".replace("It's", "It''s"), fake.files["Shop.dpr"])
        self.assertIn("{$R *.res}", fake.files["Shop.dpr"])
        self.assertIn(">Win64</Platform>", fake.files["Shop.dproj"])

    def test_one_refusal_does_not_hide_the_other_programs(self):
        fake = FakeIde({"Shop": REFUSAL})
        answer = ide.build(self.project, ["app/Shop.dpr", "app/Tool.dpr", "lib/Tray.pas", "lib/Other.pas"],
                           "win32", fake)
        self.assertEqual(["refused", "built", "built"], [r["status"] for r in answer["results"]])
        self.assertEqual(["lib/Tray.pas", "lib/Other.pas"], answer["results"][2]["files"])
        self.assertEqual("refused", answer["verdict"])
        self.assertEqual(2, fake.calls)

    def test_both_targets_and_names_alone(self):
        fake = FakeIde({"Shop_64": REFUSAL})
        answer = ide.build(self.project, ["Shop"], ide=fake)
        self.assertEqual([("win32", "built"), ("win64", "refused")], [(r["target"], r["status"]) for r in answer["results"]])
        self.assertEqual("app/Shop.dpr", answer["results"][1]["errors"][1]["file"])
        self.assertNotIn("risks_left", answer)
        self.assertIn("program Shop_64;", fake.files["Shop_64.dpr"])
        self.assertIn("$(Platform)'==''\">Win64<", fake.files["Shop_64.dproj"])

    def test_run(self):
        (self.root / "app/Try.dpr").write_text("program Try;\n{$APPTYPE CONSOLE}\nuses Tray;\nbegin\nend.\n")
        outcomes = iter([{"status": "passed", "exit_code": 0, "output": "OK"},
                         {"status": "failed", "exit_code": "0xc0000005", "output": ""}])
        real, ide.execute = ide.execute, lambda program: next(outcomes)
        self.addCleanup(setattr, ide, "execute", real)
        answer = ide.build(self.project, ["Try"], ide=FakeIde(), run=True)
        self.assertEqual(("failed", "0xc0000005"), (answer["verdict"], answer["results"][1]["exit_code"]))
        for files in (["Shop"], ["Tray"]):      # a program with windows, and a unit
            with self.assertRaisesRegex(ToolError, "console"):
                ide.build(self.project, files, ide=FakeIde(), run=True)

    def test_execute(self):
        # Two small programs that every Windows with Git has: git alone ends with 1, hostname with 0.
        self.assertEqual(("failed", 1), tuple(ide.execute(shutil.which("git"))[k] for k in ("status", "exit_code")))
        self.assertEqual("passed", ide.execute(Path(shutil.which("hostname")))["status"])
        self.assertEqual("failed", ide.execute(self.root / "none.exe")["status"])

    def test_one_at_a_time(self):
        with ide.one_at_a_time(1):
            code = (f"import sys; sys.path.insert(0, {str(ROOT / 'src')!r})\nfrom delphi_migration_helper import ide\n"
                    "with ide.one_at_a_time(0.1): pass")
            done = subprocess.run([sys.executable, "-c", code], capture_output=True, text=True)
            self.assertIn("Another migration has been using Delphi", done.stderr)
        with ide.one_at_a_time(0.1):
            pass

    def test_settings_of_a_newer_project(self):
        (self.root / "app/Shop.dproj").write_text(
            "<PropertyGroup><DCC_UnitSearchPath>..\\vendor;$(BDSLIB)\\x;$([System.IO.File]::Delete('a'));$(DCC_UnitSearchPath)"
            "</DCC_UnitSearchPath><DCC_Define>RETAIL;$(DCC_Define)</DCC_Define><PreBuildEvent>del *</PreBuildEvent></PropertyGroup>")
        fake = FakeIde()
        ide.build(self.project, ["app/Shop.dpr"], ide=fake)
        made = fake.files["Shop.dproj"]
        for wanted in ("vendor;$(BDSLIB)\\x;", "DEBUG;RETAIL;"):
            self.assertIn(wanted, made)
        for refused in ("PreBuildEvent", "System.IO"):
            self.assertNotIn(refused, made)

    def test_guards(self):
        for files, target, fake, words in (([], "win32", FakeIde(), "at least one"),
                                           (["app/Shop.dpr"], "linux", FakeIde(), "win32, win64 or both"),
                                           (["../x.pas"], "win32", FakeIde(), "outside"),
                                           (["app/Shop.dpr"], "win32", FakeIde(silent=True), "without saying why"),
                                           (["app/Shop.dpr"], "win32", "off", "turned off"),
                                           (["app/Shop.dpr"], "win32", "C:/no/bds.exe", "not found")):
            with self.assertRaisesRegex(ToolError, words):
                ide.build(self.project, files, target, fake)


if __name__ == "__main__":
    unittest.main()
