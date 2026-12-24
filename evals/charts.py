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
STATES = {"passed": ("#0b8a20", "\u2713"), "failed": ("#dc3c3d", "\u2717"),
          "compile error": ("#8f1d1e", "!"), "blocked": ("#fbb315", "\u25a0"),
          "check in Delphi": (BLUE, "D"), "untested": ("#c9c8c4", "?")}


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


def bars(title, subtitle, groups, total, note=""):
    """groups: [(heading, [(label, value, highlighted)])]"""
    body, y, scale = [], 100, (WIDTH - LEFT - RIGHT) / total
    for heading, rows in groups:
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


def modules():
    data = [(label, json.loads((ROOT / f"evals/reports/{name}.json").read_text("utf-8"))["summary"])
            for label, name in (("Before migration", "before"), ("After migration", "after"))]
    total = sum(data[0][1].values())
    scale, body, y = (WIDTH - LEFT - 28) / total, [], 90
    for label, summary in data:
        body.append(text(28, y + 22, label))
        x = LEFT
        for state, (color, _) in STATES.items():
            count = summary[state]
            if count:
                body.append(f'<rect x="{x:g}" y="{y}" width="{count * scale - 2:g}" height="32" '
                            f'rx="3" fill="{color}"/>')
                dark = state in ("untested", "blocked")
                body.append(text(x + count * scale / 2 - 1, y + 21, count, 14 if count > 1 else 12,
                                 INK if dark else "#ffffff", 600, "middle"))
                x += count * scale
        y += 50
    x, y = 28, y + 12
    for state in (s for s in STATES if any(d[s] for _, d in data)):
        color, mark = STATES[state]
        body += [f'<rect x="{x}" y="{y}" width="18" height="18" rx="3" fill="{color}"/>',
                 text(x + 9, y + 14, mark, 13, INK if state in ("untested", "blocked")
                      else "#ffffff", 700, "middle"), text(x + 25, y + 14, state, 14)]
        x += 48 + len(state) * 8
    after = data[1][1]
    title = (f"After migration, {after['passed']} of {total} modules pass and "
             f"{after['failed'] or 'none'} fail")
    return page(title, f"Module report on the {total}-module sample system, reference solutions, "
                "Free Pascal, Win32 and Win64", body, y + 72,
                f"{after['untested']} modules still have no test, so the report does not call "
                "them done.")


def delphi():
    groups = []
    for bits in ("Win32", "Win64"):
        rows = []
        for name, label in (("Migrated", "Migrated"), ("Legacy", "Old code, unchanged")):
            lines = (ROOT / f"delphi/results/{name}-{bits}.txt").read_text().splitlines()
            rows.append((label, sum(x.startswith("PASS ") for x in lines), name == "Migrated"))
        groups.append((bits, rows))
    return bars("The migrated cases work in Delphi 13", "Cases that pass, out of 20. "
                "Reference solutions, Delphi 13 Community Edition", groups, 20,
                "On Win64, one old case does not compile. The others compile without warnings "
                "and still fail.")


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


def abbrevia():
    data = json.loads((ROOT / "evals/abbrevia/results/delphi13.json").read_text("utf-8"))["copies"]
    passed = lambda key, target: sum(s == "pass" for s in data[key][target]["checks"].values())
    rows = (("Not migrated", "original", False), ("Claude alone", "without", False),
            ("Claude with the server", "with", True))
    return bars("A real library: both migrations work in Delphi 13",
                "Hidden checks passed on Abbrevia 3.05, out of 11. One run per arm",
                [(target, [(label, passed(key, target), strong) for label, key, strong in rows])
                 for target in ("Win32", "Win64")], 11,
                "Not migrated: builds for Win32 and loses files from archives; does not build "
                "for Win64.")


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
    """The worst run of Sonnet for each project next to where it started, in Delphi 13 if it was run."""
    in_delphi = (ROOT / "evals/results/delphi13.json").is_file()
    rows = lambda name: json.loads((ROOT / f"evals/results/{name}.json").read_text("utf-8"))["runs"]
    after = tally(rows("delphi13" if in_delphi else "freepascal"))
    before = delphi_start() if in_delphi else {
        k: v["untouched", 0][0] for k, v in tally(rows("baseline")).items()}
    body, y, width = [], 104, WIDTH - LEFT - 190
    body += [f'<rect x="{LEFT}" y="{y - 14}" width="14" height="14" rx="3" fill="{GRAY}"/>',
             text(LEFT + 20, y - 2, "Before", 13), f'<rect x="{LEFT + 90}" y="{y - 14}" width="14" '
             f'height="14" rx="3" fill="{BLUE}"/>', text(LEFT + 110, y - 2, "After Sonnet, worst run", 13)]
    y += 14
    perfect = every = 0
    for label, key in PROJECTS:
        cells = after[key].values()
        total = max(t for _, t in cells)
        worst = min(g / t * (t == total) for g, t in cells) * total
        full = sum(g == t == total for g, t in cells)
        perfect, every = perfect + full, every + len(cells)
        body.append(text(28, y + 25, label, 15, weight=600))
        for i, (value, color) in enumerate(((before[key], GRAY), (worst, BLUE))):
            top = y + i * 18
            body.append(f'<rect x="{LEFT}" y="{top}" width="{width}" height="16" rx="4" fill="{TRACK}"/>')
            if value:
                body.append(f'<rect x="{LEFT}" y="{top}" width="{width * value / total:g}" height="16" '
                            f'rx="4" fill="{color}"/>')
            body.append(text(LEFT + width + 12, top + 13, f"{value:g} of {total}", 13, INK if i else SOFT,
                             600 if i else 400))
        body.append(text(LEFT + width + 92, y + 31, f"{full}/{len(cells)} runs full", 12, SOFT))
        y += 54
    tool = "Delphi 13" if in_delphi else "Free Pascal"
    title = (f"Sonnet passes every check in all {len(PROJECTS)} projects" if perfect == every else
             f"Sonnet passes every check in {perfect} of {every} project runs")
    return page(title, f"Hidden checks passed for Win32 and Win64, in {tool}. Claude Sonnet 5.6, "
                "medium effort", body, y + 34, "Runs with and without the server are counted together: "
                "both did equally well." if perfect == every else "Runs with and without the server are "
                "counted together.")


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


CHARTS = {"sonnet": sonnet, "risks": risks, "abbrevia": abbrevia, "stress": stress, "modules": modules, "delphi13": delphi, "search": retrieval}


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
