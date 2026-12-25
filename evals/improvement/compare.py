"""The statistics of this study: exact or by permutation, with nothing but the standard library.

python evals/improvement/compare.py warnings OLD.json NEW.json      files of evals/stress/stress.py analyze
python evals/improvement/compare.py migrations migrations.json
python evals/improvement/compare.py programs migrations.json       the same, with the program as the unit
python evals/improvement/compare.py quiz quiz-results.json
python evals/improvement/compare.py time                            the 174 and 224 minutes of the earlier study
"""
import json
import random
import sys
from collections import defaultdict
from math import comb, sqrt
from pathlib import Path

HERE = Path(__file__).resolve().parent
TIMES = 100_000


def mcnemar(gained, lost):
    """Exact, two-sided: could the pairs that changed have gone either way by chance?"""
    n = gained + lost
    return min(1.0, 2 * sum(comb(n, k) for k in range(min(gained, lost) + 1)) / 2 ** n) if n else 1.0


def wilson(good, total):
    """95% interval of a proportion."""
    z, p = 1.96, good / total
    middle, spread = p + z * z / (2 * total), z * sqrt(p * (1 - p) / total + z * z / (4 * total ** 2))
    return (middle - spread) / (1 + z * z / total), (middle + spread) / (1 + z * z / total)


def permute(strata, seed=1):
    """Two-sided p of the difference of two arms, with the labels shuffled only inside each stratum."""
    rng = random.Random(seed)
    seen = abs(sum(sum(a) * len(b) - sum(b) * len(a) for a, b in strata))
    hits = 0
    for _ in range(TIMES):
        total = 0
        for a, b in strata:
            both = a + b
            first = sum(rng.sample(both, len(a)))
            total += first * len(b) - (sum(both) - first) * len(a)
        hits += abs(total) >= seen - 1e-9
    return (hits + 1) / (TIMES + 1)


def flip(differences, seed=1):
    """Two-sided p of a paired difference, with the sign of each pair flipped at random."""
    rng, seen = random.Random(seed), abs(sum(differences))
    hits = sum(abs(sum(d if rng.random() < .5 else -d for d in differences)) >= seen - 1e-9 for _ in range(TIMES))
    return (hits + 1) / (TIMES + 1)


def warnings(old, new):
    old, new = (json.loads(Path(f).read_text("utf-8")) for f in (old, new))
    before = {s["name"]: s for s in old["snippets"]}
    assert before.keys() == {s["name"] for s in new["snippets"]}, "not the same snippets"
    traps = [(before[s["name"]]["right"], s["right"]) for s in new["snippets"] if s["kind"] == "trap"]
    gained, lost = traps.count((False, True)), traps.count((True, False))
    p = mcnemar(gained, lost)
    good = p < .05 and gained > lost and new["false_alarms"] <= old["false_alarms"]
    print(f"traps found: {old['found']} -> {new['found']} of {new['traps']} ({gained} gained, {lost} lost, p = {p:.4g})")
    for kind in sorted({s["breaks"] for s in new["snippets"] if s["breaks"]}):
        mine = [(before[s["name"]]["right"], s["right"]) for s in new["snippets"] if s["breaks"] == kind]
        print(f"  {kind}: {sum(a for a, _ in mine)} -> {sum(b for _, b in mine)} of {len(mine)}")
    print(f"false alarms: {old['false_alarms']} -> {new['false_alarms']} of {new['safe']}")
    print("RULE A:", "better" if good else "not better")


def migrations(file):
    rows = json.loads(Path(file).read_text("utf-8"))["runs"]
    for model in sorted({r["model"] for r in rows}):
        by = defaultdict(lambda: defaultdict(list))
        for r in rows:
            if r["model"] == model:
                by[r["arm"]][r["case"]].append(int(r["solved"]))
        for arm, tasks in by.items():
            flat = [v for t in tasks.values() for v in t]
            low, high = wilson(sum(flat), len(flat))
            print(f"{model} {arm:8} {sum(flat)}/{len(flat)} = {sum(flat) / len(flat):.0%}, 95% interval {low:.0%} to {high:.0%}")
        found = {other: permute([(by["new"][c], by[other][c]) for c in by["new"] if by[other][c]])
                 for other in ("without", "old") if by["new"] and by[other]}
        for other, p in found.items():
            print(f"  new against {other}: p = {p:.4g}")
        if len(found) == 2:
            small, large = sorted(found, key=found.get)
            print("  RULE B: new against", f"{small}:", "different" if found[small] < .025 else "no evidence")
            print("  RULE B: new against", f"{large}:", "different" if found[small] < .025 and found[large] < .05
                  else "no evidence")


def programs(file):
    """Each program counts once. Runs of one program are alike, so they are not independent evidence."""
    rows, pairs = json.loads(Path(file).read_text("utf-8"))["runs"], defaultdict(list)
    share = lambda **which: (lambda v: sum(v) / len(v) if v else None)(
        [r["solved"] for r in rows if all(r[k] == x for k, x in which.items())])
    for model in sorted({r["model"] for r in rows}):
        for other in sorted({r["arm"] for r in rows} - {"new"}):
            gaps = {}
            for case in sorted({r["case"] for r in rows}):
                new, old = share(model=model, arm="new", case=case), share(model=model, arm=other, case=case)
                if new is not None and old is not None:
                    gaps[case] = new - old
            if gaps:
                pairs[other].append(gaps)
                show(f"{model}: new against {other}", list(gaps.values()))
    for other, models in pairs.items():
        if len(models) > 1:
            show(f"all models: new against {other}", [sum(m[c] for m in models) / len(models) for c in models[0]])


def together(model, *files):
    """Several studies as one. Decided after seeing the data, so it is a hint and not a proof."""
    runs = [r for f in files for r in json.loads(Path(f).read_text("utf-8"))["runs"] if r["model"] == model]
    for other in sorted({r["arm"] for r in runs} - {"new", "old"}):
        both = {r["case"] for r in runs if r["arm"] == other}
        part = lambda arm: [r for r in runs if r["arm"] == arm and r["case"] in both]
        rate = lambda arm, case: (lambda v: sum(v) / len(v))([r["solved"] for r in part(arm) if r["case"] == case])
        print(f"{sum(r['solved'] for r in part('new'))}/{len(part('new'))} new, {sum(r['solved'] for r in part(other))}/{len(part(other))} {other}")
        show(f"{model}: new against {other}", [rate("new", c) - rate(other, c) for c in sorted(both)])


def show(name, gaps):
    better, worse = sum(g > 0 for g in gaps), sum(g < 0 for g in gaps)
    print(f"{name}: {better} programs better, {worse} worse, {len(gaps) - better - worse} equal; "
          f"mean {sum(gaps) / len(gaps):+.0%}, p = {flip(gaps):.4g}")


def quiz(file):
    data = json.loads(Path(file).read_text("utf-8"))
    questions = sorted({q for r in data["readers"] for q in r["right"]})
    share = lambda version, q: [r["right"][q] for r in data["readers"] if r["version"] == version]
    mean = lambda values: sum(values) / len(values)
    old, new = ({q: mean(share(v, q)) for q in questions} for v in ("old", "new"))
    p = flip([new[q] - old[q] for q in questions])
    shorter = 1 - data["words"]["new"] / data["words"]["old"]
    print(f"right answers: {mean(old.values()):.1%} -> {mean(new.values()):.1%}, p = {p:.4g}; {shorter:.0%} shorter")
    more = mean(new.values()) - mean(old.values())
    print("RULE C:", "better" if more > 0 and p < .05 or more >= 0 and shorter >= .2 else "not better")


def earlier_time():
    rows = json.loads((HERE.parent / "results/freepascal.json").read_text("utf-8"))["runs"]
    by = defaultdict(lambda: defaultdict(float))
    for r in rows:
        by[r["task"]][r["arm"]] += r["minutes"]
    gaps = {t: a["with"] - a["without"] for t, a in by.items()}
    print(f"{sum(a['with'] for a in by.values()):.0f} min with, {sum(a['without'] for a in by.values()):.0f} without; "
          f"p = {flip(list(gaps.values())):.2f} over {len(gaps)} tasks")
    for task, gap in sorted(gaps.items(), key=lambda g: -abs(g[1]))[:4]:
        print(f"  {task}: {gap:+.0f} min")


if __name__ == "__main__":
    {"warnings": warnings, "migrations": migrations, "programs": programs, "quiz": quiz, "together": together, "time": earlier_time}[sys.argv[1]](*sys.argv[2:])
