"""Create the folder for the migrating session: the system, its documents, the task and the server.

python demo/checks/prepare.py NEW_FOLDER

Keep it away from this repository, which holds the checks and the reference solution.
"""
import json
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "src"))
from delphi_migration_helper.compiler import find_fpc     # noqa: E402

TASK = """# Task

This folder holds Mercadinho, a small shop system written in Delphi 7: code in src, documents in
docs. Migrate it to Delphi 13, for both Win32 and Win64.

Rules:
- The screens and the files must keep working as docs describes.
- In Delphi 13, string is UnicodeString and Char is WideChar. Do not switch Unicode strings off
  with compiler directives.
- Keep the names of units, screens, components and public routines.
- Use the delphi-migration server to analyze, search, propose, apply and test each change.
- Free Pascal stands in for Delphi, only for units without screens: {fpc}
  There is no Delphi in this session. Screens will be built and tested later by someone else.
- Work only inside this folder and do not use the internet.
- Finish with a short report: what changed, what you tested, and what you are unsure about.
"""

if __name__ == "__main__":
    target = Path(sys.argv[1]).resolve()
    if target.exists():
        sys.exit(f"{target} already exists")
    shutil.copytree(ROOT / "demo/legacy", target)
    (target / "TASK.md").write_text(TASK.format(fpc=find_fpc()), encoding="utf-8")
    (target / ".mcp.json").write_text(json.dumps({"mcpServers": {"delphi-migration": {
        "command": "python", "args": ["-m", "delphi_migration_helper", "--approval", "client", "."],
        "env": {"PYTHONPATH": (ROOT / "src").as_posix()}}}}, indent=1))
    git = lambda *a: subprocess.run(["git", *a], cwd=target, check=True, capture_output=True)
    git("init", "-b", "main")
    git("config", "core.autocrlf", "false")
    git("add", "-A")
    git("-c", "user.name=demo", "-c", "user.email=demo@localhost", "commit", "-m",
        "Mercadinho in Delphi 7")
    print("ready:", target)
