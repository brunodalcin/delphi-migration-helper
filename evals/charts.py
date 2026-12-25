"""Draw the README charts from the result files, so that they cannot disagree with the data.

python evals/charts.py            write docs/charts/*.svg
python evals/charts.py --check    fail when a chart is out of date
"""
import json
import sys
from html import escape
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/charts"
WIDTH, LEFT, RIGHT = 860, 230, 60
INK, SOFT, TRACK, BLUE, GRAY = "#1f1f1e", "#5b5a57", "#eeedea", "#2a78d6", "#8a8984"


def text(x, y, value, size=15, color=INK, weight=400, anchor="start"):
    return (f'<text x="{x:g}" y="{y:g}" font-size="{size}" fill="{color}" font-weight="{weight}" '
            f'text-anchor="{anchor}">{escape(str(value))}</text>')


def page(title, subtitle, body, height, note=""):
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {WIDTH} {height}" '
             f'width="{WIDTH}" height="{height}" role="img" aria-label="{escape(title)}" '
             'font-family="Segoe UI, Helvetica, Arial, sans-serif">',
             f'<rect width="{WIDTH}" height="{height}" rx="10" fill="#ffffff"/>',
             text(28, 40, title, 20, weight=600), text(28, 64, subtitle, 14, SOFT), *body]
    if note:
        parts.append(text(28, height - 20, note, 13, SOFT))
    return "\n".join(parts + ["</svg>", ""])


def bars(title, subtitle, groups, total=None, note=""):
    """groups: [(heading, [(label, value, highlighted)])], with a total for each group when they differ."""
    body, y = [], 100
    for heading, rows, *own in groups:
        scale, total = (WIDTH - LEFT - RIGHT) / (own[0] if own else total), own[0] if own else total
        body.append(text(28, y, heading, 14, weight=600))
        y += 14
        for label, value, strong in rows:
            body += [text(28, y + 15, label),
                     f'<rect x="{LEFT}" y="{y}" width="{total * scale:g}" height="20" rx="4" '
                     f'fill="{TRACK}"/>',
                     f'<rect x="{LEFT}" y="{y}" width="{value * scale:g}" height="20" rx="4" '
                     f'fill="{BLUE if strong else GRAY}"/>',
                     text(WIDTH - RIGHT + 12, y + 15, value, weight=600)]
            y += 32
        y += 22
    return page(title, subtitle, body, y + (24 if note else 0), note)


def retrieval():
    data = json.loads((ROOT / "evals/retrieval/results.json").read_text("utf-8"))
    names = (("Keywords + synonyms", "bm25+syn", True), ("Keywords", "bm25", False),
             ("Hybrid", "hybrid", False), ("Semantic", "semantic", False))
    groups = [(heading, [(label, sum(r <= 10 for r in data[f"{key}/{kind}"].values()), strong)
                         for label, kind, strong in names])
              for heading, key in (("Document uses the words in the code", "same"),
                                   ("Document uses other words", "different"))]
    return bars("Keywords chosen by Claude beat semantic search", "Searches that put the right "
                "document in the top 10 of about 3,000, out of 20", groups, 20,
                "One small, untuned embedding model on synthetic documents. A larger one may do "
                "better.")


def stress():
    get = lambda name: json.loads((ROOT / f"evals/stress/{name}.json").read_text("utf-8"))
    groups = []
    for heading, old, new in (("Set used to improve the rules", "first", "second"),
                              ("Held-out set, measured once", "holdout-first", "holdout")):
        old, new = get(old), get(new)
        groups.append((f"{heading}: {new['traps']} traps", [
            ("Rules before", round(100 * old["found"] / old["traps"]), False),
            ("Rules after", round(100 * new["found"] / new["traps"]), True)]))
    after = get("holdout")
    return bars("On unseen traps, the analyzer still misses some", "Traps found, in percent. "
                "Snippets proven with Free Pascal", groups, 100,
                f"Held-out set: {after['traps'] - after['found']} of {after['traps']} traps missed, "
                f"{after['false_alarms']} false alarms on {after['safe']} safe snippets.")


WORDS = {
    "en": {"title": "Average time of each migration, with and without the server",
           "sub": "Claude Sonnet 5.6. Mean minutes per run, before the first Delphi build",
           "cols": ("Average time", "Runs", "Each run, min", "Passed*"), "with": "With server", "without": "Without",
           "range": "{} to {}", "pair": "{} and {}", "of": "{} of {}",
           "total": "All 50 runs added: {} min with the server, {} without. Chance can explain it (p = 0.32).",
           "note": "* Passed every check in Delphi 13 at the first build. Several runs shared the machine."},
    "pt": {"title": "Tempo médio de cada migração, com e sem o MCP",
           "sub": "Claude Sonnet 5.6. Média de minutos por execução, antes da primeira compilação no Delphi",
           "cols": ("Tempo médio", "Execuções", "Cada uma, min", "Passaram*"), "with": "Com MCP", "without": "Sem MCP",
           "cases": "20 casos pequenos", "lockbox3": "LockBox3 (já funcionava)", "mercadinho": "Mercadinho (telas)",
           "range": "{} a {}", "pair": "{} e {}", "of": "{} de {}",
           "total": "Soma das 50 execuções: {} min com o MCP, {} sem. O acaso pode explicar (p = 0,32).",
           "note": "* Passaram em tudo no Delphi 13 na primeira compilação. Várias rodaram ao mesmo tempo na mesma máquina."}}


def time(lang="en"):
    """Mean minutes of Sonnet for each project, with the number of runs, each run and how many passed."""
    word = WORDS[lang]
    rows = lambda name: json.loads((ROOT / f"evals/results/{name}.json").read_text("utf-8"))["runs"]
    group = lambda row: "cases" if row["group"] in ("pilot", "hard") else row["task"]
    minutes, passed = {}, {}
    for row in rows("freepascal"):
        minutes.setdefault((group(row), row["arm"]), []).append(row["minutes"])
    for row in rows("delphi13"):
        good = all(isinstance(c, dict) and all(s == "pass" for s in c.values()) for c in row["checks"].values())
        passed[group(row), row["arm"]] = passed.get((group(row), row["arm"]), 0) + good
    exact = lambda m: f"{m:.1f}".replace(".", "," if lang == "pt" else ".")
    mean = lambda runs: int(sum(runs) / len(runs) * 10 + 0.5 + 1e-9) / 10
    x0, long, cols = 290, 190, (290, 620, 735, 832)
    longest = max(mean(runs) for runs in minutes.values())
    body, y = [], 128
    for x, name, anchor in zip(cols, word["cols"], ("start", "end", "end", "end")):
        body.append(text(x, y - 22, name, 13, SOFT, anchor=anchor))
    for label, key in PROJECTS:
        body += [f'<line x1="28" y1="{y - 10}" x2="{WIDTH - 28}" y2="{y - 10}" stroke="{TRACK}"/>',
                 text(28, y + 28, word.get(key, label), 15, weight=600)]
        for arm, color, top in (("with", BLUE, y), ("without", GRAY, y + 26)):
            runs = minutes[key, arm]
            wide, line, good = mean(runs) / longest * long, top + 15, passed[key, arm]
            each = (word["range"].format(exact(min(runs)), exact(max(runs))) if len(runs) > 2
                    else word["pair"].format(*map(exact, runs)))
            body += [text(x0 - 10, line, word[arm], 12, SOFT, anchor="end"),
                     f'<rect x="{x0}" y="{top}" width="{wide:g}" height="20" rx="3" fill="{color}"/>',
                     text(x0 + wide + 8, line, f"{exact(mean(runs))} min", 14, weight=600),
                     text(cols[1], line, len(runs), 14, anchor="end"), text(cols[2], line, each, 14, anchor="end"),
                     text(cols[3], line, word["of"].format(good, len(runs)), 14,
                          INK if good == len(runs) else "#b3261e", 400 if good == len(runs) else 600, "end")]
        y += 66
    total = [f"{sum(sum(v) for (_, a), v in minutes.items() if a == arm):.0f}" for arm in ("with", "without")]
    body.append(text(28, y + 14, word["total"].format(*total), 14, weight=600))
    return page(word["title"], word["sub"], body, y + 58, word["note"])


PROJECTS = (("20 small cases", "cases"), ("Abbrevia 3.05", "abbrevia"), ("PowerPDF", "powerpdf"),
            ("SysTools", "systools"), ("LockBox3 (healthy)", "lockbox3"),
            ("Mercadinho (screens)", "mercadinho"))


def tally(rows):
    """Checks passed and in total for each project and run. The 20 small cases count as one project."""
    found = {}
    for row in rows:
        name = "cases" if row["group"] in ("pilot", "hard") else row["task"]
        cell = found.setdefault(name, {}).setdefault((row["arm"], row["round"]), [0, 0])
        for states in row["checks"].values():
            cell[0] += sum(s == "pass" for s in states.values())
            cell[1] += len(states)
    return found


def delphi_start():
    """What the untouched code did in Delphi 13, from the results that are already published."""
    read = lambda file: json.loads((ROOT / file).read_text("utf-8"))
    good = lambda states: sum(s == "pass" for s in states.values()) if isinstance(states, dict) else 0
    old = read("evals/abbrevia/results/delphi13.json")["copies"]["original"]
    turbo = read("evals/turbopack/results/delphi13.json")
    demo = read("demo/results/baseline.json")
    lines = [(ROOT / f"delphi/results/Legacy-{t}.txt").read_text() for t in ("Win32", "Win64")]
    both = lambda key: sum(good(turbo[key + bits]["checks"]) for bits in ("32", "64"))
    return {"cases": sum(t.count("PASS ") for t in lines),
            "abbrevia": sum(good(old[t].get("checks", {})) for t in ("Win32", "Win64")),
            "powerpdf": both("PdfNow"), "systools": both("StNow"), "lockbox3": both("LockNow"),
            "mercadinho": sum(good(v) for k, v in demo.items() if k.startswith("Original"))}


def sonnet():
    """Every run of Sonnet in Delphi 13: at the first build, and after it read the errors of Delphi."""
    rows = lambda name: json.loads((ROOT / f"evals/results/{name}.json").read_text("utf-8"))["runs"]
    first, before = rows("delphi13"), delphi_start()
    fixed = {(r["task"], r["arm"], r["round"]): r for r in rows("delphi13-second-chance")}
    final = [fixed.get((r["task"], r["arm"], r["round"]), r) for r in first]
    start, end = tally(first), tally(final)
    runs, x0, step = [("with", 1), ("with", 2), ("without", 1), ("without", 2)], 330, 124
    body = [text(LEFT, 128, "Before", 13, SOFT)]
    for i, (arm, number) in enumerate(runs):
        x = x0 + i * step + (14 if arm == "without" else 0)
        if number == 1:
            body.append(text(x, 108, "With our server" if arm == "with" else "Without it", 13, weight=600))
        body.append(text(x, 128, f"run {number}", 13, SOFT))
    y, once, later = 140, 0, 0
    for label, key in PROJECTS:
        full = max(t for _, t in end[key].values())
        body += [text(28, y + 24, label, 15, weight=600), text(LEFT, y + 24, f"{before[key]}/{full}", 14, SOFT)]
        for i, run in enumerate(runs):
            x = x0 + i * step + (14 if run[0] == "without" else 0)
            good, total = end[key][run]
            passed, at_once = good == total == full, start[key][run] == [full, full]
            once, later = once + at_once, later + passed
            fill, ink = (BLUE, "#ffffff") if at_once else ("#cfe1f8", INK) if passed else (TRACK, INK)
            body += [f'<rect x="{x}" y="{y}" width="{step - 6}" height="36" rx="4" fill="{fill}"/>',
                     text(x + 12, y + 23, f"{good}/{full}", 14, ink, 600)]
        y += 42
    y += 16
    x = 28
    for fill, label, wide in ((BLUE, "Passes at the first build", 200),
                              ("#cfe1f8", "Passes after reading Delphi's error message", 312),
                              (TRACK, "Still fails some checks", 0)):
        body += [f'<rect x="{x}" y="{y}" width="14" height="14" rx="3" fill="{fill}"/>',
                 text(x + 20, y + 12, label, 13)]
        x += wide
    everything = all(any(end[k][r][0] == max(t for _, t in end[k].values()) for r in runs) for _, k in PROJECTS)
    title = (f"Sonnet migrated all {len(PROJECTS)} projects" if everything else "Sonnet's migrations, run by run")
    return page(title, f"Hidden checks passed in Delphi 13, Win32 and Win64. {once} of 24 passed at once, "
                f"{later} of 24 in the end", body, y + 66, "Claude Sonnet 5.6, medium effort. Each box is one "
                "independent run.")


def risks():
    old, new = (json.loads((ROOT / f"evals/models/h04-{n}-server.json").read_text("utf-8"))["runs"]
                for n in ("old", "new"))
    solved = lambda rows, arm: sum(r["solved"] for r in rows if r["arm"] == arm)
    return bars("One warning made the smallest model reliable on this trap",
                "Runs that solved case h04, out of 20. Claude Haiku 5.5, Free Pascal",
                [("The bug spans three units, and the task names only one", [
                    ("No server", solved(new, "without"), False),
                    ("Server, before", solved(old, "with"), False),
                    ("Server, with risks_left", solved(new, "with"), True)])], 20,
                "The warning was designed after seeing this failure. It is not a general score.")


def improvement():
    runs = json.loads((ROOT / "evals/improvement/migrations.json").read_text("utf-8"))["runs"]
    rows = [(label, sum(r["solved"] for r in runs if r["arm"] == arm), arm == "new") for label, arm in (
        ("This server", "new"), ("The server before", "old"), ("No server", "without"))]
    total = len(runs) // 3
    return bars(f"With this server, {rows[0][1]} of {total} migrations work in Delphi 13. Without it, {rows[2][1]}.",
                "10 small programs, written by an agent that did not see the server. 6 migrations each by Claude Haiku 5.5",
                [("Migrations that pass the hidden test in our build, Win32 and Win64", rows)], total,
                "Without a server, Claude could not build in Delphi. The gain over the server before comes from 2 programs.")


def replication():
    runs = json.loads((ROOT / "evals/replication/migrations.json").read_text("utf-8"))["runs"]
    groups, seen = [], {}
    for model, name in (("haiku", "Claude Haiku 5.5, a small model"), ("sonnet", "Claude Sonnet 5.6, a stronger model")):
        mine = [r for r in runs if r["model"] == model]
        total = len(mine) // 3
        for arm in ("new", "delphi", "without"):
            seen[model, arm] = sum(r["solved"] for r in mine if r["arm"] == arm)
        groups.append((f"{name}: {total} migrations per row", [
            ("This server", seen[model, "new"], True), ("Only its tool build", seen[model, "delphi"], False),
            ("No server", seen[model, "without"], False)], total))
    share = lambda arm: round(100 * sum(v for (_, a), v in seen.items() if a == arm) / (len(runs) / 3))
    return bars(f"{share('new')}% of the migrations work in Delphi 13 with this server, and {share('without')}% without it",
                "20 new programs. A migration works when it passes a hidden test in Win32 and Win64",
                groups, note="By the rule fixed before, the gain is not proven yet (p = 0.06 and 0.50). Data: evals/replication.")


def haiku():
    """The three studies in Delphi 13 with the same model, side by side."""
    groups, sums = [], {}
    for folder, name in (("improvement", "10 small programs"), ("replication", "20 programs"), ("delphi-first", "16 larger programs")):
        runs = json.loads((ROOT / f"evals/{folder}/migrations.json").read_text("utf-8"))["runs"]
        solved = {arm: [r["solved"] for r in runs if (r["model"], r["arm"]) == ("haiku", arm)] for arm in ("new", "delphi", "without")}
        for arm, results in solved.items():
            sums[arm] = [a + b for a, b in zip(sums.get(arm, (0, 0)), (sum(results), len(results)))]
        rows = [(label, sum(solved[arm]), arm == "new") for arm, label in (
            ("new", "This server"), ("delphi", "Only its tool build"), ("without", "No server")) if solved[arm]]
        groups.append((f"{name}: {len(solved['new'])} migrations per row", rows, len(solved["new"])))
    return bars("With this server, {} of {} migrations work in Delphi 13. Without it, {} of {}.".format(*sums["new"], *sums["without"]),
                "Three studies with Claude Haiku 5.5. A migration works when it passes a hidden test in Win32 and Win64", groups,
                note="Each study used the server of its day. Only the first met, alone, the rule fixed before. Data: evals/README.md.")


CHARTS = {"haiku": haiku, "improvement": improvement, "sonnet": sonnet, "risks": risks, "time": time, "time-pt": lambda: time("pt"),
          "replication": replication,
          "stress": stress, "search": retrieval}


def outdated():
    return [name for name, draw in CHARTS.items() if not (OUT / f"{name}.svg").is_file()
            or (OUT / f"{name}.svg").read_text("utf-8") != draw()]


if __name__ == "__main__":
    if "--check" in sys.argv:
        old = outdated()
        sys.exit(f"Out of date: {', '.join(old)}. Run python evals/charts.py" if old else 0)
    OUT.mkdir(parents=True, exist_ok=True)
    for name, draw in CHARTS.items():
        (OUT / f"{name}.svg").write_text(draw(), encoding="utf-8", newline="\n")
