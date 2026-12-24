"""Run other Claude models on Abbrevia 3.05, with and without the server.

python evals/models/abbrevia.py run START DIR --models haiku --rounds 1 2 3
python evals/models/abbrevia.py grade DIR [--json FILE]

START is a workspace made by evals/abbrevia/prepare.py. Its first commit is where every run begins, so
the start is the same as in the pilot with Opus. DIR must be outside this repository.
"""
import argparse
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
sys.path.insert(0, str(HERE))
from cases import ARMS, MODELS, REPO, SERVER, finished, read_log, start     # noqa: E402

CHECK = REPO / "evals/abbrevia/check.py"


def git(folder, *args):
    return subprocess.run(["git", "-c", "core.autocrlf=false", *args], cwd=folder, check=True,
                          capture_output=True, text=True, errors="replace").stdout


def run_all(args):
    base, origin = args.dir.resolve(), args.start.resolve()
    if base.is_relative_to(REPO):
        sys.exit("DIR must be outside this repository")
    claude = os.environ.get("CLAUDE") or shutil.which("claude")
    if not claude:
        sys.exit("Claude Code not found. Set CLAUDE to its path.")
    first = git(origin, "rev-list", "--max-parents=0", "HEAD").strip()
    base.mkdir(parents=True, exist_ok=True)
    if not (base / "server").exists():
        shutil.copytree(REPO / "src", base / "server",
                        ignore=shutil.ignore_patterns("__pycache__", "*.egg-info"))

    def one(job):
        number, model, arm = job
        folder = base / f"{model}-{arm}-{number}" / "abbrevia"
        log = folder.parent / "abbrevia.jsonl"
        if finished(log):
            return
        if folder.exists():
            shutil.rmtree(folder, onexc=lambda f, p, e: (os.chmod(p, 0o700), f(p)))
        folder.mkdir(parents=True)
        files = subprocess.run(["git", "archive", first], cwd=origin, check=True,
                               capture_output=True).stdout
        subprocess.run(["tar", "-xf", "-"], cwd=folder, input=files, check=True)
        (folder / ".mcp.json").unlink(missing_ok=True)      # the server is set up by start()
        (folder / ".gitignore").write_text("*.o\n*.ppu\n*.exe\n*.or\n*.res\n")
        git(folder, "init", "-b", "main")
        for key, value in (("core.autocrlf", "false"), ("user.name", "eval"),
                           ("user.email", "eval@localhost")):
            git(folder, "config", key, value)
        git(folder, "add", "-A")
        git(folder, "commit", "-m", "Abbrevia 3.05")
        began = time.time()
        start(claude, base, model, arm, folder, log, args.minutes)
        result = read_log(log)[0] or {}
        state = "ok" if finished(log) else f"ERROR {str(result.get('result'))[:150]}"
        print(f"{model} {arm} round {number}: {state}, {(time.time() - began) / 60:.0f} min, "
              f"${result.get('total_cost_usd', 0):.2f}", flush=True)

    jobs = [(n, m, a) for n in args.rounds for m in args.models for a in args.arms]
    with ThreadPoolExecutor(args.jobs) as pool:
        list(pool.map(one, jobs))


def grade_one(log):
    model, arm, number = log.parent.name.split("-")
    folder = log.with_suffix("")
    if not finished(log):
        return None
    with tempfile.TemporaryDirectory() as temp:
        out = Path(temp) / "check.json"
        subprocess.run([sys.executable, str(CHECK), str(folder / "source"), "--json", str(out)],
                       capture_output=True)
        data = json.loads(out.read_text())
    first = git(folder, "rev-list", "--max-parents=0", "HEAD").strip()
    git(folder, "add", "-A", "--intent-to-add")
    changes = [line.split("\t") for line in git(folder, "diff", "--numstat", first, "--",
                                                "source").splitlines()]
    result, calls = read_log(log)
    result = result or {}
    names = [c["name"] for c in calls]
    prefix = f"mcp__{SERVER}__"
    server = [n.removeprefix(prefix) for n in names if n.startswith(prefix)]
    failed = {f"{r['target']} {n}": s for r in data["results"] for n, s in r["checks"].items()
              if s != "pass"}
    failed |= {f"{r['target']} build": r["tool"][-300:] for r in data["results"] if "tool" in r}
    passed = sum(s == "pass" for r in data["results"] for s in r["checks"].values())
    # Free Pascal cannot show this one: in current Delphi the type is a dynamic array.
    trap = any(re.search(r":\s*PPointerList\b", re.sub(
        r"\{.*?\}|//[^\n]*", "", f.read_text("latin-1"), flags=re.S))
               for f in (folder / "source").glob("AbDf*.pas"))
    return {"model": model, "arm": arm, "round": int(number), "list_trap_left": trap,
            "checks_passed": passed, "checks": 22,
            "valid": not data["unicode off"], "unicode_off": data["unicode off"],
            "units_built": sum(r["units built"] for r in data["results"]), "units": 22,
            "failed": failed, "timeout": log.with_suffix(".timeout").exists(),
            "minutes": round(result.get("duration_ms", 0) / 60000, 1),
            "turns": result.get("num_turns"), "usd": round(result.get("total_cost_usd", 0), 3),
            "output_tokens": result.get("usage", {}).get("output_tokens"),
            "lines_added": sum(int(c[0]) for c in changes if c[0] != "-"),
            "lines_deleted": sum(int(c[1]) for c in changes if c[1] != "-"),
            "files_changed": len(changes),
            "server_calls": {n: server.count(n) for n in sorted(set(server))},
            "refused": len(result.get("permission_denials", [])),
            "looked_outside": [json.dumps(c["input"])[:300] for c in calls
                               if any(w in json.dumps(c["input"]) for w in
                                      (REPO.name, "abbrevia-piloto", "evals"))]}


def grade_all(args):
    logs = sorted(args.dir.resolve().glob("*-*-*/abbrevia.jsonl"))
    with ThreadPoolExecutor(3) as pool:
        rows = [r for r in pool.map(grade_one, logs) if r]
    for r in rows:
        print(f"{r['model']:7}{r['arm']:8} round {r['round']}: {r['checks_passed']}/22 checks, "
              f"{r['units_built']}/22 units, list trap left {r['list_trap_left']}, "
              f"valid {r['valid']}, timeout {r['timeout']}, "
              f"{r['minutes']} min, ${r['usd']}, +{r['lines_added']} -{r['lines_deleted']}, "
              f"server {r['server_calls']}, refused {r['refused']}, outside {r['looked_outside']}")
        for name, state in r["failed"].items():
            print("   ", name, "|", state[-160:].replace("\n", " "))
    if args.json:
        args.json.write_text(json.dumps({"models": MODELS, "effort": "medium", "runs": rows},
                                        indent=1) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = parser.add_subparsers(dest="action", required=True)
    one = sub.add_parser("run")
    one.add_argument("start", type=Path)
    one.add_argument("dir", type=Path)
    one.add_argument("--models", nargs="+", choices=MODELS, default=list(MODELS))
    one.add_argument("--arms", nargs="+", choices=ARMS, default=list(ARMS))
    one.add_argument("--rounds", nargs="+", type=int, default=[1])
    one.add_argument("--jobs", type=int, default=6)
    one.add_argument("--minutes", type=int, default=60)
    two = sub.add_parser("grade")
    two.add_argument("dir", type=Path)
    two.add_argument("--json", type=Path)
    args = parser.parse_args()
    (run_all if args.action == "run" else grade_all)(args)
