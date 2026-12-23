"""Build and run project tests with Free Pascal, as an approximation of Delphi 12."""
import os
import shutil
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from .project import ToolError

TARGETS = {"win32": "i386", "win64": "x86_64"}
WARNING = "Checked with Free Pascal in Unicode mode, not with Delphi 12."


def find_fpc(explicit=None):
    options = [explicit, os.environ.get("FPC"), shutil.which("fpc")]
    options += sorted(Path("C:/FPC").glob("*/bin/i386-win32/fpc.exe"), reverse=True)
    for option in options:
        if option and Path(option).is_file():
            return str(option)
    raise ToolError("Free Pascal not found. Install it, or start the server with --fpc PATH.")


def run(command, folder, timeout):
    try:
        done = subprocess.run(command, cwd=folder, capture_output=True, text=True,
                              errors="replace", stdin=subprocess.DEVNULL, timeout=timeout)
        return done.returncode, (done.stdout + done.stderr).strip()
    except subprocess.TimeoutExpired:
        return -1, f"stopped after {timeout} seconds"
    except OSError as error:
        return -1, str(error)


def build(project, fpc, full, target, execute, timeout=60):
    folders = sorted({str(f.parent) for f in project.files({".pas", ".inc"})})
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as out:
        command = [fpc, f"-P{TARGETS[target]}", f"-T{target}", "-Mdelphiunicode", "-Rintel",
                   "-l-", "-vew", f"-FE{out}", f"-FU{out}"]
        for folder in folders:
            command += [f"-Fu{folder}", f"-Fi{folder}"]
        code, output = run(command + [str(full)], out, timeout)
        result = {"file": project.name(full), "target": target}
        if code:
            return result | {"status": "compile error", "output": output[-3000:]}
        if not execute:
            return result | {"status": "compiled"}
        code, output = run([str(Path(out) / (full.stem + ".exe"))], out, timeout)
        return result | {"status": "failed" if code else "passed", "output": output[-3000:]}


def test(project, fpc, units=(), tests=()):
    """Verdict is passed only when behaviour was tested, never for a clean compile alone."""
    if not units and not tests:
        raise ToolError("Give units to compile, test programs to run, or both")
    jobs = [(project.path(u, {".pas"}), False) for u in units]
    jobs += [(project.path(t, {".dpr"}), True) for t in tests]
    fpc = find_fpc(fpc)
    work = [(full, target, execute) for full, execute in jobs for target in TARGETS]
    with ThreadPoolExecutor(min(4, os.cpu_count() or 1)) as pool:
        results = list(pool.map(lambda job: build(project, fpc, *job), work))
    if any(r["status"] in ("compile error", "failed") for r in results):
        verdict = "failed"
    else:
        verdict = "passed" if tests else "review by hand"
    note = WARNING if tests else WARNING + " It compiles, but no behaviour was tested."
    return {"verdict": verdict, "results": results, "note": note}
