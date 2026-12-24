"""Create Delphi projects for each copy of the three libraries, or judge what Delphi built.

python evals/turbopack/ide.py create COPIES_FOLDER PROJECTS_FOLDER
python evals/turbopack/ide.py check PROJECTS_FOLDER [--json FILE]

COPIES_FOLDER is the one made by sources.py. Open All.groupproj and use Project > Build All Projects.
"""
import argparse
import json
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "abbrevia")]
import lockbox     # noqa: E402
import pdf     # noqa: E402
import systools     # noqa: E402
from delphi import create, write_group     # noqa: E402

# The legacy copies are not here: they were made for one-byte strings.
COPIES = {"PowerPDF": ("PdfTool.dpr", {"PdfNow": "PowerPDF-current", "PdfNew": "PowerPDF-migrated"}),
          "LockBox3": ("LockTool.dpr", {"LockNow": "LockBox3-current"}),
          "SysTools": ("StTool.dpr", {"StNow": "SysTools-current", "StNew": "SysTools-migrated"})}


def folders(source):
    """Folders with units of the library itself, without its design time or test code."""
    root = next(f for f in (source / "Source", source / "run") if f.is_dir())
    return ";".join(sorted({str(p.parent) for p in root.rglob("*.pas")
                            if p.parent.name != "COM"}))


def create_all(copies, target):
    projects = []
    for tool, names in COPIES.values():
        projects += create(target, [f"{name}={folders(copies / folder)}"
                                    for name, folder in names.items()], HERE / tool)
    for project in projects:      # SysTools names screen units, such as StdCtrls
        file = target / f"{project}.dproj"
        file.write_text(file.read_text("utf-8").replace("<DCC_Namespace>System;",
                                                        "<DCC_Namespace>System;Vcl;"), "utf-8")
    write_group(target, projects)
    print("the group holds:", ", ".join(projects))


def check(folder):
    results = {}
    for project in sorted(p.stem for p in folder.glob("*.dproj")):
        tool = next(iter(folder.glob(f"out/{project}/*/{project}.exe")), None)
        if not tool:
            results[project] = "not built"
            print(f"{project}: not built")
            continue
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
            base, extra = Path(temp).resolve(), {}
            if project.startswith("Pdf"):
                states, extra = pdf.judge(tool.resolve(), base)
            elif project.startswith("St"):
                states, extra = systools.judge(tool.resolve(), base)
            else:
                states = lockbox.judge(tool.resolve(), base, delphi=True)
        results[project] = {"checks": states, "extra": extra}
        print(f"{project}: {sum(s == 'pass' for s in states.values())}/{len(states)}")
        for name, state in [*states.items(), *extra.items()]:
            if state != "pass":
                print(f"   {name}: {state}")
    return results


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    commands = parser.add_subparsers(dest="action", required=True)
    make = commands.add_parser("create")
    make.add_argument("copies", type=Path)
    make.add_argument("folder", type=Path)
    judge = commands.add_parser("check")
    judge.add_argument("folder", type=Path)
    judge.add_argument("--json", type=Path)
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")      # the results quote text in several languages
    if args.action == "create":
        create_all(args.copies.resolve(), args.folder.resolve())
    else:
        found = check(args.folder.resolve())
        if args.json:
            args.json.write_text(json.dumps(found, indent=1, ensure_ascii=False) + "\n",
                                 encoding="utf-8", newline="\n")
