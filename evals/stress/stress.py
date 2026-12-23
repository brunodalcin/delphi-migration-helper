"""Stress test: many generated modules with traps in known places.

python evals/stress/stress.py validate     prove with Free Pascal that every snippet is what it says
python evals/stress/stress.py analyze      measure what the analyzer misses and its false alarms
python evals/stress/stress.py report       run the module report on a generated system

The snippets were validated and committed before the analyzer first ran on them.
"""
import argparse
import json
import random
import re
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parents[1] / "src"), str(HERE.parent)]
from delphi_migration_helper.analyzer import RULES, analyze     # noqa: E402
from delphi_migration_helper.compiler import find_fpc, run     # noqa: E402

ENDINGS = ("Pedido Cliente Nota Caixa Lote Fila Saldo Conta Rota Item Folha Grupo Venda Setor "
           "Turno Carga").split()
MODES = {"old": ("i386", "win32", "delphi"), "new32": ("i386", "win32", "delphiunicode"),
         "new64": ("x86_64", "win64", "delphiunicode")}


def load(name):
    parts = re.split(r"^=== (\S+) (trap|safe)(?: (\w+))?\n", (HERE / f"{name}.txt").read_text(),
                     flags=re.M)
    return [dict(zip(("name", "kind", "breaks", "code"), parts[i:i + 4]))
            for i in range(1, len(parts), 4)]


def make_unit(name, code, rng):
    """Return a unit around one snippet, with random names and some ordinary code."""
    names = {n: n[:-1] + rng.choice(ENDINGS) + str(rng.randint(1, 99))
             for n in sorted(set(re.findall(r"\b\w+_\b", code)))}
    code = re.sub(r"\b\w+_\b", lambda m: names[m[0]], code)
    extra = "".join(
        f"function {rng.choice(ENDINGS)}{i}(A, B: Integer): Integer;\nbegin\n"
        f"  Result := A * {rng.randint(2, 9)} + B;\nend;\n" for i in range(rng.randint(0, 6)))
    # Fake stands for an address that does not fit in 32 bits when pointers are larger.
    return (f"unit {name};\ninterface\nfunction Check: Boolean;\nimplementation\n"
            "uses SysUtils, Classes;\nconst Fake = {$IFDEF WIN64}$123456789A{$ELSE}$12345678"
            f"{{$ENDIF}};\n{extra}{code.strip()}\nend.\n")


def validate(name):
    snippets = load(name)
    fpc = find_fpc()

    def one(job):
        snippet, mode = job
        cpu, target, dialect = MODES[mode]
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
            folder = Path(temp)
            (folder / "Module.pas").write_text(make_unit("Module", snippet["code"],
                                                         random.Random(snippet["name"])))
            (folder / "Run.dpr").write_text("program Run; {$APPTYPE CONSOLE} uses Module; begin "
                                            "if Check then Writeln('OK') else Halt(1); end.")
            code, output = run([fpc, f"-P{cpu}", f"-T{target}", f"-M{dialect}", "-Rintel", "-l-",
                                "-ve", "Run.dpr"], folder, 60)
            if code:
                return "no build", output
            code, output = run([str(folder / "Run.exe")], folder, 20)
            return ("ok" if code == 0 and output == "OK" else "wrong"), output

    jobs = [(s, m) for s in snippets for m in MODES]
    with ThreadPoolExecutor(6) as pool:
        results = dict(zip([(s["name"], m) for s, m in jobs], pool.map(one, jobs)))
    bad = 0
    for s in snippets:
        old, new32, new64 = (results[s["name"], m][0] for m in MODES)
        if s["kind"] == "safe":
            good = old == new32 == new64 == "ok"
        else:
            good = old == "ok" and new64 != "ok" and (new32 == "ok") == (s["breaks"] == "win64")
        bad += not good
        if not good:
            print("BAD", s["name"], old, new32, new64)
            print("   ", next((results[s["name"], m][1][-300:] for m in MODES
                               if results[s["name"], m][0] == "no build"), ""))
    print(f"{len(snippets) - bad}/{len(snippets)} snippets are what they say")
    return bad


def analyze_all(name):
    """One snippet counts once. A trap is found when a finding of its kind is in its own code;
    findings in Check, which is test code, do not count."""
    rows = []
    for s in load(name):
        seen = []
        for seed in range(5):       # other names and other code around it
            unit = make_unit("Module", s["code"], random.Random(f"{s['name']}{seed}"))
            last = unit[:unit.rindex("function Check")].count("\n")
            first = unit[:unit.index("$ENDIF")].count("\n") + 1
            seen.append(sorted({f.rule for f in analyze(unit) if first < f.line <= last}))
        assert all(x == seen[0] for x in seen), f"{s['name']} depends on names: {seen}"
        kinds = {RULES[r][0] for r in seen[0]}
        rows.append({"name": s["name"], "kind": s["kind"], "breaks": s["breaks"],
                     "rules": seen[0], "right": s["breaks"] in kinds if s["kind"] == "trap"
                     else not seen[0]})
    traps, safe = ([r for r in rows if r["kind"] == k] for k in ("trap", "safe"))
    result = {"traps": len(traps), "found": sum(r["right"] for r in traps), "safe": len(safe),
              "false_alarms": sum(not r["right"] for r in safe), "snippets": rows}
    print(f"traps found: {result['found']}/{result['traps']}")
    print("missed:", ", ".join(r["name"] for r in traps if not r["right"]) or "none")
    print(f"false alarms: {result['false_alarms']}/{result['safe']}")
    print("alarmed:", ", ".join(f"{r['name']} ({', '.join(r['rules'])})" for r in safe
                                if not r["right"]) or "none")
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("action", choices=["validate", "analyze"])
    parser.add_argument("--set", choices=["snippets", "holdout"], default="snippets")
    parser.add_argument("--json", metavar="FILE")
    args = parser.parse_args()
    if args.action == "validate":
        sys.exit(bool(validate(args.set)))
    result = analyze_all(args.set)
    if args.json:
        Path(args.json).write_text(json.dumps(result, indent=1) + "\n", encoding="utf-8",
                                   newline="\n")
