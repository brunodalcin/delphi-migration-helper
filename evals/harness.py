"""One harness for every migration in this repository: prepare, run, grade and build in Delphi.

python evals/harness.py run DIR [--model sonnet] [--arms with without build] [--rounds 1] [--tasks NAME...]
python evals/harness.py baseline [--json evals/results/baseline.json]
python evals/harness.py fix DIR NEW_DIR evals/results/delphi-errors.json
python evals/harness.py grade DIR [--json evals/results/freepascal.json]
python evals/harness.py delphi DIR PROJECTS_DIR       write the projects for the Delphi IDE
python evals/delphi_build.py PROJECTS_DIR/code        build them, and the same for PROJECTS_DIR/screens
python evals/harness.py judge DIR PROJECTS_DIR [--json evals/results/delphi13.json]

DIR must be outside this repository, so that the model cannot meet the hidden checks. The libraries come
from .cache/turbopack (evals/turbopack/sources.py), the registration system from .cache/registration
(evals/registration/prepare.py get; run it with --tasks registration), and Abbrevia from --abbrevia, a workspace made by
evals/abbrevia/prepare.py. Runs that finished are kept. When the plan's usage limit is reached, the harness
waits and goes on by itself.
"""
import argparse
import contextlib
import importlib.util
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent
sys.path[:0] = [str(p) for p in (HERE, HERE / "models", HERE / "turbopack", HERE / "abbrevia",
                                 REPO / "delphi", REPO / "src")]
import cases     # noqa: E402
import delphi     # noqa: E402
import lockbox     # noqa: E402
import pdf     # noqa: E402
import systools     # noqa: E402
from delphi_migration_helper.compiler import find_fpc, without_unicode     # noqa: E402
from run import HARD_TASK, TASK     # noqa: E402
from validate import NEW, build_and_run, load_cases     # noqa: E402


def load(name, file):
    spec = importlib.util.spec_from_file_location(name, file)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


abbrevia = load("abbrevia_check", HERE / "abbrevia/check.py")
shop = load("shop_judge", REPO / "demo/checks/judge.py")
people = load("registration_prepare", HERE / "registration/prepare.py")
people_judge = load("registration_judge", HERE / "registration/judge.py")

SOURCES = REPO / ".cache/turbopack"
TARGETS = ("win32", "win64")
LIBRARY = """# Task

This folder holds {name}, a library from the Delphi 7 era. Its maintainers already changed it so that it
builds in current Delphi, but nobody checked that it still does what it did. Some of it may be broken and some
may be fine. Make it work in Delphi 13, for Win32 and Win64, as it did in Delphi 7.

- The code to correct is in `source`. In scope: {scope}.
{legacy}- Text that goes into files must keep the format and the encoding it had.
- In Delphi 13, string is UnicodeString and Char is WideChar. Do not switch Unicode strings off with
  compiler directives.
- Keep unit names and the names and purpose of public routines. Leave working code alone.
- Do not look for other versions of this library and do not use the internet.
"""
OLD = """- `legacy` holds the version for Delphi 7, for reference. It can be built with -Mdelphi, -Pi386 and
  -Twin32{extra}. Do not change it.
"""
SHOP = """# Task

This folder holds Mercadinho, a small shop system written in Delphi 7: code in src, documents in docs.
Migrate it to Delphi 13, for both Win32 and Win64.

- The screens and the files must keep working as docs describes.
- In Delphi 13, string is UnicodeString and Char is WideChar. Do not switch Unicode strings off with
  compiler directives.
- Keep the names of units, screens, components and public routines.
- There is no Delphi here. Free Pascal can only build the units without screens. The screens will be built
  and tested later by someone else.
- Do not use the internet.
"""
PEOPLE = """# Task

The folder `system` holds a registration system written in Delphi 7: login, main window, registration of people,
search and a report, with an SQLite database. Migrate it to Delphi 13, for Win32 only, because its DLLs are 32-bit.

- Every screen must keep doing what it did, with the DLLs and the data that come with it.
- It will be built with the libraries in `libraries`: ZeosLib 8 and RxLib. Read them, but do not change them.
- QuickReport is not here. `libraries/quickreport` has empty classes with the same names, and the program will be built
  with them. The report will not be tested.
- In Delphi 13, string is UnicodeString and Char is WideChar. Do not switch Unicode strings off with
  compiler directives.
- Keep the names of units, screens, components and public routines, and the texts on the screen.
- {delphi} Free Pascal can only build units without screens. The program will be built and tested later by someone
  else.
- Do not look for other versions of this system and do not use the internet.
"""


def compiler():
    return cases.COMPILER.format(fpc=Path(find_fpc(None)).as_posix())


def quiet(function, *args):
    with contextlib.redirect_stdout(io.StringIO()):
        return function(*args)


class Case:
    """One of the 20 small cases."""

    def __init__(self, name, group, source, hidden):
        self.name, self.group, self.source, self.hidden = name, group, source, hidden
        self.key = "C" + re.match(r"h?\d+", name)[0].upper()

    def prepare(self, folder, _):
        if self.group == "hard":
            shutil.copytree(self.source.parent, folder)
            text = HARD_TASK.format(unit=json.loads((self.hidden / "case.json").read_text())["unit"])
        else:
            (folder / "src").mkdir(parents=True)
            for file in self.source.glob("*.pas"):
                shutil.copy(file, folder / "src")
            text = TASK.format(**json.loads((self.source / "task.json").read_text())).replace(
                "in this folder", "in src")
        return text

    def code(self, folder):
        return folder / "src"

    def grade(self, folder):
        fpc = find_fpc(None)
        return {t: {"behaviour": state if state == "pass" else f"{state}: {detail.strip()[-300:]}"}
                for t in TARGETS for state, detail in [build_and_run(
                    fpc, [folder / "src"], self.hidden, t, NEW, 60)]}

    def tool(self):
        return self.hidden / "CaseTest.dpr"

    def paths(self, folder):
        return [folder / "src", HERE / "hidden"]

    def judge(self, exe, base):
        done = subprocess.run([str(exe)], cwd=base, capture_output=True, text=True, errors="replace",
                              timeout=60)
        good = done.returncode == 0 and done.stdout.strip() == "PASS"
        return {"behaviour": "pass" if good else f"exit {done.returncode}: {done.stdout[-300:]}"}


class Library:
    group = "library"

    def __init__(self, name, key, scope, tool, legacy=None, now=None):
        self.name, self.key, self.scope, self.program = name, key, scope, tool
        self.legacy, self.now = legacy, now

    def code(self, folder):
        return folder / "source"

    def tool(self):
        return self.program

    def text(self, legacy=""):
        return LIBRARY.format(name=self.name, scope=self.scope, legacy=legacy)

    def checked(self, results):
        return {r["target"]: r["checks"] or {"build": r.get("tool", "does not build")[-300:]}
                for r in results}


class Adapted(Library):
    """PowerPDF and SysTools. The model starts from the copy that Free Pascal can build."""

    def __init__(self, module, *args, **more):
        super().__init__(*args, **more)
        self.module = module

    def prepare(self, folder, _):
        folder.mkdir(parents=True)
        pdf_like = self.module is pdf
        old = {} if pdf_like else {"old": True}
        self.module.adapt(SOURCES / self.now, folder / "source")
        self.module.adapt(SOURCES / self.legacy, folder / "legacy", **old)
        return self.text(OLD.format(extra="" if pdf_like else ", plus -Sm -dCompilerVersion:=15"))

    def grade(self, folder):
        real = self.module.adapt
        copy = lambda source, target, *_: shutil.copytree(source, target)
        with LOCK:      # the copy is adapted already, so it is built as it is
            self.module.adapt = copy
            try:
                return self.checked([self.module.check(folder / "source", t, "delphiunicode")
                                     for t in TARGETS])
            finally:
                self.module.adapt = real

    def paths(self, folder):
        """Without the two small units that stand in for parts of Delphi."""
        clean = folder.parent / f"{folder.name}-delphi"
        shutil.rmtree(clean, ignore_errors=True)
        shutil.copytree(folder / "source", clean, ignore=shutil.ignore_patterns(
            "AnsiStrings.pas", "StdCtrls.pas", "*.o", "*.ppu", "*.exe"))
        return [clean]

    def judge(self, exe, base):
        return self.module.judge(exe, base)[0]


class LockBox(Library):
    def prepare(self, folder, _):
        folder.mkdir(parents=True)
        shutil.copytree(SOURCES / self.now, folder / "source")
        return self.text("- Free Pascal does not know attributes, such as [DesignDescription(...)], so it "
                         "cannot build some units as they are.\n")

    def grade(self, folder):
        return self.checked([lockbox.check(folder / "source", t) for t in TARGETS])

    def paths(self, folder):
        return sorted({p.parent for p in (folder / "source").rglob("*.pas")})

    def judge(self, exe, base):
        return lockbox.judge(exe, base, delphi=True)


class Abbrevia(Library):
    def prepare(self, folder, args):
        origin = args.abbrevia.resolve()
        git = ["git", "-c", "core.autocrlf=false"]
        first = subprocess.run([*git, "rev-list", "--max-parents=0", "HEAD"], cwd=origin, check=True,
                               capture_output=True, text=True).stdout.strip()
        folder.mkdir(parents=True)
        packed = subprocess.run([*git, "archive", first], cwd=origin, check=True,
                                capture_output=True).stdout
        subprocess.run(["tar", "-xf", "-"], cwd=folder, input=packed, check=True)
        (folder / ".mcp.json").unlink(missing_ok=True)
        return None     # it brings its own task text

    def grade(self, folder):
        return self.checked([abbrevia.check(folder / "source", t, "delphiunicode") for t in TARGETS])

    def paths(self, folder):
        return [folder / "source"]

    def judge(self, exe, base):
        return abbrevia.judge(exe, base)


class Shop:
    """The demo with screens. Free Pascal only sees its units without screens."""
    name, key, group = "mercadinho", "Shop", "screens"

    def prepare(self, folder, _):
        shutil.copytree(REPO / "demo/legacy", folder)
        return SHOP

    def code(self, folder):
        return folder / "src"

    def grade(self, folder):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            shop.logic(folder / "src", False)
        return {line.split(":")[0]: {"files": line.split(": ", 1)[1]}
                for line in out.getvalue().splitlines() if re.match(r"win\d\d: ", line)}


class Registration:
    """A system with screens and a database that we did not write. It has a judge of its own."""
    name, key, group = "registration", "Reg", "registration"
    sources = REPO / ".cache/registration"

    def prepare(self, folder, _):
        folder.mkdir(parents=True)
        hide = shutil.ignore_patterns(".git")
        shutil.copytree(self.sources / "system", folder / "system", ignore=hide)
        shutil.copytree(self.sources / "zeos/src", folder / "libraries/zeos", ignore=hide)
        shutil.copytree(self.sources / "rxlib/units", folder / "libraries/rxlib", ignore=hide)
        shutil.copytree(HERE / "registration/stand-ins", folder / "libraries/quickreport")
        return PEOPLE.format(delphi="Delphi 13 is here, but only through the tool `build` of the MCP server."
                             if "-build-" in folder.parent.name else "There is no Delphi here.")

    def code(self, folder):
        return folder / "system"

    def grade(self, folder):
        return {}       # Free Pascal cannot build the screens


SECOND = """

# Where it stands

An earlier session did this migration in this folder. Delphi 13 does not build the result. It says:

```
{errors}
```

Correct the code so that it builds in Delphi 13 and still works. The same mistake may be in other places.
"""
LOCK = threading.RLock()
TASKS = [Case(c, "pilot", s, h) for c, s, h in load_cases("pilot")]
TASKS += [Case(c, "hard", s, h) for c, s, h in load_cases("hard")]
TASKS += [
    Shop(),
    Adapted(pdf, "powerpdf", "Pdf", "PdfDoc and the Pdf units it uses, which write documents in Western, "
            "Japanese and Chinese fonts",
            HERE / "turbopack/PdfTool.dpr", legacy="PowerPDF-legacy", now="PowerPDF-current/Source"),
    Adapted(systools, "systools", "St", "StMime, StRegEx, StMerge, StBase, StStrL, StOStr, StUtils and "
            "StLArr", HERE / "turbopack/StTool.dpr", legacy="SysTools-legacy/source",
            now="SysTools-current/source"),
    LockBox("lockbox3", "Lock", "the hashes, the ciphers and what they use, in `source/hashes`, "
            "`source/ciphers`, `source/cryptography` and `source/utilities`",
            HERE / "turbopack/LockTool.dpr", now="LockBox3-current/run"),
    Abbrevia("abbrevia", "Ab", "", HERE / "abbrevia/AbTool.dpr")]
BY_NAME = {t.name: t for t in [*TASKS, Registration()]}     # not in TASKS: only runs when it is named


def prepare(task, folder, args):
    if folder.exists():
        shutil.rmtree(folder, onexc=lambda f, p, e: (os.chmod(p, 0o700), f(p)))
    text = task.prepare(folder, args)
    if text:
        (folder / "TASK.md").write_text(text + compiler(), encoding="utf-8")
    (folder / ".gitignore").write_text("*.o\n*.ppu\n*.exe\n*.or\n*.res\n")
    for command in (["init", "-b", "main"], ["config", "core.autocrlf", "false"],
                    ["config", "user.name", "eval"], ["config", "user.email", "eval@localhost"],
                    ["add", "-A"], ["commit", "-m", "Before the migration"]):
        subprocess.run(["git", *command], cwd=folder, check=True, capture_output=True)


def run_all(args):
    base = args.dir.resolve()
    if base.is_relative_to(REPO):
        sys.exit("DIR must be outside this repository")
    claude = os.environ.get("CLAUDE") or shutil.which("claude")
    if not claude:
        sys.exit("Claude Code not found. Set CLAUDE to its path.")
    base.mkdir(parents=True, exist_ok=True)
    if not (base / "server").exists():      # a copy, so its path does not lead to this repository
        shutil.copytree(REPO / "src", base / "server",
                        ignore=shutil.ignore_patterns("__pycache__", "*.egg-info"))

    def one(job):
        number, arm, task = job
        folder = base / f"{args.model}-{arm}-{number}" / task.name
        log = folder.parent / f"{task.name}.jsonl"
        for attempt in range(40):
            if cases.finished(log):
                return
            prepare(task, folder, args)
            began = time.time()
            cases.start(claude, base, args.model, arm, folder, log, args.minutes)
            result = cases.read_log(log)[0] or {}
            if cases.finished(log):
                print(f"{arm} round {number} {task.name}: done, {(time.time() - began) / 60:.1f} min, "
                      f"${result.get('total_cost_usd', 0):.2f}", flush=True)
                return
            print(f"{arm} round {number} {task.name}: stopped, {str(result.get('result'))[:120]}. "
                  "Trying again in 10 minutes", flush=True)
            time.sleep(600)

    wanted = [BY_NAME[n] for n in args.tasks] if args.tasks else TASKS[::-1]     # the long ones first
    jobs = [(n, a, t) for n in args.rounds for t in wanted for a in args.arms]
    with ThreadPoolExecutor(args.jobs) as pool:
        list(pool.map(one, jobs))


def second_chance(args):
    """Give runs that Delphi refused to a new session, with the messages of Delphi and nothing else."""
    first, base = args.first.resolve(), args.dir.resolve()
    claude = os.environ.get("CLAUDE") or shutil.which("claude")
    if base.is_relative_to(REPO) or not claude:
        sys.exit("DIR must be outside this repository, and CLAUDE must point to Claude Code")
    if not (base / "server").exists():
        shutil.copytree(first / "server", base / "server")

    def one(item):
        place, errors = item        # such as sonnet-with-1/systools
        folder, log = base / place, base / f"{place}.jsonl"
        for attempt in range(40):
            if cases.finished(log):
                break
            if folder.exists():
                shutil.rmtree(folder, onexc=lambda f, p, e: (os.chmod(p, 0o700), f(p)))
            shutil.copytree(first / place, folder)
            with (folder / "TASK.md").open("a", encoding="utf-8") as task:
                task.write(SECOND.format(errors="\n".join(errors)))
            cases.start(claude, base, folder.parent.name.split("-")[0], folder.parent.name.split("-")[1],
                        folder, log, args.minutes)
            if not cases.finished(log):
                time.sleep(600)
        print(f"{place}: done", flush=True)

    with ThreadPoolExecutor(args.jobs) as pool:
        list(pool.map(one, json.loads(args.errors.read_text("utf-8")).items()))


def baseline(args):
    """Grade the untouched starting points, so that every score has something to be compared with."""
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        def one(task):
            folder = Path(temp).resolve() / task.name
            prepare(task, folder, args)
            return {"task": task.name, "group": task.group, "arm": "untouched", "round": 0,
                    "checks": task.grade(folder)}
        with ThreadPoolExecutor(8) as pool:
            rows = list(pool.map(one, TASKS))
    show(rows)
    save(args.json, rows)


def runs(base):
    for log in sorted(base.glob("*-*-*/*.jsonl")):
        if log.stem in BY_NAME and cases.finished(log):
            model, arm, number = log.parent.name.split("-")
            yield BY_NAME[log.stem], model, arm, int(number), log.with_suffix(""), log


def off(task, folder):
    texts = {f: f.read_text("latin-1") for f in task.code(folder).rglob("*")
             if f.suffix.lower() in (".pas", ".inc")}
    legacy = {f.name for f in without_unicode(texts)}
    return sorted(legacy)


def grade_all(args):
    def one(item):
        task, model, arm, number, folder, log = item
        states = task.grade(folder)
        result, calls = cases.read_log(log)
        result = result or {}
        names = [c["name"] for c in calls]
        prefix = f"mcp__{cases.SERVER}__"
        server = [n.removeprefix(prefix) for n in names if n.startswith(prefix)]
        given = [json.dumps(c["input"]) for c in calls]
        first = subprocess.run(["git", "rev-list", "--max-parents=0", "HEAD"], cwd=folder,
                               capture_output=True, text=True).stdout.split()[0]
        changed = subprocess.run(["git", "diff", "--name-only", first, "--", "*.pas", "*.inc"],
                                 cwd=folder, capture_output=True, text=True).stdout.split()
        return {"task": task.name, "group": task.group, "model": model, "arm": arm, "round": number,
                "checks": states, "unicode_off": off(task, folder), "files_changed": len(changed),
                "minutes": round(result.get("duration_ms", 0) / 60000, 1),
                "usd": round(result.get("total_cost_usd", 0), 3), "turns": result.get("num_turns"),
                "output_tokens": result.get("usage", {}).get("output_tokens"),
                "server_calls": {n: server.count(n) for n in sorted(set(server))},
                "refused": len(result.get("permission_denials", [])),
                "timeout": log.with_suffix(".timeout").exists(),
                "looked_outside": [g[:200] for g in given if REPO.name in g or "turbopack" in g.lower()
                                   or re.search(r"\bcurl\b|\bwget\b|git clone", g)]}
    with ThreadPoolExecutor(6) as pool:
        rows = list(pool.map(one, runs(args.dir.resolve())))
    show(rows)
    save(args.json, rows)


def score(states):
    values = [s for target in states.values() for s in target.values()]
    return sum(s == "pass" for s in values), len(values)


def show(rows):
    for r in rows:
        good, total = score(r["checks"])
        print(f"{r['task']:18}{r['arm']:8} round {r['round']}: {good}/{total}"
              + (f", {r['minutes']} min, ${r['usd']}, server {r['server_calls']}" if "usd" in r else "")
              + (f", UNICODE OFF {r['unicode_off']}" if r.get("unicode_off") else "")
              + (f", LOOKED OUTSIDE {r['looked_outside']}" if r.get("looked_outside") else ""))
        for target, states in r["checks"].items():
            for name, state in states.items():
                if state != "pass":
                    print(f"     {target} {name}: {ascii(state)[:220]}")


def save(file, rows):
    if file:
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(json.dumps({"runs": rows}, indent=1, ensure_ascii=False) + "\n",
                        encoding="utf-8", newline="\n")


LETTERS = {"with": "S", "build": "B", "without": "A"}     # server, server with Delphi, alone


def project_name(task, arm, number):
    return f"{task.key}{LETTERS[arm]}{number}"


def make_projects(args):
    """All projects but the screens go in one group. The screens have their own."""
    target, names, copies, systems = args.projects.resolve(), [], [], []
    for task, _, arm, number, folder, _ in runs(args.dir.resolve()):
        name = project_name(task, arm, number)
        if task.group == "screens":
            copies.append(f"{name}={folder / 'src'}")
            continue
        if task.group == "registration":
            systems.append(f"{name}={folder / 'system'}")
            continue
        paths = ";".join(str(p) for p in task.paths(folder))
        made = quiet(delphi.create, target / "code", [f"{name}={paths}"], task.tool())
        for project in made:
            file = target / "code" / f"{project}.dproj"
            file.write_text(file.read_text("utf-8").replace(
                "<DCC_Namespace>System;", "<DCC_Namespace>System;Vcl;"), "utf-8")
        names += made
    if names:
        delphi.write_group(target / "code", names)
    if systems:
        people.create(Registration.sources, target / "registration", systems)
    if copies:
        shop.create(target / "screens", copies)


def judge_all(args):
    target, rows = args.projects.resolve(), []
    screens = {}
    if (target / "screens/sources.json").exists():
        screens = quiet(shop.check, target / "screens")
    def one(item):
        task, model, arm, number, folder, _ = item
        name, states = project_name(task, arm, number), {}
        if task.group == "registration":
            exe = next(iter((target / "registration").glob(f"out/{name}32/Win32/{name}32.exe")), None)
            with LOCK:      # it opens four windows by itself
                states["win32"] = people_judge.judge(exe, folder / "system", task.sources / "system")
        for bits in ("32", "64") if not states else ():
            if task.group == "screens":
                found = screens.get(name + bits, "not built")
            else:
                exe = next(iter((target / "code").glob(f"out/{name}{bits}/*/{name}{bits}.exe")), None)
                if exe is None:
                    found = "not built"
                else:
                    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
                        found = task.judge(exe.resolve(), Path(temp).resolve())
            states[f"win{bits}"] = found if isinstance(found, dict) else {"build": found}
        return {"task": task.name, "group": task.group, "model": model, "arm": arm, "round": number,
                "checks": states, "unicode_off": off(task, folder)}
    with ThreadPoolExecutor(6) as pool:
        rows = list(pool.map(one, runs(args.dir.resolve())))
    show(rows)
    save(args.json, rows)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    commands = parser.add_subparsers(dest="action", required=True)
    one = commands.add_parser("run")
    one.add_argument("dir", type=Path)
    one.add_argument("--model", choices=cases.MODELS, default="sonnet")
    one.add_argument("--arms", nargs="+", choices=[*cases.ARMS, "build"], default=["with", "without"])
    one.add_argument("--rounds", nargs="+", type=int, default=[1])
    one.add_argument("--tasks", nargs="+", choices=BY_NAME)
    one.add_argument("--abbrevia", type=Path, default=REPO.parent / "abbrevia-piloto/without-1")
    one.add_argument("--jobs", type=int, default=8)
    one.add_argument("--minutes", type=int, default=90)
    again = commands.add_parser("fix")
    again.add_argument("first", type=Path)
    again.add_argument("dir", type=Path)
    again.add_argument("errors", type=Path)
    again.add_argument("--jobs", type=int, default=8)
    again.add_argument("--minutes", type=int, default=90)
    zero = commands.add_parser("baseline")
    zero.add_argument("--abbrevia", type=Path, default=REPO.parent / "abbrevia-piloto/without-1")
    zero.add_argument("--json", type=Path)
    for name in ("grade", "delphi", "judge"):
        two = commands.add_parser(name)
        two.add_argument("dir", type=Path)
        if name != "grade":
            two.add_argument("projects", type=Path)
        two.add_argument("--json", type=Path)
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    {"run": run_all, "fix": second_chance, "baseline": baseline, "grade": grade_all, "delphi": make_projects, "judge": judge_all}[args.action](args)
