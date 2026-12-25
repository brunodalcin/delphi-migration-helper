"""Draw the README charts from the result files, so that they cannot disagree with the data.

python evals/charts.py            write docs/charts/*.svg
python evals/charts.py --check    fail when a chart is out of date
"""
import json
import sys
from base64 import b64encode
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


PLAIN = (("Mercadinho", "mercadinho", "Shop: login, products and sales"),
         ("Register", "registration", "Login, people and SQLite, by others"),
         ("Abbrevia", "abbrevia", "Creates and opens zip files"),
         ("PowerPDF", "powerpdf", "Writes PDF documents"),
         ("SysTools", "systools", "E-mail attachments and text search"),
         ("LockBox3", "lockbox3", "Encrypts data. Worked already"))


def overview():
    """Sonnet in Delphi 13 in plain words: what each project does and how its four runs ended."""
    rows = lambda name: json.loads((ROOT / f"evals/results/{name}.json").read_text("utf-8"))["runs"]
    good = lambda row: all(isinstance(c, dict) and all(s == "pass" for s in c.values())
                           for c in row["checks"].values())
    key = lambda row: (row["task"], row["arm"], row["round"])
    first, small = {}, []
    for row in rows("delphi13"):
        if row["group"] in ("pilot", "hard"):
            small.append(good(row))
        else:
            first[key(row)] = good(row)
    fixed = {key(row) for row in rows("delphi13-second-chance") if good(row)}
    people = json.loads((ROOT / "evals/registration/results/sonnet.json").read_text("utf-8"))["runs"]
    first |= {key(row): good(row) for row in people if row["stage"] == "first"}
    fixed |= {key(row) for row in people if row["stage"] == "second" and good(row)}
    looks = {"once": ("#0b8a20", "#ffffff", "\u2713", "Works at the first build"),
             "later": ("#cdebd2", INK, "\u2713", "Works after reading Delphi's error"),
             "no": ("#dc3c3d", "#ffffff", "\u2717", "Wrong results")}
    body, y, x0 = [], 96, 540
    for name, task, what in PLAIN:
        body += [text(28, y + 25, name, 17, weight=600), text(160, y + 25, what, 16, SOFT)]
        for i, run in enumerate(sorted(k for k in first if k[0] == task)):
            state = "once" if first[run] else "later" if run in fixed else "no"
            fill, ink, mark, _ = looks[state]
            body += [f'<rect x="{x0 + i * 74}" y="{y}" width="66" height="38" rx="6" fill="{fill}"/>',
                     text(x0 + i * 74 + 33, y + 26, mark, 20, ink, 700, "middle")]
        y += 50
    x, y = 28, y + 12
    for fill, ink, mark, label in looks.values():
        body += [f'<rect x="{x}" y="{y}" width="20" height="20" rx="4" fill="{fill}"/>',
                 text(x + 10, y + 15, mark, 13, ink, 700, "middle"), text(x + 28, y + 15, label, 14)]
        x += 60 + len(label) * 7.2
    once, total = sum(first.values()), len(first)
    later = sum(ok or run in fixed for run, ok in first.items())
    return page(f"{once} of {total} migrations worked at the first build, {later} of {total} after one retry",
                "Each project was migrated four times by Claude Sonnet 5.6 and tested in Delphi 13",
                body, y + 64, f"Win32 and Win64, but Register only Win32. Not shown: 20 small cases, where {sum(small)} of "
                f"{len(small)} runs worked at the first build.")


def story():
    """The demo shop before and after, from the screenshots of the real screens."""
    def picture(name, x, y, width):
        data = (ROOT / f"docs/images/{name}.png").read_bytes()
        height = width * int.from_bytes(data[20:24], "big") / int.from_bytes(data[16:20], "big")
        return (f'<image x="{x}" y="{y}" width="{width}" height="{height:g}" '
                f'href="data:image/png;base64,{b64encode(data).decode()}"/>'
                f'<rect x="{x}" y="{y}" width="{width}" height="{height:g}" fill="none" stroke="#c9c8c4"/>')
    body = [text(28, 104, "\u2717 Before", 17, "#b3261e", 600),
            text(28, 128, "It builds. The right password is refused.", 14, SOFT),
            picture("mercadinho-before", 28, 146, 280),
            text(350, 262, "\u2192", 40, SOFT, 600, "middle"),
            text(392, 104, "\u2713 After", 17, "#0b8a20", 600),
            text(392, 128, "Login, product list and sales work.", 14, SOFT),
            picture("mercadinho-list", 392, 146, 440)]
    return page("Same program, before and after the migration", "Real screens of the demo shop, built in Delphi 13",
                body, 500)


def improvement():
    runs = json.loads((ROOT / "evals/improvement/migrations.json").read_text("utf-8"))["runs"]
    rows = [(label, sum(r["solved"] for r in runs if r["arm"] == arm), arm == "new") for label, arm in (
        ("This server", "new"), ("The server before", "old"), ("No server", "without"))]
    total = len(runs) // 3
    return bars(f"With this server, {rows[0][1]} of {total} migrations work in Delphi 13. Without it, {rows[2][1]}.",
                "10 small programs, written by an agent that did not see the server. 6 migrations each by Claude Haiku 5.5",
                [("Migrations that pass the hidden test at the first build, Win32 and Win64", rows)], total,
                "The gain over the server before comes from 2 of the 10 programs. Data: evals/improvement.")


CHARTS = {"improvement": improvement, "overview": overview, "story": story, "sonnet": sonnet, "risks": risks, "time": time, "time-pt": lambda: time("pt"), "stress": stress, "modules": modules, "delphi13": delphi, "search": retrieval}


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
