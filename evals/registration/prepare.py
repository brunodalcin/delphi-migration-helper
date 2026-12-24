"""Get the registration system and its libraries, or create Delphi projects for copies of it.

python evals/registration/prepare.py get SOURCES_FOLDER
python evals/registration/prepare.py create SOURCES_FOLDER PROJECTS_FOLDER NAME=COPY_OF_THE_SYSTEM...

"get" downloads three repositories from GitHub at a fixed commit. None of their code is in this repository.
"create" writes one Win32 project per copy and All.groupproj, for evals/delphi_build.py. The program comes with
32-bit DLLs only, so there is no Win64.
"""
import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "abbrevia"))
SOURCES = {     # folder: repository, commit, folders to keep (all when empty)
    "system": ("ander1code/crud_delphi_sqlite", "8bb0e9617438647b7d50ad388f478e574d4eedf8", ()),
    "zeos": ("marsupilami79/zeoslib", "e5edce64b0ae6f84d649f997ed7153bf88049c64", ("src",)),
    "rxlib": ("sappansap/rxlib", "afc75bc480fc7c9c5d132726456519670d6c6423", ("units", "Doc"))}
SPACES = "System;Datasnap;Vcl;Vcl.Imaging;Vcl.Samples;Winapi;System.Win;Data;Data.Win;Soap;Xml;Xml.Win;Web;"


def get(folder):
    for name, (repository, commit, keep) in SOURCES.items():
        target = folder / name
        if target.exists():
            print(name, "is already there")
            continue
        git = lambda *args: subprocess.run(["git", "-C", str(target), *args], check=True)
        target.mkdir(parents=True)
        git("init", "-q")
        git("config", "core.autocrlf", "false")
        git("remote", "add", "origin", f"https://github.com/{repository}.git")
        if keep:
            git("sparse-checkout", "set", *keep)
        git("fetch", "-q", "--depth", "1", "--filter=blob:none", "origin", commit)
        git("checkout", "-q", "FETCH_HEAD")
        print(name, commit[:7])
    adapt_rxlib(folder / "rxlib/units/Rx.inc")


def adapt_rxlib(file):
    """RxLib knows Delphi up to 10.3 (VER330). Treat Delphi 13 (VER370) like that."""
    text = file.read_bytes()
    if b"{$IFDEF VER370}" not in text:
        assert text.count(b"{$IFDEF VER330}") == 1
        file.write_bytes(text.replace(b"{$IFDEF VER330}", b"{$IFDEF VER370}"))


def create(sources, folder, copies):
    from delphi import create as projects_for, write_group
    libraries = [sources / "zeos/src" / d for d in ("core", "component", "dbc", "parsesql", "plain")]
    path = ";".join(map(str, [*libraries, sources / "rxlib/units", HERE / "stand-ins"]))
    names = []
    for copy in copies:
        name, app = copy.split("=", 1)
        app = Path(app).resolve()
        # Same program file as in the copy. Only the paths change, because the project is in another folder.
        text = re.sub(r"(?i)(\bin\s+')(?![a-z]:)([^']+)'", lambda m: f"{m[1]}{app}\\{m[2]}'",
                      (app / "CrudApp.dpr").read_text("cp1252"))
        folder.mkdir(parents=True, exist_ok=True)
        (folder / "CrudApp.dpr").write_text(text, "cp1252")
        projects_for(folder, [f"{name}={path}"], folder / "CrudApp.dpr")
        (folder / "CrudApp.dpr").unlink()
        for extra in folder.glob(f"{name}64.*"):
            extra.unlink()
        shutil.copy(app / "CrudApp.res", folder / f"{name}32.res")
        project = folder / f"{name}32.dproj"
        project.write_text(project.read_text("utf-8").replace("<DCC_Namespace>System;", f"<DCC_Namespace>{SPACES}")
                           .replace("<DCC_ConsoleTarget>true", "<DCC_ConsoleTarget>false"), "utf-8")
        names.append(f"{name}32")
    write_group(folder, names)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("action", choices=["get", "create"])
    parser.add_argument("sources", type=Path)
    parser.add_argument("projects", type=Path, nargs="?")
    parser.add_argument("copies", nargs="*", metavar="NAME=COPY")
    args = parser.parse_args()
    if args.action == "get":
        get(args.sources.resolve())
    elif args.projects and args.copies:
        create(args.sources.resolve(), args.projects.resolve(), args.copies)
    else:
        parser.error("create needs PROJECTS_FOLDER and at least one NAME=COPY")
