"""Does the analyzer point at the traps in the eval cases, and stay quiet on ordinary code?

The rules were written by someone who knew these cases, so this is a regression check and
not an estimate of accuracy on other code.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
from delphi_migration_helper.analyzer import RULES, analyze, int32_aliases, used_units     # noqa: E402
from validate import load_cases     # noqa: E402

wanted = hit = 0
missed = []
for name in ("pilot", "hard"):
    for case, source, hidden in load_cases(name):
        texts = {p.name: p.read_text() for p in source.glob("*.pas")}
        aliases = int32_aliases(texts.values())
        info = json.loads((hidden / "case.json").read_text())
        changed = {p.name for p in (hidden / "solution").glob("*.pas")}
        # The report of a unit also covers the units it uses.
        near = changed | {u + ".pas" for n in changed for u in used_units(texts[n])} & set(texts)
        kinds = {t for t in info["traps"] if t != "code page"}
        found = {RULES[f.rule][0] for n in near for f in analyze(texts[n], aliases)}
        wanted += len(kinds)
        hit += len(kinds & found)
        missed += [f"{case}: {kind}" for kind in sorted(kinds - found)]
        for unit in sorted(near):
            rules = sorted({f.rule for f in analyze(texts[unit], aliases)})
            print(f"{case:20} {unit:22} {', '.join(rules) or '-'}")
plain = sorted((Path(__file__).parent / "hard/system/src").glob("Cad*.pas"))
noise = {p.name: [f.rule for f in analyze(p.read_text())] for p in plain}
noisy = {n: r for n, r in noise.items() if r}
print(f"traps pointed at: {hit}/{wanted}; missed: {missed or 'none'}")
print(f"ordinary units flagged: {len(noisy)}/{len(plain)} {noisy or ''}")
sys.exit(bool(missed or noisy))
