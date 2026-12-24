"""Fetch the three TurboPack libraries at fixed commits, with and without our patches.

python evals/turbopack/sources.py TARGET_FOLDER

TARGET_FOLDER gets PowerPDF-legacy, PowerPDF-current, PowerPDF-migrated, LockBox3-current, the
same three copies of SysTools and, if a patch for it exists, LockBox3-migrated. Copies that are already
there are kept. The libraries are not part of this repository.
"""
import argparse
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
URL = "https://github.com/TurboPack/"
COPIES = {      # name: (repository, commit, patch)
    "PowerPDF-legacy": ("PowerPDF", "442e394", None),
    "PowerPDF-current": ("PowerPDF", "a7b4b0f03c", None),
    "PowerPDF-migrated": ("PowerPDF", "a7b4b0f03c", "powerpdf.patch"),
    "LockBox3-current": ("LockBox3", "7b99de202d", None),
    "LockBox3-migrated": ("LockBox3", "7b99de202d", "lockbox3.patch"),
    "SysTools-legacy": ("SysTools", "0751544", None),
    "SysTools-current": ("SysTools", "77cf9b9", None),
    "SysTools-migrated": ("SysTools", "77cf9b9", "systools.patch"),
}


def git(*args, folder=None):
    subprocess.run(["git", "-c", "core.autocrlf=false", *map(str, args)], cwd=folder, check=True)


def fetch(target, name):
    repository, commit, patch = COPIES[name]
    if patch and not (HERE / patch).exists():
        return
    folder = target / name
    if folder.exists():
        print("kept:", folder)
        return
    git("clone", "-q", "--no-checkout", "-c", "core.autocrlf=false", URL + repository, folder)
    git("checkout", "-q", commit, folder=folder)
    if patch:
        # The sources have Windows line ends and the patch may not, after a checkout.
        git("apply", "--ignore-whitespace", HERE / patch, folder=folder)
    print("ready:", folder)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("target", type=Path)
    target = parser.parse_args().target.resolve()
    target.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda name: fetch(target, name), COPIES))
