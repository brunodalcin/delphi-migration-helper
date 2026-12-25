"""Old projects are untidy. Each test here is a defect that a reviewer reproduced, and that must not come back."""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / "src"), str(ROOT / "tests")]
from delphi_migration_helper import analyzer, compiler, ide, project, search     # noqa: E402
from delphi_migration_helper.changes import BRANCH, Changes     # noqa: E402
from delphi_migration_helper.project import Project, ToolError     # noqa: E402
from test_ide import FakeIde     # noqa: E402
from test_server import HAS_FPC, YES, Client     # noqa: E402

ORDERS = "unit Orders;\ninterface\nfunction V: Integer;\nimplementation\nfunction V: Integer;\nbegin\n  Result := {};\nend;\nend.\n"
CHECK = "program T;\n{$APPTYPE CONSOLE}\nuses Orders;\nbegin\n  if V <> 1 then Halt(1);\nend.\n"
PLAIN = "unit {};\ninterface\nimplementation\nend.\n"


class Untidy(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()

    def make(self, files, codepage=None):
        for name, text in files.items():
            full = self.root / name
            full.parent.mkdir(parents=True, exist_ok=True)
            full.write_bytes(text if isinstance(text, bytes) else text.encode())
        return Project(self.root, codepage)

    def git(self, *args):
        return subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@example.com", *args], cwd=self.root, check=True,
                              capture_output=True, text=True).stdout.strip()

    def repository(self, files):
        made = self.make(files)
        for args in (["init", "-q", "-b", "main"], ["config", "user.name", "t"], ["config", "user.email", "t@example.com"],
                     ["config", "core.autocrlf", "false"], ["add", "."], ["commit", "-qm", "1"]):
            self.git(*args)
        return made


class TwoCopiesTest(Untidy):
    """Backup/Orders.pas once gave a pass to a program that ships src/Orders.pas."""

    def files(self, program=CHECK, old="Backup"):
        return {"src/Orders.pas": ORDERS.format(2), f"{old}/Orders.pas": ORDERS.format(1), "tests/T.dpr": program}

    def test_asks_which_copy(self):
        made = self.make(self.files())
        for tool in (lambda: made.folders([self.root / "tests/T.dpr"]), lambda: ide.build(made, ["tests/T.dpr"], ide=FakeIde())):
            with self.assertRaisesRegex(ToolError, r"2 different files for the unit Orders: Backup/Orders\.pas, src/Orders\.pas"):
                tool()

    def test_a_named_a_given_and_a_near_copy_come_first(self):
        named = self.make(self.files(CHECK.replace("Orders;", "Orders in '..\\src\\Orders.pas';")))
        self.assertEqual("src", named.folders([self.root / "tests/T.dpr"])[1].name)
        given = self.make(self.files())
        self.assertIn(self.root / "src", given.folders([self.root / "tests/T.dpr", self.root / "src/Orders.pas"])[:2])
        near = self.make(self.files(CHECK.replace("uses Orders", "uses Main"), "Copy")
                         | {"src/Main.pas": PLAIN.format("Main").replace("implementation", "uses Orders;\nimplementation")})
        folders = [f.name for f in near.folders([self.root / "tests/T.dpr"])]
        self.assertLess(folders.index("src"), folders.index("Copy"))

    def test_equal_copies_are_fine(self):
        made = self.make(self.files() | {"Backup/Orders.pas": ORDERS.format(2)})
        self.assertEqual(3, len(made.folders([self.root / "tests/T.dpr"])))

    @unittest.skipUnless(HAS_FPC, "needs Free Pascal")
    def test_the_tested_unit_is_the_right_one(self):
        made = self.make(self.files())
        self.assertEqual("failed", compiler.test(made, None, ["src/Orders.pas"], ["tests/T.dpr"])["verdict"])
        self.assertEqual("passed", compiler.test(made, None, ["Backup/Orders.pas"], ["tests/T.dpr"])["verdict"])


class ProjectFileTest(Untidy):
    def built(self, made, target="win32"):
        fake = FakeIde()
        ide.build(made, ["App.dpr"], target, fake)
        return fake.files["App.dpr"], fake.files["App.dproj"]

    def test_words_in_strings_are_no_uses_clause(self):
        line = "  WriteLn('FAIL in ', Name, ' got');"
        made = self.make({"App.dpr": f"program App;\nuses Foo in 'lib\\Foo.pas' {{in 'x.pas'}};\nbegin\n{line}\nend.\n",
                          "lib/Foo.pas": PLAIN.format("Foo")})
        text = self.built(made)[0]
        self.assertIn(line, text)
        self.assertIn(f"Foo in '{self.root / 'lib' / 'Foo.pas'}' {{in 'x.pas'}};", text)

    def test_settings_of_delphi_7(self):
        (self.root / "Common").mkdir()
        made = self.make({"App.dpr": "program App;\nbegin\nend.\n", "App.dof": "[Directories]\nSearchPath=Common;$(DELPHI)\\Lib\n"
                                                                              "Conditionals=RETAIL;USE_BDE\n"})
        self.assertEqual(([str(self.root / "Common")], ["RETAIL", "USE_BDE"], []), made.settings(self.root / "App.dpr"))
        self.assertIn("RETAIL;USE_BDE", self.built(made)[1])
        (self.root / "App.dof").unlink()
        self.make({"App.cfg": '-U"Common"\n-DRETAIL;USE_BDE\n-$Q+\n'})
        self.assertEqual(["RETAIL", "USE_BDE"], made.settings(self.root / "App.dpr")[1])

    def test_one_configuration_and_one_platform(self):
        group = "<PropertyGroup Condition=\"'$({0})'!=''\"><DCC_Define>{1};$(DCC_Define)</DCC_Define></PropertyGroup>"
        made = self.make({"App.dpr": "program App;\nbegin\nend.\n", "App.dproj": "".join((
            "<PropertyGroup><Config Condition=\"'$(Config)'==''\">Release</Config></PropertyGroup>",
            *(group.format(*g) for g in (("Base", "ALL"), ("Base_Win32", "ONLY32"), ("Cfg_1", "FAST"), ("Cfg_2", "SLOW"))),
            '<BuildConfiguration Include="Release"><Key>Cfg_1</Key></BuildConfiguration>',
            '<BuildConfiguration Include="Debug"><Key>Cfg_2</Key></BuildConfiguration>'))})
        self.assertEqual(["ALL", "ONLY32", "FAST"], made.settings(self.root / "App.dpr", "win32")[1])
        self.assertEqual(["ALL", "FAST"], made.settings(self.root / "App.dpr", "win64")[1])

    @unittest.skipUnless(HAS_FPC, "needs Free Pascal")
    def test_a_test_program_gets_the_defines_of_the_application(self):
        made = self.make({"src/Orders.pas": ORDERS.format("{$IFDEF RETAIL}1{$ELSE}2{$ENDIF}"), "tests/T.dpr": CHECK,
                          "src/App.dpr": "program App;\nbegin\nend.\n", "src/App.dof": "[Directories]\nConditionals=RETAIL\n"})
        answer = compiler.test(made, None, [], ["tests/T.dpr"])
        self.assertEqual(("passed", ["RETAIL"]), (answer["verdict"], answer["results"][0]["defines"]))


class LettersTest(Untidy):
    def test_other_code_page(self):
        text = "program App;\nbegin\n  WriteLn('Привет');\nend.\n"
        made = self.make({"App.dpr": text.encode("cp1251")}, 1251)
        self.assertEqual(text, made.read(self.root / "App.dpr").text)
        fake = FakeIde()
        ide.build(made, ["App.dpr"], "win32", fake)
        self.assertIn("Привет", fake.files["App.dpr"])
        self.assertIn("<DCC_CodePage>1251<", fake.files["App.dproj"])
        change = Changes(made).propose("Greet", [{"file": "App.dpr", "old_text": "Привет", "new_text": "Привет, мир"}])
        self.assertIn("мир", change["diff"])
        self.assertEqual(1, len(search.search(made, "привет")))
        with self.assertRaises(ToolError):
            Project(self.root, 99999)

    def test_damage_and_files_not_read(self):
        lost = "unit {};\ninterface\nconst A = '{}';\nimplementation\nend.\n"
        made = self.make({"Lost.pas": lost.format("Lost", "Op\ufffdo"), "Bare.pas": lost.format("Bare", "Opção"),
                          "Marked.pas": b"\xef\xbb\xbf" + lost.format("Marked", "Opção").encode(),
                          "Ansi.pas": lost.format("Ansi", "Opção").encode("cp1252"),
                          "Wide.pas": lost.format("Wide", "Opção").encode("utf-16"),
                          "Big.pas": PLAIN.format("Big") + "//" + "x" * project.MAX_BYTES})
        self.assertEqual(["Bare.pas", "Lost.pas"], [r["file"] for r in made.broken_letters()])
        self.assertIn("Opção", made.read(self.root / "Wide.pas").text)
        seen = analyzer.overview(made)
        self.assertEqual((["Big.pas"], 2), (seen["not_read_because_too_large"], len(seen["broken_letters"])))

    def test_both_kinds_of_line_end(self):
        made = self.make({"M.pas": b"unit M;\r\ninterface\r\nvar A: Integer;\nB: Integer;\r\nimplementation\r\nend.\r\n"})
        changes = Changes(made)
        key = changes.propose("x", [{"file": "M.pas", "old_text": "unit M;\ninterface", "new_text": "unit M;\n// a\ninterface"}])["proposal"]
        self.assertEqual(b"unit M;\r\n// a\r\ninterface\r\nvar A: Integer;\nB: Integer;\r\nimplementation\r\nend.\r\n",
                         changes.pending[key][1][self.root / "M.pas"][1])


class GitTest(Untidy):
    def test_a_stale_branch_does_not_hide_new_work(self):
        made = self.repository({"U.pas": PLAIN.format("U"), "V.pas": PLAIN.format("V")})
        self.git("branch", BRANCH)
        self.make({"V.pas": PLAIN.format("V") + "// new\n"})
        self.git("commit", "-qam", "2")
        changes = Changes(made)
        key = changes.propose("x", [{"file": "U.pas", "old_text": "interface", "new_text": "interface // m"}])["proposal"]
        with self.assertRaisesRegex(ToolError, "newest commits of main"):
            changes.apply(key)
        self.assertEqual("main", self.git("branch", "--show-current"))
        self.assertIn("// new", (self.root / "V.pas").read_text())
        self.git("branch", "-f", BRANCH, "main")
        self.assertEqual(BRANCH, changes.apply(key)["branch"])

    def test_a_refusal_leaves_the_user_on_the_same_branch(self):
        made = self.repository({"U.pas": PLAIN.format("U")})
        self.git("switch", "-qc", BRANCH)
        self.make({"U.pas": PLAIN.format("U") + "// further\n"})
        self.git("commit", "-qam", "2")
        self.git("switch", "-q", "main")
        changes = Changes(made)
        key = changes.propose("x", [{"file": "U.pas", "old_text": "interface", "new_text": "interface // m"}])["proposal"]
        with self.assertRaisesRegex(ToolError, "still on main"):
            changes.apply(key)
        self.assertEqual("main", self.git("branch", "--show-current"))

    def test_a_cancelled_change_is_not_applied(self):
        self.repository({"U.pas": PLAIN.format("U")})
        client = Client(self.root, YES)
        self.addCleanup(client.close)
        edit = {"file": "U.pas", "old_text": "interface", "new_text": "interface // m"}
        key = client.tool("propose", summary="x", edits=[edit])[1]["proposal"]
        client.write({"id": 99, "method": "tools/call", "params": {"name": "apply", "arguments": {"proposal": key}}})
        question = json.loads(client.process.stdout.readline())
        client.write({"method": "notifications/cancelled", "params": {"requestId": 99}})
        client.write({"id": question["id"], "result": YES})
        self.assertTrue(json.loads(client.process.stdout.readline())["result"]["isError"])
        self.assertEqual("1", self.git("log", "-1", "--format=%s"))


class ProtocolTest(Untidy):
    def test_strange_messages_do_not_end_the_server(self):
        self.make({"U.pas": PLAIN.format("U")})
        client = Client(self.root)
        self.addCleanup(client.close)
        for params in ({"name": ["x"]}, [1], {"name": "analyze", "arguments": {"file": "\ud800.pas"}}):
            client.write({"id": 9, "method": "tools/call", "params": params})
            answer = json.loads(client.process.stdout.readline())
            self.assertTrue("error" in answer or answer["result"]["isError"])
        self.assertFalse(client.tool("analyze")[0])

    def test_signs_of_life(self):
        code = ("import sys, time; from delphi_migration_helper import server; server.PROGRESS_SECONDS = 0.05\n"
                "from delphi_migration_helper.project import Project\n"
                "class Slow(server.Server):\n    def call(self, name, args): time.sleep(0.3); return {}\n"
                "Slow(Project(sys.argv[1])).run()")
        ask = {"jsonrpc": "2.0", "id": 1, "method": "tools/call", "params": {"name": "analyze", "_meta": {"progressToken": "t"}}}
        done = subprocess.run([sys.executable, "-c", code, str(self.root)], input=json.dumps(ask) + "\n", capture_output=True,
                              text=True, env=__import__("test_server").ENV, timeout=60)
        rows = [json.loads(line) for line in done.stdout.splitlines()]
        self.assertGreater(len(rows), 2)
        self.assertEqual(({"t"}, 1), ({r["params"]["progressToken"] for r in rows[:-1]}, rows[-1]["id"]))


if __name__ == "__main__":
    unittest.main()
