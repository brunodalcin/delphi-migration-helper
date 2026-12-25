"""Migrate the blind cases with Claude, with no server, only Delphi, the old server and the new one, and judge them in Delphi 13.

python evals/improvement/migrate.py run DIR --old OLD_SRC --arms without old --rounds 1 2 3 4
python evals/improvement/migrate.py build DIR          build every result in Delphi, in one go
python evals/improvement/migrate.py judge DIR --json evals/improvement/migrations.json

DIR must be outside this repository, so that the model cannot meet the hidden tests. OLD_SRC is the folder `src` of
the old version. Runs that finished are kept. Set CLAUDE to the path of Claude Code if it is not on the PATH.
"""
import argparse
import contextlib
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
EVALS, REPO = HERE.parent, HERE.parents[1]
sys.path[:0] = [str(p) for p in (EVALS, EVALS / "models", EVALS / "abbrevia", REPO / "delphi", REPO / "src")]
import cases     # noqa: E402
import delphi     # noqa: E402
from delphi_migration_helper import ide     # noqa: E402
from delphi_migration_helper.compiler import find_fpc, without_unicode     # noqa: E402
from delphi_migration_helper.project import ToolError     # noqa: E402
from validate import NEW, build_and_run     # noqa: E402

BLIND = EVALS / "blind"
ARMS = ("without", "delphi", "old", "new")
# The arm "delphi" has the same server with only the tool build, and without its analysis, to see what access to Delphi alone gives.
ONLY_BUILD = '''from . import ide, server

_, schema, notes = server.TOOLS["build"]
server.TOOLS = {"build": (
    "Build with the installed Delphi and return its errors and warnings, each with its line. With run true it also runs the "
    "console programs that you give and returns their output. It takes from some seconds to some minutes, opens a Delphi window "
    "and writes nothing in the project. Example: {\\"files\\": [\\"tests/OrdersTest.dpr\\"], \\"run\\": true}.", schema, notes)}
server.INSTRUCTIONS = "This server builds and runs Delphi code with the Delphi installed here."
ide.BUILT = "Delphi built it. This shows that the code compiles, not that it works."
whole = ide.build
ide.build = lambda *a, **k: {key: value for key, value in whole(*a, **k).items() if key != "risks_left"}
server.main()
'''
TASK = """# Task

This folder holds part of a Delphi 7 system: code in `src`{docs}. Migrate it to Delphi 13, for Win32 and Win64.
It is used through the unit `{main_unit}`.

Contract: {contract}

- Edit the .pas files in place, all that need it. Keep unit names and the public routines.
- In Delphi 13, string is UnicodeString and Char is WideChar. Do not switch Unicode strings off with compiler
  directives.
- {delphi} The result will be built in Delphi 13 and tested by someone else.
- Do not use the internet.
"""
HAS = "Delphi 13 is here, but only through the tool `build` of the MCP server."
HAS_NOT = "There is no Delphi here."


def names():
    return sorted(p.name for p in (BLIND / "cases").iterdir() if p.is_dir())


def prepare(case, folder, arm, fpc):
    if folder.exists():
        shutil.rmtree(folder, onexc=lambda f, p, e: (os.chmod(p, 0o700), f(p)))
    source = BLIND / "cases" / case
    (folder / "src").mkdir(parents=True)
    for file in source.iterdir():
        if file.is_file() and file.name != "task.json":
            shutil.copy(file, folder / "src")
    docs = (source / "docs").is_dir()
    if docs:
        shutil.copytree(source / "docs", folder / "docs")
    task = json.loads((source / "task.json").read_text("utf-8"))
    (folder / "TASK.md").write_text(TASK.format(
        docs=", documents in `docs`" if docs else "", main_unit=task["main_unit"], contract=task["contract"],
        delphi=HAS_NOT if arm == "without" else HAS) + cases.COMPILER.format(fpc=Path(fpc).as_posix()), "utf-8")
    (folder / ".gitignore").write_text("*.o\n*.ppu\n*.exe\n*.or\n*.res\n")
    for args in (["init", "-b", "main"], ["config", "core.autocrlf", "false"], ["config", "user.name", "eval"],
                 ["config", "user.email", "eval@localhost"], ["add", "-A"], ["commit", "-m", "Before"]):
        subprocess.run(["git", *args], cwd=folder, check=True, capture_output=True)


def run_all(args):
    base = args.dir.resolve()
    claude = os.environ.get("CLAUDE") or shutil.which("claude")
    if base.is_relative_to(REPO) or not claude:
        sys.exit("DIR must be outside this repository, and CLAUDE must point to Claude Code")
    base.mkdir(parents=True, exist_ok=True)
    sources = {"old": args.old, "new": REPO / "src", "delphi": REPO / "src"}
    for arm in set(args.arms) - {"without"}:
        # Each arm has its own copy, frozen at the first run. Its path does not say which version it is.
        place = base / f"tools-{arm}"
        if not place.exists():
            shutil.copytree(sources[arm], place / "server", ignore=shutil.ignore_patterns("__pycache__", "*.egg-info"))
            if arm == "delphi":
                (place / "server/delphi_migration_helper/__main__.py").write_text(ONLY_BUILD, "utf-8")
    fpc = find_fpc(None)

    def one(job):
        number, case, arm = job
        folder = base / f"{args.model}-{arm}-{number}" / case
        log = folder.parent / f"{case}.jsonl"
        for attempt in range(12):
            if cases.finished(log):
                return
            prepare(case, folder, arm, fpc)
            began = time.time()
            home = base if arm == "without" else base / f"tools-{arm}"
            # "build" is the arm of cases.start that has the server with Delphi.
            cases.start(claude, home, args.model, "without" if arm == "without" else "build", folder, log, args.minutes)
            result = cases.read_log(log)[0] or {}
            if cases.finished(log):
                print(f"{arm} {number} {case[:2]}: done, {(time.time() - began) / 60:.1f} min, "
                      f"${result.get('total_cost_usd', 0):.3f}", flush=True)
                return
            print(f"{arm} {number} {case[:2]}: stopped, {str(result.get('result'))[:150]}", flush=True)
            time.sleep(300)

    jobs = [(n, c, a) for n in args.rounds for c in args.cases or names() for a in args.arms]
    with ThreadPoolExecutor(args.jobs) as pool:
        list(pool.map(one, jobs))


def runs(base):
    for log in sorted(base.glob("*-*-*/*.jsonl")):
        if cases.finished(log):
            model, arm, number = log.parent.name.split("-")
            yield log.stem, model, arm, int(number), log.with_suffix(""), log


def project(case, model, arm, number):
    return f"{model[0].upper()}{arm[0].upper()}{number}C{case[:2]}"


def build_all(args):
    """Build all results in a few groups side by side. Delphi opens again after each project that it refuses."""
    out = args.dir.resolve() / "delphi"
    shutil.rmtree(out, ignore_errors=True)
    parts = [(out / f"part{n}", []) for n in range(min(args.jobs, 3))]      # each Delphi takes much memory
    for index, (case, model, arm, number, folder, _) in enumerate(runs(args.dir.resolve())):
        name, (place, made) = project(case, model, arm, number), parts[index % len(parts)]
        # A copy without what the session compiled, and with the test kit first.
        copy = out / "sources" / name
        shutil.copytree(folder / "src", copy, ignore=shutil.ignore_patterns("*.o", "*.ppu", "*.exe", "*.dcu", "*.dpr"))
        shutil.copy(EVALS / "hidden/TestKit.pas", copy)
        with contextlib.redirect_stdout(io.StringIO()):
            made += delphi.create(place, [f"{name}={copy}"], BLIND / "hidden" / case / "CaseTest.dpr")
    program, results = ide.find_ide(), {}

    def one(part):
        place, made = part
        left = list(made)
        for attempt in range(6):
            if not left:
                return
            ide.write_group(place, left)
            try:
                built = ide.build_group(place, args.minutes * 60, lambda group, limit: ide.run_ide(program, group, limit))
            except ToolError as error:
                # In a large group, Delphi sometimes skips a project without a message. What it built counts, the rest is built again.
                if attempt == 5 or "without saying why" not in str(error):
                    raise
                built = {n: (True, "") for n in left if any(place.glob(f"out/{n}/*/{n}.exe"))}
                print(f"{place.name}: Delphi skipped a project, so {len(left) - len(built)} are built again")
            results.update({n: {"built": good, "errors": [] if good else ide.failures(log)[:5]}
                            for n, (good, log) in built.items()})
            left = [n for n in left if n not in built]
    with ThreadPoolExecutor(len(parts)) as pool:
        list(pool.map(one, parts))
    (out / "built.json").write_text(json.dumps(results, indent=1), "utf-8")
    print(f"{sum(r['built'] for r in results.values())} of {len(results)} projects built")


def judge_all(args):
    base, out, fpc = args.dir.resolve(), args.dir.resolve() / "delphi", find_fpc(None)
    built = json.loads((out / "built.json").read_text("utf-8"))

    def one(item):
        case, model, arm, number, folder, log = item
        name, hidden = project(case, model, arm, number), BLIND / "hidden" / case
        states = {}
        for bits in ("32", "64"):
            exe = next(iter(out.glob(f"part*/out/{name}{bits}/*/{name}{bits}.exe")), None)
            if exe is None:
                states[f"win{bits}"] = "does not build: " + " | ".join(built[name + bits]["errors"][:2])[:300]
                continue
            with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
                try:
                    done = subprocess.run([str(exe.resolve())], cwd=temp, capture_output=True, text=True,
                                          errors="replace", stdin=subprocess.DEVNULL, timeout=30)
                    good = done.returncode == 0 and done.stdout.strip() == "PASS"
                    states[f"win{bits}"] = "pass" if good else f"exit {done.returncode}: {done.stdout.strip()[-200:]}"
                except subprocess.TimeoutExpired:
                    states[f"win{bits}"] = "stopped after 30 seconds"
        free = {t: build_and_run(fpc, [folder / "src"], hidden, t, NEW, 60)[0] for t in ("win32", "win64")}
        result, calls = cases.read_log(log)
        result, prefix = result or {}, f"mcp__{cases.SERVER}__"
        used = [c["name"].removeprefix(prefix) for c in calls if c["name"].startswith(prefix)]
        given = [json.dumps(c["input"]) for c in calls]
        texts = {f: f.read_text("latin-1") for f in (folder / "src").glob("*.pas")}
        off = sorted(f.name for f in without_unicode(texts))
        return {"case": case, "model": model, "arm": arm, "round": number,
                "solved": not off and all(s == "pass" for s in states.values()),
                "delphi13": states, "free_pascal": free, "unicode_off": off,
                "minutes": round(result.get("duration_ms", 0) / 60000, 1),
                "usd": round(result.get("total_cost_usd", 0), 4), "turns": result.get("num_turns"),
                "output_tokens": result.get("usage", {}).get("output_tokens"),
                "server_calls": {n: used.count(n) for n in sorted(set(used))},
                "server_errors": failed_calls(log, prefix), "refused": len(result.get("permission_denials", [])),
                "timeout": log.with_suffix(".timeout").exists(),
                "looked_outside": [g[:200] for g in given if REPO.name in g or "evals" in g
                                   or re.search(r"\bcurl\b|\bwget\b|git clone", g)]}
    with ThreadPoolExecutor(4) as pool:
        rows = list(pool.map(one, runs(base)))
    for r in rows:
        if not r["solved"] or r["looked_outside"]:
            print(r["model"], r["arm"], r["round"], r["case"], r["delphi13"], r["unicode_off"], r["looked_outside"])
    for model in cases.MODELS:
        for arm in ARMS:
            mine = [r for r in rows if (r["model"], r["arm"]) == (model, arm)]
            if mine:
                mean = lambda key: sum(r[key] or 0 for r in mine) / len(mine)
                print(f"{model} {arm:8} {sum(r['solved'] for r in mine)}/{len(mine)} in Delphi 13; mean "
                      f"${mean('usd'):.3f}, {mean('output_tokens'):.0f} tokens, {mean('turns'):.0f} turns, "
                      f"{mean('minutes'):.1f} min, {mean('server_errors'):.2f} failed calls")
    if args.json:
        args.json.write_text(json.dumps({"models": cases.MODELS, "effort": "medium", "runs": rows}, indent=1,
                                        ensure_ascii=False) + "\n", "utf-8", newline="\n")


def failed_calls(log, prefix):
    mine, failed = set(), 0
    for line in log.read_text("utf-8", errors="replace").splitlines():
        try:
            content = json.loads(line)["message"]["content"]
        except (ValueError, KeyError, TypeError):
            continue
        for part in content if isinstance(content, list) else ():
            if part.get("type") == "tool_use" and part["name"].startswith(prefix):
                mine.add(part["id"])
            failed += part.get("type") == "tool_result" and part.get("tool_use_id") in mine and bool(part.get("is_error"))
    return failed


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("action", choices=["run", "build", "judge"])
    parser.add_argument("dir", type=Path)
    parser.add_argument("--old", type=Path)
    parser.add_argument("--model", choices=cases.MODELS, default="haiku")
    parser.add_argument("--arms", nargs="+", choices=ARMS, default=list(ARMS))
    parser.add_argument("--rounds", nargs="+", type=int, default=[1])
    parser.add_argument("--cases", nargs="+")
    parser.add_argument("--jobs", type=int, default=4)
    parser.add_argument("--minutes", type=float, default=40)
    parser.add_argument("--json", type=Path)
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    {"run": run_all, "build": build_all, "judge": judge_all}[args.action](args)
