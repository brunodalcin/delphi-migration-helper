"""Build a folder of Delphi projects with nobody at the keyboard, also in the Community Edition.

python evals/delphi_build.py FOLDER [--json FILE] [--minutes 20]

FOLDER holds an All.groupproj, such as the ones that evals/harness.py delphi and evals/abbrevia/delphi.py write.
The Community Edition has no command line compiler, but its IDE builds a project given with -b. The IDE stops at
the first project that fails and waits for OK. This presses it, keeps the messages, and builds the rest.
A Delphi window opens meanwhile. Only the Delphi started here is closed; one that was already open is left alone.
"""
import argparse
import json
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
from delphi_migration_helper import ide     # noqa: E402
from delphi_migration_helper.project import ToolError     # noqa: E402


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("folder", type=Path)
    parser.add_argument("--json", type=Path)
    parser.add_argument("--minutes", type=float, default=20)
    args = parser.parse_args()
    begin = time.time()
    try:
        program = ide.find_ide()
        built = ide.build_group(args.folder, args.minutes * 60, lambda group, limit: ide.run_ide_alone(program, group, limit))
    except ToolError as error:
        sys.exit(str(error))
    found = {name: [] if good else ide.failures(log) for name, (good, log) in built.items()}
    for project, errors in found.items():
        print(f"{project}: {'does not build' if errors else 'built'}")
        for error in errors:
            print("   ", error)
    print(f"{sum(not e for e in found.values())} of {len(found)} built in {time.time() - begin:.0f} seconds")
    if args.json:
        args.json.write_text(json.dumps(found, indent=1, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
