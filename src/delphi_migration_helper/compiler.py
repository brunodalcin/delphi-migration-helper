"""Build and run project tests with Free Pascal, as an approximation of Delphi."""
import os
import re
import shutil
import subprocess
import tempfile
import zipfile
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from . import analyzer
from .project import Project, ToolError

TARGETS = {"win32": "i386", "win64": "x86_64"}
WARNING = "Checked with Free Pascal in Unicode mode, not with Delphi."


# A source can switch Free Pascal back to one-byte strings, and then a pass proves nothing.
NOT_UNICODE = re.compile(r"\{\$mode\s+(?!delphiunicode\b)\w+|\{\$modeswitch\s+unicodestrings\s*-",
                         re.I)


def without_unicode(texts):
    """Return the files that turn Unicode strings off, directly or through an include file."""
    bad = {f for f, text in texts.items() if NOT_UNICODE.search(text)}
    while True:
        names = {n for f in bad for n in (f.name.lower(), f.stem.lower())
                 if f.suffix.lower() == ".inc"}
        new = {f for f, text in texts.items() if f not in bad and any(
            Path(i.strip("'")).name.lower() in names
            for i in re.findall(r"\{\$I(?:NCLUDE)?\s+([^\s}]+)", text, re.I))}
        if not new:
            return bad
        bad |= new


def find_fpc(explicit=None):
    options = [explicit, os.environ.get("FPC"), shutil.which("fpc")]
    options += sorted(Path("C:/FPC").glob("*/bin/i386-win32/fpc.exe"), reverse=True)
    for option in options:
        if option and Path(option).is_file():
            return str(option)
    raise ToolError("Free Pascal not found. Install it, or start the server with --fpc PATH.")


# Free Pascal cannot read these code pages reliably.
WIDE = {"cp932", "cp936", "cp949", "cp950", "cp65001"}


def run(command, folder, timeout):
    try:
        done = subprocess.run(command, cwd=folder, capture_output=True, text=True,
                              errors="replace", stdin=subprocess.DEVNULL, timeout=timeout)
        return done.returncode, (done.stdout + done.stderr).strip()
    except subprocess.TimeoutExpired:
        return -1, f"stopped after {timeout} seconds"
    except OSError as error:
        return -1, str(error)


def build(project, fpc, full, target, execute, units=(), timeout=60):
    paths, defines = project.settings(full, target)[0], project.defines(full, target)
    folders = project.folders([full, *(u for u in units if u != full and u.suffix.lower() == ".pas")], paths)
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as out:
        command = [fpc, f"-P{TARGETS[target]}", f"-T{target}", "-Mdelphiunicode", "-Rintel",
                   "-l-", "-vew", f"-FE{out}", f"-FU{out}"]
        for folder in folders:
            command += [f"-Fu{folder}", f"-Fi{folder}"]
        # The configurations of Delphi set these two themselves, and they say nothing about the code.
        command += [f"-d{d}" for d in defines if d.upper() not in ("DEBUG", "RELEASE")]
        if project.codepage and project.ansi not in WIDE:
            command.append(f"-Fccp{project.codepage}")
        code, output = run(command + [str(full)], out, timeout)
        result = {"file": project.name(full), "target": target, "warnings": find_warnings(output)}
        if defines:
            result["defines"] = defines
        if code:
            return result | {"status": "compile error", "output": first_errors(output)}
        if not execute:
            return result | {"status": "compiled"}
        code, output = run([str(Path(out) / (full.stem + ".exe"))], out, timeout)
        return result | {"status": "failed" if code else "passed", "output": output[-3000:]}


def first_errors(output):
    """The errors come between many warnings, and the first one is usually the cause of the others."""
    errors = re.findall(r"^.*\b(?:Error|Fatal): .*$", output, re.M)
    return "\n".join(re.sub(r"^.*[\\/](?=[^\\/]+\(\d+)", "", e) for e in errors[:15]) or output[-3000:]


def find_warnings(output):
    """Return (file, message, line) for each compiler warning."""
    return [(Path(file).name, message.strip(), int(line)) for file, line, message in re.findall(
        r"^(.+?)\((\d+),\d+\) Warning: (.*)$", output, re.M)]


def old_copy(project, changes, commit, folder):
    """Write the project as it was in a commit. Files that are new since then are added to it."""
    archive = Path(folder) / "old.zip"
    changes.git("archive", "--format=zip", "-o", str(archive), commit)
    old = Path(folder) / "old"
    old.mkdir()
    with zipfile.ZipFile(archive) as packed:
        packed.extractall(old)
    for full in project.files({".pas", ".dpr", ".inc"}):
        copy = old / project.name(full)
        if not copy.exists():
            copy.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(full, copy)
    return Project(old, project.codepage)


def count(results, target, names):
    """Count each warning once, even when several programs compile the same unit."""
    total = Counter()
    for result in results:
        if result["target"] == target:
            total |= Counter((f, m) for f, m, _ in result["warnings"] if f.lower() in names)
    return total


def compare_warnings(project, now, before, commit):
    names = {f.name.lower() for f in project.files({".pas", ".dpr", ".inc"})}
    summary = {"total": {t: sum(count(now, t, names).values()) for t in TARGETS}}
    if before is None:
        return summary | {"new": None, "why": "No applied change to compare with, or the older code could not be read"}
    summary["compared_with"] = commit[:12]
    broken = {r["target"] for r in now + before if r["status"] == "compile error"}
    found = {}
    for target in TARGETS:
        if target in broken:
            continue
        for (file, message), times in (count(now, target, names)
                                       - count(before, target, names)).items():
            row = found.setdefault((file, message), {
                "file": file, "message": message, "times": 0, "targets": [], "lines": sorted({
                    line for r in now for f, m, line in r["warnings"] if (f, m) == (file, message)})})
            row["times"] = max(row["times"], times)
            row["targets"].append(target)
    summary["new"] = list(found.values())[:30] if len(broken) < len(TARGETS) else None
    if len(found) > 30:
        summary["not_listed"] = len(found) - 30
    if broken:
        summary["why"] = ("Not compared, because the code does not build now or did not build "
                          f"before: {', '.join(sorted(broken))}")
    return summary


def test(project, fpc, units=(), tests=(), changes=None):
    """Verdict is passed only when behaviour was tested, never for a clean compile alone."""
    if not units and not tests:
        raise ToolError("Give units to compile, test programs to run, or both")
    # A program given as a unit is only compiled, because running it was not asked for.
    jobs = [(project.find(u, {".pas", ".dpr"}), False) for u in units]
    jobs += [(project.find(t, {".dpr"}), True) for t in tests]
    given = [full for full, _ in jobs]
    fpc = find_fpc(fpc)
    work = [(full, target, execute) for full, execute in jobs for target in TARGETS]
    commit = changes.before() if changes else None
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder, \
            ThreadPoolExecutor(min(4, os.cpu_count() or 1)) as pool:
        running = pool.map(lambda job: build(project, fpc, *job, given), work)
        before = None
        try:
            old = commit and old_copy(project, changes, commit, Path(folder).resolve())
            if old:
                before = list(pool.map(lambda job: build(old, fpc, old.root / project.name(job[0]), job[1], False,
                                                         [old.root / project.name(f) for f in given]), work))
        except (ToolError, OSError, zipfile.BadZipFile):
            before = None      # the comparison is extra; the test itself must still run
        results = list(running)
    warnings = compare_warnings(project, results, before, commit)
    for result in results:
        del result["warnings"]
    if any(r["status"] in ("compile error", "failed") for r in results):
        verdict = "failed"
    else:
        verdict = "passed" if tests else "review by hand"
    texts = {f: project.read(f).text for f in project.files({".pas", ".dpr", ".inc"})}
    old_strings = sorted(project.name(f) for f in without_unicode(texts))
    left, hidden = analyzer.risks_left(project, [full for full, _ in jobs])
    foreign = [project.name(f) for f, t in texts.items() if not t.isascii()] if project.ansi in WIDE else []
    if (old_strings or hidden or foreign) and verdict == "passed":
        verdict = "review by hand"
    note = WARNING if tests else WARNING + " It compiles, but no behaviour was tested."
    if foreign:
        note += (f" Free Pascal does not read the letters of code page {project.ansi[2:]} as Delphi does, so test text with "
                 f"such letters in Delphi: {', '.join(foreign[:10])}")
    if old_strings:
        note += (" These files turn Unicode strings off for Free Pascal, so this run does not show "
                 f"what Delphi does: {', '.join(old_strings[:10])}")
    if left["places"]:
        note += (" risks_left lists code that still matches a known trap, in the tested units and in "
                 "units related to them. Read each place, then fix it or tell the user why it is safe.")
    if hidden:
        note += (" Some of these traps never show in Free Pascal: Delphi changed the type, or refuses the "
                 "call as ambiguous (E2251). This run does not show what Delphi does with: "
                 f"{', '.join(hidden[:10])}")
    answer = {"verdict": verdict, "risks_left": left, "results": results, "warnings": warnings, "note": note}
    if letters := project.broken_letters():
        answer["broken_letters"] = letters
    return answer
