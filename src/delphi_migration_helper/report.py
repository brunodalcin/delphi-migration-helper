"""Report the state of every module of a Delphi project, using Free Pascal.

passed          built, and every test that uses it passed
failed          built, but a test that uses it failed; the fault may be in a unit it uses
compile error   the error is in this module
blocked         a module it depends on does not compile
untested        built, but no test uses it, so nobody knows if it works
check in Delphi it needs a unit that Free Pascal does not have, such as VCL screens
"""
import argparse
import json
import os
import re
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from .analyzer import analyze, blank, int32_aliases, used_units
from .compiler import TARGETS, find_fpc, run, without_unicode
from .project import Project, ToolError, decode

PASSED, FAILED, ERROR, BLOCKED, UNTESTED, DELPHI = STATES = (
    "passed", "failed", "compile error", "blocked", "untested", "check in Delphi")
WORST = (ERROR, FAILED, BLOCKED, DELPHI, UNTESTED, PASSED)
TEST_FOLDERS = {"test", "tests", "teste", "testes"}
NOTE = ("Built with Free Pascal in Unicode mode, not with Delphi. Passed means only that the "
        "tests using the module passed.")


class Builder:
    """Builds modules for one target. Units already built are reused, so big projects are fast."""

    def __init__(self, project, fpc, target, mode, out):
        self.fpc, self.cpu, self.out = fpc, f"-P{TARGETS[target]}", Path(out)
        self.out.mkdir()
        try:
            folders = project.folders([f for f in project.files({".dpr"})])
        except ToolError:       # two files for one unit; make_report says so
            folders = sorted({f.parent for f in project.files({".pas", ".inc"})})
        options = [f"-T{target}", f"-M{mode}", "-Rintel", "-l-", "-ve",
                   f"-FE{self.out}", f"-FU{self.out}"]
        options += [f"-{kind}{folder}" for folder in folders for kind in ("Fu", "Fi")]
        self.config = self.out / "options.cfg"     # a long list does not fit in a command line
        self.config.write_text("\n".join(options), encoding="mbcs" if sys.platform == "win32"
                               else "utf-8")
        probe = self.out / "compilerprobe.pas"
        probe.write_text("program compilerprobe; uses SysUtils; begin end.")
        problem = self.build(probe)
        if problem is not None:     # otherwise every module would be blamed for this
            raise ToolError(f"Free Pascal cannot build for {target}: {problem[-400:]}")

    def build(self, full, place=None):
        """Return None on success, or the compiler output."""
        extra = [f"-Fu{self.out}", f"-FE{place}", f"-FU{place}"] if place else []
        code, output = run([self.fpc, self.cpu, f"@{self.config}", *extra, str(full)],
                           place or self.out, 300)
        return None if code == 0 else output

    def is_built(self, full):
        return (self.out / f"{full.stem.lower()}.ppu").is_file()

    def build_group(self, units):
        group = self.out / "groupofunits.pas"
        group.write_text("unit groupofunits; interface uses " + ", ".join(u.stem for u in units)
                         + "; implementation end.", encoding="ascii", errors="replace")
        return self.build(group)


def blamed(output, by_name):
    """Return the project unit that stopped the compiler, if the output names one."""
    missing = re.search(r"Can't find unit \S+ used by (\S+)", output)
    found = re.search(r"^(.+?)\(\d+(?:,\d+)?\) (?:Error|Fatal): ", output, re.M)
    name = missing[1] if missing else Path(found[1]).stem if found else ""
    return by_name.get(name.lower())


def build_units(builder, single, units, texts):
    """Return {unit: (state, reason)} for units with a unique name.

    All are built in one run. When a unit breaks the run, the units that depend on it are marked
    without building them, so the number of runs follows the number of causes.
    """
    by_name = {f.stem.lower(): f for f in single}
    users = {f: [] for f in single}
    for full in single:
        clauses = " ".join(re.findall(r"\buses\b.*?;", texts[full], re.I | re.S))
        if "{$" in clauses:
            continue        # the dependency may be conditional, so only the compiler knows
        for name in used_units(texts[full]):
            if name.lower() in by_name:
                users[by_name[name.lower()]].append(full)
    states, left = {}, list(single)
    while left:
        output = builder.build_group(left)
        if output is None:
            return states | {full: (UNTESTED, "") for full in left}
        root = blamed(output, by_name)
        output = builder.build(root) if root in left else None
        if output is None:
            break       # no clear cause: the caller builds the rest one by one
        states[root] = state, reason = explain(output, root, units)
        queue = [root]
        while queue:
            for user in users[queue.pop()]:
                # A module with both problems is blocked, whichever the compiler meets first.
                if user not in states or (state != DELPHI and states[user][0] == DELPHI):
                    states[user] = ((DELPHI, reason if "through" in reason
                                     else f"{reason}, through {root.stem}") if state == DELPHI
                                    else (BLOCKED, reason if state == BLOCKED
                                          else f"{root.name} {reason}"))
                    queue.append(user)
        left = [f for f in left if f not in states]
    return states


def explain(output, full, units):
    """Turn compiler output into (state, reason)."""
    missing = re.search(r"Can't find unit (\S+) used by (\S+)", output)
    if missing and missing[1].lower() not in units:
        name, user = missing[1], missing[2]
        via = "" if user.lower() == full.stem.lower() else f", through {user}"
        return DELPHI, f"needs {name}{via}"
    found = re.search(r"^(.+?)\((\d+)(?:,\d+)?\) (?:Error|Fatal): (.+)$", output, re.M)
    if not found:
        return ERROR, output.strip().splitlines()[-1][:200] if output.strip() else "no output"
    where = Path(found[1]).name
    if "cannot be converted to ansi/shortstring at compile-time" in found[3]:
        # Free Pascal refuses a resourcestring in a typed constant in Unicode mode; Delphi does not.
        return DELPHI, f"{where} line {found[2]}: likely a Free Pascal limit on string constants"
    if where.lower() == full.name.lower():
        return ERROR, f"line {found[2]}: {found[3]}"
    return BLOCKED, f"{where} line {found[2]}: {found[3]}"


def examine(project, fpc, modules, tests, texts, target, folder, run_tests):
    """Return ({module: (state, reason)}, {test: (state, reason)}) for one target."""
    units = {f.stem.lower() for f in texts if f.suffix.lower() == ".pas"}
    builder = Builder(project, fpc, target, "delphiunicode", folder / target)
    names = [f.stem.lower() for f in texts if f.suffix.lower() == ".pas"]
    single = [f for f in texts if f.suffix.lower() == ".pas" and names.count(f.stem.lower()) == 1]
    known = build_units(builder, single, units, texts)
    states = {}
    for full in modules:
        output = None
        if full not in known and not (full in single and builder.is_built(full)):
            output = builder.build(full)
        states[full] = known.get(full) or ((UNTESTED, "") if output is None
                                           else explain(output, full, units))

    def try_test(job):
        number, test = job
        place = folder / f"{target}-{number}"
        place.mkdir()
        output = builder.build(test, place)
        if output is not None:
            return explain(output, test, units)
        if not run_tests:
            return UNTESTED, "not run"
        code, output = run([str(place / (test.stem + ".exe"))], place, 60)
        output = output.replace(str(place) + os.sep, "")    # reports get shared; keep paths out
        reason = " ".join(output.split("\n")[:2])[:160]
        return (FAILED, f"{reason} (exit {code})".strip()) if code else (PASSED, "")

    with ThreadPoolExecutor(3) as pool:
        outcomes = dict(zip(tests, pool.map(try_test, enumerate(tests))))
    used = {t: {u.lower() for u in used_units(texts[t])} for t in tests}
    for full, (state, _) in list(states.items()):
        results = [(t, outcomes[t]) for t in tests if full.stem.lower() in used[t]]
        if state != UNTESTED or not results:
            continue
        bad = [(t, r) for t, (s, r) in results if s == FAILED]
        if bad:
            states[full] = FAILED, f"{bad[0][0].name}: {bad[0][1]}"
        elif all(s == PASSED for _, (s, _) in results):
            states[full] = PASSED, ", ".join(t.name for t, _ in results)
        else:
            states[full] = UNTESTED, "its test did not run: " + next(
                f"{t.name}: {r}" for t, (s, r) in results if s != PASSED)
    return states, outcomes


def screen_problems(full, text, ansi="cp1252"):
    """Check a form against its unit without a compiler. Return None when there is no form."""
    form = full.with_suffix(".dfm")
    if not form.is_file():
        return None
    data = form.read_bytes()
    if data[:1] == b"\xff" or data[:4] == b"TPF0":
        return ["the form is stored as binary; save it as text in Delphi to have it checked"]
    form_text = decode(data, ansi).text
    code = blank(text)
    if re.match(r"\s*(?:inherited|inline)\b", form_text, re.I):
        return []       # its parts may be declared in the parent form
    known = {w.lower() for w in re.findall(r"\w+", code)}
    parts = re.findall(r"^\s*object (\w+)\s*:", form_text, re.M | re.I)[1:]
    events = re.findall(r"^\s*On\w+ = (\w+)\s*$", form_text, re.M)
    problems = [f"component {n} is in the form but not in the unit"
                for n in dict.fromkeys(parts) if n.lower() not in known]
    return problems + [f"event handler {n} is in the form but not in the unit"
                       for n in dict.fromkeys(events) if n.lower() not in known | {"nil"}]


def is_test(project, full):
    parents = full.relative_to(project.root).parts[:-1]
    return bool(TEST_FOLDERS & {p.lower() for p in parents})


def make_report(project, fpc=None, run_tests=True):
    fpc = find_fpc(fpc)
    texts = {f: project.read(f).text for f in project.files({".pas", ".dpr"})}
    modules = [f for f in texts if not is_test(project, f)]
    tests = [f for f in texts if is_test(project, f) and f.suffix.lower() == ".dpr"]
    if not modules:
        raise ToolError("No .pas or .dpr files found outside the test folders")
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        folder = Path(temp).resolve()
        with ThreadPoolExecutor(len(TARGETS)) as pool:
            done = list(pool.map(lambda target: examine(
                project, fpc, modules, tests, texts, target, folder, run_tests), TARGETS))
        broken = [f for f in modules if any(states[f][0] == ERROR for states, _ in done)]
        old = Builder(project, fpc, "win32", "delphi", folder / "old") if broken else None
        old_errors = {f for f in broken if old.build(f) is not None}
    aliases = int32_aliases(texts.values())
    sources = {f: project.read(f).text for f in project.files({".pas", ".dpr", ".inc"})}
    old_strings = without_unicode(sources)
    rows = []
    for full in modules:
        per_target = {t: done[i][0][full] for i, t in enumerate(TARGETS)}
        state = min((s for s, _ in per_target.values()), key=WORST.index)
        screen = screen_problems(full, texts[full], project.ansi) if full.suffix.lower() == ".pas" else None
        reasons = [f"{t}: {r}" for t, (s, r) in per_target.items() if s == state and r]
        same = len({r for s, r in per_target.values()}) == 1
        reason = per_target["win32"][1] if same else "; ".join(reasons)
        if full in old_strings and state in (PASSED, UNTESTED):
            state, reason = DELPHI, "its source turns Unicode strings off for Free Pascal"
        if full in old_errors:
            reason += " (also fails in Delphi 7 mode: broken code or a Free Pascal limit)"
        rows.append({"module": project.name(full), "state": state,
                     "win32": per_target["win32"][0], "win64": per_target["win64"][0],
                     "screen": screen is not None, "screen_problems": screen or [],
                     "reason": reason,
                     "risks": sorted({x.rule for x in analyze(texts[full], aliases)})})
    names = [f.stem.lower() for f in texts if f.suffix.lower() == ".pas"]
    return {
        "summary": {s: sum(r["state"] == s for r in rows) for s in STATES},
        "modules": rows,
        "tests": [{"test": project.name(t), **{target: {"state": done[i][1][t][0],
                                                       "reason": done[i][1][t][1]}
                                               for i, target in enumerate(TARGETS)}}
                  for t in tests],
        "repeated_names": sorted({n for n in names if names.count(n) > 1}),
        "note": NOTE,
    }


def compare(report, before):
    """Return what changed since an older report. A module that got worse is a regression."""
    old = {r["module"]: r["state"] for r in before["modules"]}
    new = {r["module"]: r["state"] for r in report["modules"]}
    changed = [(m, old[m], new[m]) for m in sorted(old.keys() & new.keys()) if old[m] != new[m]]
    return {
        "better": [c for c in changed if WORST.index(c[2]) > WORST.index(c[1])],
        "worse": [c for c in changed if WORST.index(c[2]) < WORST.index(c[1])],
        "added": sorted(new.keys() - old.keys()), "removed": sorted(old.keys() - new.keys()),
    }


def ordered(report):
    """Worst first; among equals, modules with known risks first."""
    return sorted(report["modules"], key=lambda r: (WORST.index(r["state"]), not r["risks"],
                                                    r["module"]))


def as_text(report):
    rows = ordered(report)
    width = max(len(r["module"]) for r in rows)
    lines = []
    for r in rows:
        extra = [r["reason"]] if r["reason"] else []
        extra += r["screen_problems"]
        if r["risks"] and r["state"] != PASSED:
            extra.append("risks: " + ", ".join(r["risks"]))
        lines.append(f"{r['state'].upper():16}{r['module']:{width}}  "
                     f"{'[screen] ' if r['screen'] else ''}{' | '.join(extra)}".rstrip())
    total = len(rows)
    lines += ["", f"{total} modules: " + ", ".join(
        f"{count} {state}" for state, count in report["summary"].items() if count)]
    if report["repeated_names"]:
        lines.append("Units with the same name in two folders, so the result may be about the "
                     "wrong copy: " + ", ".join(report["repeated_names"]))
    if "changes" in report:
        for label in ("worse", "better"):
            lines += [f"{label.upper()} {m}: {a} -> {b}" for m, a, b in report["changes"][label]]
        for label in ("added", "removed"):
            lines += [f"{label} {m}" for m in report["changes"][label]]
    return "\n".join(lines + [report["note"]])


def as_markdown(report):
    cell = lambda text: text.replace("|", "\\|").replace("\n", " ")
    lines = ["# Module report", "", "| State | Modules |", "|---|---|"]
    lines += [f"| {state} | {count} |" for state, count in report["summary"].items()]
    lines += ["", "| Module | Win32 | Win64 | Reason | Risks |", "|---|---|---|---|---|"]
    lines += [f"| `{r['module']}`{' (screen)' if r['screen'] else ''} | {r['win32']} | {r['win64']} "
              f"| {cell('; '.join([r['reason']] * bool(r['reason']) + r['screen_problems']))} | {', '.join(r['risks'])} |" for r in ordered(report)]
    return "\n".join(lines + ["", report["note"], ""])


def main():
    parser = argparse.ArgumentParser(prog="delphi-migration-report", description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("project", nargs="?", default=".", help="folder of the Delphi project")
    parser.add_argument("--fpc", help="path to the Free Pascal compiler")
    parser.add_argument("--no-run", action="store_true",
                        help="build the test programs but do not run them")
    parser.add_argument("--json", metavar="FILE", help="also write the report as JSON")
    parser.add_argument("--markdown", metavar="FILE", help="also write the report as Markdown")
    parser.add_argument("--baseline", metavar="FILE",
                        help="JSON of an older report; list what got better or worse since then")
    args = parser.parse_args()
    try:
        report = make_report(Project(args.project), args.fpc, not args.no_run)
        if args.baseline:
            before = json.loads(Path(args.baseline).read_text(encoding="utf-8"))
            report["changes"] = compare(report, before)
    except (ToolError, OSError, ValueError, KeyError) as error:
        sys.exit(f"Could not make the report: {error}")
    if args.json:
        Path(args.json).write_text(json.dumps(report, indent=1, ensure_ascii=False) + "\n",
                                   encoding="utf-8")
    if args.markdown:
        Path(args.markdown).write_text(as_markdown(report), encoding="utf-8")
    print(as_text(report))
    if args.baseline:       # known problems do not fail the run; new ones do
        return 1 if report["changes"]["worse"] else 0
    return 1 if report["summary"][FAILED] or report["summary"][ERROR] else 0


if __name__ == "__main__":
    sys.exit(main())
