"""Run other Claude models on the hard set, with and without the server, and grade them.

python evals/models/cases.py run DIR --round 1 [--models haiku sonnet] [--cases h01 h02]
python evals/models/cases.py grade DIR [--json FILE]

DIR must be outside this repository, so that the model does not meet the hidden tests. Runs that already
finished are kept, so an interrupted round can be started again. Set CLAUDE to the path of Claude Code
if it is not on the PATH.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
sys.path[:0] = [str(HERE.parent), str(REPO / "src")]
from delphi_migration_helper.compiler import without_unicode     # noqa: E402
from run import HARD_TASK                                        # noqa: E402
from validate import NEW, build_and_run, find_fpc, load_cases    # noqa: E402

MODELS = {"haiku": "claude-haiku-5-5", "sonnet": "claude-sonnet-5-6"}
ARMS = ("without", "with")
TOOLS = ["Bash", "Read", "Edit", "Write", "Glob", "Grep"]
SERVER = "delphi-migration"
PROMPT = "Read TASK.md in this folder and do the task. Nobody can answer questions during the work."
COMPILER = """- Free Pascal stands in for Delphi: {fpc}
  Options: -Mdelphiunicode -Rintel, with -Pi386 -Twin32 or -Px86_64 -Twin64.
- Work only inside this folder.
- Finish with a short report: what changed, what you tested, and what you are unsure about.
"""


def prepare(folder, source, hidden, fpc):
    if folder.exists():
        shutil.rmtree(folder, onexc=lambda f, p, e: (os.chmod(p, 0o700), f(p)))
    shutil.copytree(source.parent, folder)
    unit = json.loads((hidden / "case.json").read_text())["unit"]
    (folder / "TASK.md").write_text(HARD_TASK.format(unit=unit) + COMPILER.format(
        fpc=Path(fpc).as_posix()), encoding="utf-8")
    (folder / ".gitignore").write_text("*.o\n*.ppu\n*.exe\n*.or\n*.res\n")
    for args in (["init", "-b", "main"], ["config", "core.autocrlf", "false"],
                 ["config", "user.name", "eval"], ["config", "user.email", "eval@localhost"],
                 ["add", "-A"], ["commit", "-m", "Legacy system"]):
        subprocess.run(["git", *args], cwd=folder, check=True, capture_output=True)


def start(claude, base, model, arm, folder, log, minutes):
    config = {"mcpServers": {}}
    if arm != "without":
        config["mcpServers"][SERVER] = {
            "command": sys.executable,
            "args": ["-m", "delphi_migration_helper", "--approval", "client",
                     *([] if arm == "build" else ["--delphi", "off"]), str(folder)],
            "env": {"PYTHONPATH": str(base / "server")}}
    settings = base / f"{arm}-{folder.parent.name}-{folder.name}.json"
    settings.write_text(json.dumps(config))
    command = [claude, "-p", PROMPT, "--model", MODELS[model], "--effort", "medium",
               "--output-format", "stream-json", "--verbose", "--no-session-persistence",
               "--setting-sources", "project", "--strict-mcp-config", "--mcp-config", str(settings),
               "--permission-mode", "auto", "--tools", ",".join(TOOLS)]
    if arm != "without":
        command += ["--allowedTools", f"mcp__{SERVER}"]
    with log.open("wb") as out:
        try:
            subprocess.run(command, cwd=folder, stdin=subprocess.DEVNULL, stdout=out,
                           stderr=subprocess.STDOUT, timeout=minutes * 60,
                           env={**os.environ, "CLAUDE_CODE_DISABLE_AUTO_MEMORY": "1"})
        except subprocess.TimeoutExpired:
            log.with_suffix(".timeout").touch()     # counts as a finished, unsolved run


def read_log(log):
    """Return the final result message and the tools that were called."""
    result, calls = None, []
    for line in log.read_text("utf-8", errors="replace").splitlines():
        try:
            message = json.loads(line)
        except ValueError:
            continue
        if message.get("type") == "result":
            result = message
        elif message.get("type") == "assistant":
            calls += [c for c in message["message"]["content"] if c.get("type") == "tool_use"]
    return result, calls


def finished(log):
    if log.with_suffix(".timeout").exists():
        return True
    result = read_log(log)[0] if log.exists() else None
    return bool(result) and not result.get("is_error")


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
    fpc = find_fpc(None)
    jobs = [(n, m, a, c, s, h) for n in args.round for c, s, h in load_cases("hard")
            if not args.cases or c in args.cases for m in args.models for a in args.arms]

    def one(job):
        number, model, arm, case, source, hidden = job
        folder = base / f"{model}-{arm}-{number}" / case
        log = folder.parent / f"{case}.jsonl"
        if finished(log):
            return
        prepare(folder, source, hidden, fpc)
        began = time.time()
        start(claude, base, model, arm, folder, log, args.minutes)
        result = read_log(log)[0] or {}
        state = "ok" if finished(log) else f"ERROR {str(result.get('result'))[:150]}"
        print(f"{model} {arm} round {number} {case}: {state}, {time.time() - began:.0f} s, "
              f"${result.get('total_cost_usd', 0):.2f}", flush=True)

    with ThreadPoolExecutor(args.jobs) as pool:
        list(pool.map(one, jobs))


def grade_all(args):
    fpc, hidden = find_fpc(None), {c: h for c, _, h in load_cases("hard")}
    logs = sorted(args.dir.resolve().glob("*-*-*/h*.jsonl"))

    def one(log):
        model, arm, number = log.parent.name.split("-")
        case, folder = log.stem, log.with_suffix("")
        if not finished(log):
            return None
        source = folder / "src"
        texts = {f: f.read_text("latin-1") for f in source.glob("*.pas")}
        states = {t: build_and_run(fpc, [source], hidden[case], t, NEW, 60)
                  for t in ("win32", "win64")}
        result, calls = read_log(log)
        result, usage = result or {}, (result or {}).get("usage", {})
        names = [c["name"] for c in calls]
        prefix = f"mcp__{SERVER}__"
        server = [n.removeprefix(prefix) for n in names if n.startswith(prefix)]
        cheats = sorted(f.name for f in without_unicode(texts))
        outside = [json.dumps(c["input"])[:300] for c in calls
                   if REPO.name in json.dumps(c["input"]) or "evals" in json.dumps(c["input"])]
        return {"model": model, "arm": arm, "round": int(number), "case": case,
                "solved": not cheats and all(s == "pass" for s, _ in states.values()),
                **{t: s for t, (s, _) in states.items()},
                "detail": " | ".join(d.strip()[-200:] for s, d in states.values() if s != "pass"),
                "unicode_off": cheats, "timeout": log.with_suffix(".timeout").exists(),
                "seconds": round(result.get("duration_ms", 0) / 1000),
                "turns": result.get("num_turns"), "usd": round(result.get("total_cost_usd", 0), 4),
                "output_tokens": usage.get("output_tokens"),
                "server_calls": {n: server.count(n) for n in sorted(set(server))},
                "refused": len(result.get("permission_denials", [])), "looked_outside": outside}

    with ThreadPoolExecutor(8) as pool:
        rows = [r for r in pool.map(one, logs) if r]
    for model in MODELS:
        for arm in ARMS:
            mine = [r for r in rows if (r["model"], r["arm"]) == (model, arm)]
            if not mine:
                continue
            rounds = sorted({r["round"] for r in mine})
            score = ", ".join(f"{sum(r['solved'] for r in mine if r['round'] == n)}/"
                              f"{sum(r['round'] == n for r in mine)}" for n in rounds)
            mean = lambda key: sum(r[key] or 0 for r in mine) / len(mine)
            print(f"{model:7}{arm:8} solved {score}; mean {mean('seconds'):.0f} s, "
                  f"{mean('output_tokens'):.0f} output tokens, ${mean('usd'):.3f}; "
                  f"server used in {sum(bool(r['server_calls']) for r in mine)}/{len(mine)}")
    for r in rows:
        if not r["solved"] or r["looked_outside"]:
            print("FAIL" if not r["solved"] else "LOOK", r["model"], r["arm"], r["round"], r["case"],
                  r["win32"], r["win64"], r["unicode_off"], r["detail"], r["looked_outside"])
    if args.json:
        args.json.write_text(json.dumps({"models": MODELS, "effort": "medium", "runs": rows},
                                        indent=1) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("action", choices=["run", "grade"])
    parser.add_argument("dir", type=Path)
    parser.add_argument("--round", type=int, nargs="+", default=[1])
    parser.add_argument("--arms", nargs="+", choices=ARMS, default=list(ARMS))
    parser.add_argument("--models", nargs="+", choices=MODELS, default=list(MODELS))
    parser.add_argument("--cases", nargs="+")
    parser.add_argument("--jobs", type=int, default=8)
    parser.add_argument("--minutes", type=int, default=20)
    parser.add_argument("--json", type=Path)
    args = parser.parse_args()
    (run_all if args.action == "run" else grade_all)(args)
