"""Build a folder of Delphi projects with nobody at the keyboard, also in the Community Edition.

python evals/delphi_build.py FOLDER [--json FILE] [--minutes 20]

FOLDER holds an All.groupproj, such as the ones that evals/harness.py delphi and evals/abbrevia/delphi.py write.
The Community Edition has no command line compiler, but its IDE builds a project given with -b. The IDE stops at
the first project that fails and waits for OK. This presses it, keeps the messages, and builds the rest.
A Delphi window opens meanwhile. Only the Delphi started here is closed; one that was already open is left alone.
"""
import argparse
import contextlib
import ctypes
import io
import json
import re
import shutil
import subprocess
import sys
import tempfile
import time
from ctypes import wintypes
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "abbrevia"), str(HERE.parent / "delphi"), str(HERE.parent / "src")]
MESSAGE = re.compile(r"\[\w+ (?:Fatal )?Error\].*|^.*\bFatal:.*|^.*\berror MSB.*", re.M)
BM_CLICK = 0xF5


def find_ide():
    found = sorted(Path("C:/Program Files (x86)/Embarcadero/Studio").glob("*/bin/bds.exe"),
                   key=lambda p: float(p.parts[-3]))
    if not found:
        sys.exit("Delphi not found")
    return found[-1]


def press_ok(pid):
    """Press OK in the Build window of one process, and turn down the questions that may follow a failed build.

    They are whether to save the generated project, and what to do with a form whose components are not installed.
    """
    user = ctypes.WinDLL("user32")
    visit = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    user.PostMessageW.argtypes = [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM]

    def read(function, handle):
        buffer = ctypes.create_unicode_buffer(256)
        function(handle, buffer, 256)
        return buffer.value

    def child(handle, caption):
        wanted = ("TButton", ("OK", "&No", "Cancel")[caption])
        if (read(user.GetClassNameW, handle), read(user.GetWindowTextW, handle)) == wanted \
                and user.IsWindowEnabled(handle):
            user.PostMessageW(handle, BM_CLICK, 0, 0)
        return True

    def window(handle, _):
        owner = wintypes.DWORD()
        user.GetWindowThreadProcessId(handle, ctypes.byref(owner))
        kind = read(user.GetClassNameW, handle) if owner.value == pid else ""
        title = read(user.GetWindowTextW, handle)
        if kind == "TProgressForm" or (kind, title) == ("TMessageForm", "Error"):
            user.EnumChildWindows(handle, visit(child), 0)
        elif (kind, title) == ("TMessageForm", "Confirm"):
            user.EnumChildWindows(handle, visit(child), 1)
        elif kind == "TReadErrorDlg":
            user.EnumChildWindows(handle, visit(child), 2)
        return True
    user.EnumWindows(visit(window), 0)


def run_ide(group, seconds):
    """Build one group and return the log of the IDE."""
    log = group.with_suffix(".err")
    log.unlink(missing_ok=True)
    process = subprocess.Popen([str(find_ide()), "-pDelphi", "-ns", "-b", str(group)])
    try:
        end = time.time() + seconds
        while time.time() < end and process.poll() is None:
            press_ok(process.pid)
            if log.exists() and re.search(r"^Elapsed time", text := log.read_text("utf-8-sig", "replace"), re.M):
                return text
            time.sleep(0.5)
    finally:
        if process.poll() is None:
            process.kill()      # it does not close by itself after a build
            process.wait(10)
    raise SystemExit(f"Delphi left no messages for {group} in {seconds:.0f} seconds. Open it once by hand: a "
                     "question, such as one about the licence, may be waiting.")


def build(folder, seconds=1200):
    """Return {project: [] when it was built, or the error messages}."""
    from delphi import write_group
    folder = folder.resolve()
    wanted = re.findall(r'<Projects Include="([^"]+)\.dproj"', (folder / "All.groupproj").read_text("utf-8-sig"))
    left, results, end = list(wanted), {}, time.time() + seconds
    for name in wanted:     # an old program must not pass for a new one
        for old in folder.glob(f"out/{name}/*/{name}.exe"):
            old.unlink()
    group = folder / "Unattended.groupproj"
    try:
        while left:
            with tempfile.TemporaryDirectory() as temp, contextlib.redirect_stdout(io.StringIO()):
                write_group(Path(temp), left)
                shutil.copy(Path(temp) / "All.groupproj", group)
            log = run_ide(group, max(1, end - time.time()))
            started = re.findall(r"^Building (.+)\.dproj \(", log, re.M)
            built = [n for n in left if any(folder.glob(f"out/{n}/*/{n}.exe"))]
            results |= {n: [] for n in built}
            failed = [n for n in started if n in left and n not in built]
            if not failed and len(built) < len(left):
                raise SystemExit(f"Delphi stopped without saying why:\n{log[-1500:]}")
            for name in failed:
                results[name] = [m.strip() for m in dict.fromkeys(MESSAGE.findall(log))] or [log[-1500:]]
            left = [n for n in left if n not in results]
    finally:
        for file in (group, group.with_suffix(".err")):
            file.unlink(missing_ok=True)
    return {n: results[n] for n in wanted}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("folder", type=Path)
    parser.add_argument("--json", type=Path)
    parser.add_argument("--minutes", type=float, default=20)
    args = parser.parse_args()
    begin = time.time()
    found = build(args.folder, args.minutes * 60)
    for project, errors in found.items():
        print(f"{project}: {'does not build' if errors else 'built'}")
        for error in errors:
            print("   ", error)
    print(f"{sum(not e for e in found.values())} of {len(found)} built in {time.time() - begin:.0f} seconds")
    if args.json:
        args.json.write_text(json.dumps(found, indent=1, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
