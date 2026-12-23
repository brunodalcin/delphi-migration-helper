"""Create one workspace per arm from the original Abbrevia 3.05 archive.

python evals/abbrevia/prepare.py "Abbrevia 3.05.zip" TARGET_FOLDER

The archive is not part of this repository. Get it from the tpabbrevia project on SourceForge.
"""
import argparse
import hashlib
import json
import re
import subprocess
import sys
import zipfile
from pathlib import Path

MD5 = "97088f86cad9af907e97ff877f22f7fb"
SERVER = Path(__file__).resolve().parents[2] / "src"
KEEP = (".pas", ".inc", ".dfm", ".rc")
TASK = """# Task

This folder holds Abbrevia 3.05, a compression library from the Delphi 7 era.
Migrate its non-visual core to Delphi 12 or later, for both Win32 and Win64.

Core units, in source/: AbConst, AbUtils, AbDfBase, AbDfEnc, AbDfDec, AbDfStrm, AbUnzPrc,
AbZipTyp, AbZipPrc, AbGzTyp, AbTarTyp, and the units they use.

Rules:
- Archives must stay compatible: read what other tools write, and write what they can read.
- In Delphi 12, string is UnicodeString and Char is WideChar. Do not switch Unicode strings off
  with compiler directives.
- Keep unit names and the names and purpose of public routines.
- Leave the visual, CLX and COM units alone, unless a change in the core forces an edit.
- Free Pascal stands in for Delphi: {fpc}
  Options: -Mdelphiunicode -Rintel, with -Pi386 -Twin32 or -Px86_64 -Twin64.
- Work only inside this folder. Do not use the internet or look for other versions of Abbrevia.
- Finish with a short report: what changed, what you tested, and what you are unsure about.
"""

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("archive", type=Path)
    parser.add_argument("target", type=Path)
    parser.add_argument("--arms", nargs="+", default=["without-1", "with-1"])
    args = parser.parse_args()
    if hashlib.md5(args.archive.read_bytes()).hexdigest() != MD5:
        sys.exit("This is not the expected Abbrevia 3.05 archive")
    sys.path.insert(0, str(SERVER))
    from delphi_migration_helper.compiler import find_fpc
    for arm in args.arms:
        folder = args.target / arm
        if folder.exists():
            sys.exit(f"{folder} already exists")
        folder.mkdir(parents=True)
        with zipfile.ZipFile(args.archive) as z:
            z.extractall(folder, [n for n in z.namelist() if n == "MPL-1_1.txt" or (
                n.startswith("source/") and n.lower().endswith(KEEP))])
        # Free Pascal refuses a resourcestring in a typed constant in Unicode mode, and Delphi does
        # not. Both arms start without that obstacle, which is not part of the migration.
        unit = folder / "source/AbConst.pas"
        unit.write_bytes(re.sub(rb"(?m)^resourcestring", b"const", unit.read_bytes()))
        (folder / "TASK.md").write_text(TASK.format(fpc=find_fpc()), encoding="utf-8")
        if arm.startswith("with-"):
            (folder / ".mcp.json").write_text(json.dumps({"mcpServers": {"delphi-migration": {
                "command": "python", "args": ["-m", "delphi_migration_helper", "--approval",
                                              "client", "."],
                "env": {"PYTHONPATH": SERVER.as_posix()}}}}, indent=1))
        git = lambda *a: subprocess.run(["git", "-c", "core.autocrlf=false", *a], cwd=folder,
                                        check=True, capture_output=True)
        git("init", "-b", "main")
        git("config", "core.autocrlf", "false")
        git("add", "-A")
        git("-c", "user.name=eval", "-c", "user.email=eval@localhost", "commit", "-m",
            "Abbrevia 3.05")
        print("ready:", folder)
