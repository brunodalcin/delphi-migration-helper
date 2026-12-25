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
WIDTH, LEFT, RIGHT = 860, 230, 150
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


def bars(title, subtitle, groups, total=None, note="", unit=""):
    """groups: [(heading, [(label, value, highlighted)])], with a total for each group when they differ."""
    body, y = [], 104
    for heading, rows, *own in groups:
        whole = own[0] if own else total
        scale = (WIDTH - LEFT - RIGHT) / whole
        body.append(text(28, y, heading, 14, SOFT, weight=600))
        y += 14
        for label, value, strong in rows:
            body += [text(28, y + 16, label, weight=600 if strong else 400),
                     f'<rect x="{LEFT}" y="{y}" width="{whole * scale:g}" height="22" rx="4" '
                     f'fill="{TRACK}"/>',
                     f'<rect x="{LEFT}" y="{y}" width="{value * scale:g}" height="22" rx="4" '
                     f'fill="{BLUE if strong else GRAY}"/>',
                     text(WIDTH - RIGHT + 14, y + 16, f"{value}{unit}" if unit else f"{value} of {whole}", weight=600 if strong else 400)]
            y += 30
        y += 26
    return page(title, subtitle, body, y + (20 if note else -6), note)


def retrieval():
    data = json.loads((ROOT / "evals/retrieval/results.json").read_text("utf-8"))
    names = (("Keywords + synonyms", "bm25+syn", True), ("Keywords", "bm25", False),
             ("Hybrid", "hybrid", False), ("Semantic", "semantic", False))
    groups = [(heading, [(label, sum(r <= 10 for r in data[f"{key}/{kind}"].values()), strong)
                         for label, kind, strong in names])
              for heading, key in (("The document uses the words of the code", "same"),
                                   ("The document uses other words", "different"))]
    return bars("Keyword search finds more than semantic search",
                "Searches with the right document in the top 10, among about 3,000", groups, 20,
                "Synthetic documents and one small embedding model.")


def stress():
    get = lambda name: json.loads((ROOT / f"evals/stress/{name}.json").read_text("utf-8"))
    groups = []
    for heading, old, new in (("Traps we learned from", "first", "second"),
                              ("New traps, measured once", "holdout-first", "holdout")):
        old, new = get(old), get(new)
        groups.append((f"{heading} ({new['traps']})", [
            ("Rules before", round(100 * old["found"] / old["traps"]), False),
            ("Rules after", round(100 * new["found"] / new["traps"]), True)]))
    after = get("holdout")
    return bars("analyze finds most traps, but not all", "Traps found in short pieces of code", groups, 100,
                f"New traps: also {after['false_alarms']} false alarms in {after['safe']} safe pieces of code.", unit="%")


WORDS = {
    "en": {"title": "Time for each migration",
           "sub": "Mean minutes, Claude Sonnet 5.6",
           "cols": ("Average time", "Runs", "Each run, min", "Passed*"), "with": "With server", "without": "Without",
           "range": "{} to {}", "pair": "{} and {}", "of": "{} of {}",
           "total": "Total: {} min with the server, {} without. The gap can be chance (p = 0.32).",
           "note": "* Passed every check in Delphi 13 at the first build. Time is measured before that build."},
    "pt": {"title": "Tempo de cada migração",
           "sub": "Média em minutos, Claude Sonnet 5.6",
           "cols": ("Tempo médio", "Execuções", "Cada uma, min", "Passaram*"), "with": "Com MCP", "without": "Sem MCP",
           "cases": "20 casos pequenos", "lockbox3": "LockBox3 (já funcionava)", "mercadinho": "Mercadinho (telas)",
           "range": "{} a {}", "pair": "{} e {}", "of": "{} de {}",
           "total": "Total: {} min com o MCP, {} sem. A diferença pode ser acaso (p = 0,32).",
           "note": "* Passaram em tudo na primeira compilação no Delphi 13. O tempo é medido antes dela."}}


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
            body.append(text(x, 108, "With the server" if arm == "with" else "Without it", 13, weight=600))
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
                              ("#cfe1f8", "Passes after it reads the errors of Delphi", 312),
                              (TRACK, "Still fails some checks", 0)):
        body += [f'<rect x="{x}" y="{y}" width="14" height="14" rx="3" fill="{fill}"/>',
                 text(x + 20, y + 12, label, 13)]
        x += wide
    everything = all(any(end[k][r][0] == max(t for _, t in end[k].values()) for r in runs) for _, k in PROJECTS)
    title = (f"Sonnet migrated all {len(PROJECTS)} projects" if everything else "Sonnet's migrations, run by run")
    return page(title, f"Hidden checks passed in Delphi 13. {once} of 24 runs pass at once, {later} in the end", body, y + 66, "Each box is one run of Claude Sonnet 5.6.")


def risks():
    old, new = (json.loads((ROOT / f"evals/models/h04-{n}-server.json").read_text("utf-8"))["runs"]
                for n in ("old", "new"))
    solved = lambda rows, arm: sum(r["solved"] for r in rows if r["arm"] == arm)
    return bars("One warning solves a trap that Haiku kept missing", "Runs that solve one case, h04, in Free Pascal",
                [("One bug in three units, and the task names only one", [
                    ("With the warning", solved(new, "with"), True),
                    ("Without the warning", solved(old, "with"), False),
                    ("Without the server", solved(new, "without"), False)])], 20,
                "We wrote the warning for this case, so this is not a general score.")


WORKS = "Migrations that pass a hidden test in Delphi 13, by Claude Haiku 5.5"


def solved_by(folder, model="haiku"):
    """{arm: [solved]} of one study."""
    found = {}
    for run in json.loads((ROOT / f"evals/{folder}/migrations.json").read_text("utf-8"))["runs"]:
        if run["model"] == model:
            found.setdefault(run["arm"], []).append(run["solved"])
    return found


def both(solved):
    return [("With the server", sum(solved["new"]), True), ("Without it", sum(solved["without"]), False)], len(solved["new"])


def headline(new, without):
    percent = lambda results: round(100 * sum(results) / len(results))
    return f"{percent(new)}% of migrations work with the server, {percent(without)}% without it"


def improvement():
    solved = solved_by("improvement")
    rows, total = both(solved)
    rows.insert(1, ("With the version before", sum(solved["old"]), False))
    return bars(headline(solved["new"], solved["without"]), WORKS, [("10 small programs", rows)], total)


def replication():
    models = [(name, solved_by("replication", model)) for model, name in (
        ("haiku", "Claude Haiku 5.5"), ("sonnet", "Claude Sonnet 5.6"))]
    every = lambda arm: [r for _, solved in models for r in solved[arm]]
    return bars(headline(every("new"), every("without")), "Migrations of 20 programs that pass a hidden test in Delphi 13",
                [(name, *both(solved)) for name, solved in models], note="Not proven yet: the gap can be chance (p = 0.06 and 0.50).")


def haiku():
    """The three studies in Delphi 13 with the same model, side by side."""
    studies = [(name, solved_by(folder)) for folder, name in (
        ("improvement", "10 small programs"), ("replication", "20 programs"), ("delphi-first", "16 larger programs"))]
    every = lambda arm: [r for _, solved in studies for r in solved[arm]]
    return bars(headline(every("new"), every("without")), WORKS, [(name, *both(solved)) for name, solved in studies],
                note="Three studies, added up after we saw the results.")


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
