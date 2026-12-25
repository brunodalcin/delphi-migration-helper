"""End-to-end tests: a real server process, a real Git repository, a real compiler."""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
from delphi_migration_helper import analyzer, compiler, project     # noqa: E402

ENV = os.environ | {"PYTHONPATH": str(ROOT / "src"), "GIT_CONFIG_GLOBAL": os.devnull,
                    "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@example.com",
                    "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@example.com"}
try:
    compiler.find_fpc()
    HAS_FPC = True
except project.ToolError:
    HAS_FPC = False
EDITS = [{"file": "src/MenuAcoes.pas", "old_text": "Integer(Acao)", "new_text": "NativeInt(Acao)"},
         {"file": "src/AtalhosTeclado.pas", "old_text": "Valor: Longint", "new_text":
          "Valor: NativeInt"},
         {"file": "src/Despachante.pas", "old_text": "Codigo: Integer", "new_text":
          "Codigo: NativeInt"}]


class Client:
    def __init__(self, folder, answer=None, extra=()):
        self.answer, self.questions, self.count = answer, [], 0
        self.process = subprocess.Popen(
            [sys.executable, "-m", "delphi_migration_helper", str(folder), *extra], env=ENV,
            stdin=subprocess.PIPE, stdout=subprocess.PIPE)
        ability = {"elicitation": {}} if answer is not None else {}
        self.info = self.request("initialize", {"protocolVersion": "2025-06-18",
                                                "capabilities": ability, "clientInfo": {}})
        self.write({"method": "notifications/initialized"})

    def write(self, message):
        self.process.stdin.write(json.dumps({"jsonrpc": "2.0", **message}).encode() + b"\n")
        self.process.stdin.flush()

    def request(self, method, params=None):
        self.count += 1
        self.write({"id": self.count, "method": method, "params": params or {}})
        while True:
            message = json.loads(self.process.stdout.readline())
            if message.get("method") == "elicitation/create":
                self.questions.append(message["params"]["message"])
                self.write({"id": message["id"], "result": self.answer})
                continue
            assert message["id"] == self.count, message
            return message

    def tool(self, name, **args):
        result = self.request("tools/call", {"name": name, "arguments": args})["result"]
        text = result["content"][0]["text"]
        return (True, text) if result["isError"] else (False, json.loads(text))

    def close(self):
        self.process.stdin.close()
        self.process.wait(10)
        self.process.stdout.close()


YES = {"action": "accept", "content": {"approve": True}}


class ServerTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.addCleanup(temp.cleanup)
        self.folder = Path(temp.name) / "armazem"
        shutil.copytree(ROOT / "evals/hard/system", self.folder)
        (self.folder / "tests").mkdir()
        shutil.copy(ROOT / "evals/hard/hidden/h04/CaseTest.dpr", self.folder / "tests")
        shutil.copy(ROOT / "evals/hidden/TestKit.pas", self.folder / "tests")
        self.git("init", "-q", "-b", "main")
        self.git("add", ".")
        self.git("commit", "-q", "-m", "start")

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.folder, env=ENV, check=True,
                              capture_output=True, text=True).stdout.strip()

    def client(self, *args, **kwargs):
        client = Client(self.folder, *args, **kwargs)
        self.addCleanup(client.close)
        return client

    def propose(self, client):
        failed, result = client.tool("propose", summary="Keep Tag pointers whole", edits=EDITS)
        self.assertFalse(failed, result)
        return result["proposal"]

    def test_protocol(self):
        # Any file will do as Delphi, because nothing is built here.
        client = self.client(extra=("--delphi", sys.executable))
        self.assertEqual(client.info["result"]["protocolVersion"], "2025-06-18")
        names = [t["name"] for t in client.request("tools/list")["result"]["tools"]]
        self.assertEqual(names, ["analyze", "search", "propose", "apply", "build", "undo"])
        self.assertIn("Delphi is here", client.info["result"]["instructions"])
        self.assertIn("error", client.request("nope"))
        self.assertTrue(client.tool("search")[0])
        self.assertEqual(client.request("ping")["result"], {})
        client = self.client(extra=("--delphi", "off"))
        self.assertEqual([t["name"] for t in client.request("tools/list")["result"]["tools"]],
                         ["analyze", "search", "propose", "apply", "test", "undo"])
        self.assertNotIn("Delphi is here", client.info["result"]["instructions"])
        self.assertIn("turned off", client.tool("build", files=["src/Despachante.pas"])[1])

    def test_overview_and_names_alone(self):
        client = self.client()
        failed, answer = client.tool("analyze")
        self.assertFalse(failed, answer)
        found = {row["file"]: row["rules"] for row in answer["units_with_findings"]}
        self.assertIn("pointer-cast", found["src/MenuAcoes.pas"])
        self.assertIn("inline-asm", found["src/SomaAsm.pas"])
        self.assertIn("src/CadBanco.pas", answer["no_pattern_found"])
        self.assertEqual("src/MenuAcoes.pas", client.tool("analyze", file="MenuAcoes")[1]["file"])
        self.assertTrue(client.tool("analyze", routine="Abrir")[0])
        self.assertIn("run must be of type boolean", client.tool("build", files=["MenuAcoes"], run="yes")[1])

    @unittest.skipUnless(HAS_FPC, "needs Free Pascal")
    def test_whole_flow(self):
        client = self.client(YES)
        _, report = client.tool("analyze", file="src/MenuAcoes.pas")
        self.assertIn("pointer-cast", [f["rule"] for f in report["findings"]])
        self.assertEqual(report["also_use_tag"],
                         {"src/AtalhosTeclado.pas": ["tag-32bit"],
                          "src/Despachante.pas": ["pointer-cast", "tag-32bit"]})
        _, other = client.tool("analyze", file="src/Assinatura.pas")
        self.assertEqual(other["risks_in_used_units"], {"src/SomaAsm.pas": ["inline-asm"]})
        _, found = client.tool("search", query="Tag componente endereço ação")
        self.assertIn("docs/convencoes-codigo.md", [r["file"] for r in found["results"]])
        tests = ["tests/CaseTest.dpr"]
        first = client.tool("test", tests=tests)[1]
        self.assertEqual(first["verdict"], "failed")
        self.assertIsNone(first["warnings"]["new"])
        key = self.propose(client)
        self.assertEqual(self.git("status", "--porcelain"), "")
        failed, applied = client.tool("apply", proposal=key)
        self.assertFalse(failed, applied)
        self.assertIn("user approved", applied["approval"])
        self.assertIn("+  Componente.Tag := NativeInt(Acao);", client.questions[0])
        self.assertEqual(self.git("branch", "--show-current"), "delphi-migration")
        after = client.tool("test", tests=tests)[1]
        self.assertEqual(after["verdict"], "passed")
        self.assertEqual(after["warnings"]["new"], [])
        only = client.tool("test", units=["src/MenuAcoes.pas"])[1]
        self.assertEqual(only["verdict"], "review by hand")
        self.assertFalse(client.tool("undo", change=key)[0])
        self.assertEqual(self.git("diff", "main", "--stat"), "")
        self.assertIn("already undone", client.tool("undo", change=key)[1])
        self.assertEqual(self.git("status", "--porcelain"), "")

    @unittest.skipUnless(HAS_FPC, "needs Free Pascal")
    def test_only_new_warnings(self):
        unit = self.folder / "src/Avisos.pas"
        unit.write_bytes(b"unit Avisos;\ninterface\nfunction Codigo(P: Pointer): Integer;\n"
                         b"implementation\nfunction Codigo(P: Pointer): Integer;\nbegin\n"
                         b"  Result := Integer(P);\nend;\nend.\n")
        self.git("add", ".")
        self.git("commit", "-qm", "old code with one warning")
        client = self.client(YES)

        def change(old, new):
            _, made = client.tool("propose", summary="x", edits=[
                {"file": "src/Avisos.pas", "old_text": old, "new_text": new}])
            self.assertFalse(client.tool("apply", proposal=made["proposal"])[0])
            return client.tool("test", units=["src/Avisos.pas"])[1]["warnings"]

        # The old warning moves to another line and is not reported.
        moved = change("implementation\n", "implementation\n\n\n")
        self.assertEqual((moved["new"], moved["total"]["win64"] > 0), ([], True))
        new = change("Integer(P);\n", "Integer(P);\n  Result := Result + Integer(P);\n")["new"]
        self.assertEqual([(w["file"], w["times"]) for w in new
                          if "win64" in w["targets"] and "ordinals" in w["message"]],
                         [("Avisos.pas", 1)])
        broken = change("Result + Integer(P)", "Missing")
        self.assertIsNone(broken["new"])
        self.assertIn("does not build", broken["why"])

    @unittest.skipUnless(HAS_FPC, "needs Free Pascal")
    def test_risks_left(self):
        client = self.client(YES)
        rows = lambda result: {(p["file"], p["rule"]) for p in result["risks_left"]["places"]}
        before = client.tool("test", units=["src/MenuAcoes.pas"])[1]
        others = {("src/AtalhosTeclado.pas", "tag-32bit"), ("src/Despachante.pas", "tag-32bit")}
        self.assertLessEqual(others | {("src/MenuAcoes.pas", "pointer-cast")}, rows(before))
        self.assertIn("pointer-cast", before["risks_left"]["why"])
        client.tool("apply", proposal=self.propose(client))
        after = client.tool("test", units=["src/MenuAcoes.pas"])[1]
        self.assertEqual(after["risks_left"]["places"], [])
        self.assertNotIn("risks_left", after["note"])

    @unittest.skipUnless(HAS_FPC, "needs Free Pascal")
    def test_hidden_list_type_never_passes(self):
        unit = "unit {};\ninterface\n{}implementation\nend.\n"
        source = self.folder / "src"
        (source / "Topo.pas").write_text(unit.format("Topo", "uses Meio;\n"))
        (source / "Meio.pas").write_text(unit.format("Meio", "uses Fundo;\n"))
        (source / "Fundo.pas").write_text(unit.format(
            "Fundo", "uses Classes;\nvar Itens: PPointerList;\n"))
        (source / "Prova.dpr").write_text("program Prova;\nuses Topo;\nbegin\nend.\n")
        client = self.client()
        result = client.tool("test", tests=["src/Prova.dpr"])[1]
        self.assertEqual({r["status"] for r in result["results"]}, {"passed"})
        self.assertEqual(result["verdict"], "review by hand")
        first = result["risks_left"]["places"][0]
        self.assertEqual((first["file"], first["rule"], first["lines"]),
                         ("src/Fundo.pas", "list-type", [4]))
        self.assertIn("src/Fundo.pas", result["note"])

    def test_uses(self):
        files = {
            "Tela.pas": "unit Tela;\ninterface\ntype TTela = class(TForm)\n"
                        "  procedure SalvarClick(Sender: TObject);\n  procedure Sozinha;\nend;\n"
                        "procedure Abrir(Codigo: Integer);\nimplementation\n"
                        "procedure TTela.SalvarClick(Sender: TObject);\nbegin\n  Abrir(1);\nend;\n"
                        "procedure TTela.Sozinha;\nbegin\nend;\n"
                        "procedure Abrir(Codigo: Integer);\nbegin\nend;\nend.\n",
            "Tela.dfm": "object Tela: TTela\n  object Salvar: TButton\n"
                        "    OnClick = SalvarClick\n  end\nend\n",
            "Outra.dfm": "object Outra: TOutra\n  OnClick = SalvarClick\nend\n",
            "Velha.dfm": "TPF0 binary",
            "Menu.pas": "unit Menu;\ninterface\nimplementation\nuses Tela;\n// Abrir(2)\n"
                        "procedure Mostrar;\nbegin\n  Abrir(3);\n  Chamar('Abrir');\nend;\nend.\n",
            "Longe.pas": "unit Longe;\ninterface\nimplementation\nprocedure X;\nbegin\n"
                         "  Abrir(4);\nend;\nend.\n"}
        for name, text in files.items():
            (self.folder / "src" / name).write_text(text)
        client = self.client()
        _, report = client.tool("analyze", file="src/Tela.pas")
        self.assertEqual(report["uses"], {
            "SalvarClick": {"form": ["src/Tela.dfm:3 Salvar.OnClick"]},
            "Abrir": {"code": ["src/Menu.pas:8 in Mostrar", "src/Tela.pas:11 in TTela.SalvarClick"],
                      "string": ["src/Menu.pas:9 in Mostrar"]}})
        self.assertEqual(report["no_use_found"], ["Sozinha"])
        self.assertEqual(report["binary_forms_not_read"], ["src/Velha.dfm"])
        _, one = client.tool("analyze", file="src/Tela.pas", routine="Abrir")
        self.assertIn("src/Longe.pas:6 in X", one["uses"]["Abrir"]["code"])
        self.assertTrue(client.tool("analyze", file="src/Tela.pas", routine="a b")[0])

    def test_refusal_changes_nothing(self):
        for answer, expected in (
                ({"action": "decline"}, "declined"),
                ({"action": "cancel"}, "never have seen it"),
                ({"action": "accept", "content": {"approve": False}}, "declined")):
            client = self.client(answer)
            failed, text = client.tool("apply", proposal=self.propose(client))
            self.assertTrue(failed)
            self.assertIn(expected, text)
        self.assertEqual(self.git("branch", "--show-current"), "main")
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_client_without_questions(self):
        client = self.client()
        failed, text = client.tool("apply", proposal=self.propose(client))
        self.assertTrue(failed)
        self.assertIn("--approval client", text)
        other = self.client(extra=["--approval", "client"])
        failed, applied = other.tool("apply", proposal=self.propose(other))
        self.assertFalse(failed, applied)
        self.assertIn("did not ask", applied["approval"])

    def test_guards(self):
        client = self.client(YES)
        edit = lambda **k: client.tool("propose", summary="x", edits=[EDITS[0] | k])
        self.assertIn("outside", edit(file="../x.pas")[1])
        self.assertIn("only", edit(file="docs/backup.md")[1])
        self.assertIn("0 times", edit(old_text="missing")[1])
        self.assertIn("encoding", edit(new_text="'\u4e2d'")[1])
        key = self.propose(client)
        target = self.folder / "src/MenuAcoes.pas"
        original = target.read_bytes()
        target.write_bytes(original + b"\n")
        self.assertIn("uncommitted", client.tool("apply", proposal=key)[1])
        self.git("commit", "-qam", "user edit")
        self.assertIn("changed after", client.tool("apply", proposal=key)[1])
        self.assertEqual(client.questions, [])
        self.assertEqual(target.read_bytes(), original + b"\n")

    def test_undo_blocked_by_later_change(self):
        client = self.client(YES)
        first = self.propose(client)
        client.tool("apply", proposal=first)
        _, second = client.tool("propose", summary="later", edits=[
            {"file": "src/MenuAcoes.pas", "old_text": "NativeInt(Acao)",
             "new_text": "NativeUInt(Acao)"}])
        client.tool("apply", proposal=second["proposal"])
        self.assertIn("Later changes", client.tool("undo", change=first)[1])
        self.assertEqual(self.git("status", "--porcelain"), "")
        self.assertFalse(client.tool("undo", change=second["proposal"])[0])
        self.assertFalse(client.tool("undo", change=first)[0])
        self.assertEqual(self.git("diff", "main", "--stat"), "")

    def test_ansi_and_crlf_survive(self):
        target = self.folder / "src/Acento.pas"
        target.write_bytes("unit Acento;\r\n// opção\r\nX\r\n".encode("cp1252"))
        self.git("add", ".")
        self.git("-c", "core.autocrlf=false", "commit", "-qm", "accent")
        client = self.client(YES)
        _, result = client.tool("propose", summary="x", edits=[
            {"file": "src/Acento.pas", "old_text": "X\n", "new_text": "ção\nY\n"}])
        self.assertFalse(client.tool("apply", proposal=result["proposal"])[0])
        self.assertEqual(target.read_bytes(),
                         "unit Acento;\r\n// opção\r\nção\r\nY\r\n".encode("cp1252"))


class AnalyzerTest(unittest.TestCase):
    def test_ignores_comments_and_strings(self):
        self.assertEqual(analyzer.analyze("{ asm } // asm\nS := 'asm Ord(S[1])';"), [])


if __name__ == "__main__":
    unittest.main()
