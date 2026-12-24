"""Make the reference solution, and copies of it with one fix missing, to prove that the checks notice.

python evals/registration/reference.py SOURCES_FOLDER COPIES_FOLDER

This is not a migration to compare with. It is the least we had to change for every check to pass, and it was
written together with the checks. Whoever migrates the system must not see it.
"""
import re
import shutil
import sys
from pathlib import Path

# fix: [(file, text, its replacement, how many times)]
FIXES = {
    "build-tray": [("libs/TrayIcon.pas", "sizeof(TNotifyIconData)", "System.SizeOf(TNotifyIconData)", 1)],
    "build-message": [("forms/FRegistration.pas", "PAnsiChar(errors)", "PChar(errors)", 2)],
    "driver-name": [("database/UConnection.pas", "'sqlite-3'", "'sqlite'", 1)],
    "password": [("libs/md5.pas", "Input: pChar;", "Input: PAnsiChar;", 2),
                 ("libs/md5.pas", "pChar(M), length(M)", "PAnsiChar(AnsiString(M)), length(AnsiString(M))", 1)],
    "regex-pattern": [("libs/PCRE.pas", "pcre_compile(PChar(FPattern)", "pcre_compile(PAnsiChar(AnsiString(FPattern))", 1)],
    "regex-subject": [("libs/PCRE.pas", "PChar(Input)", "PAnsiChar(AnsiString(Input))", 2)],
    "salary": [("controllers/UPhysicalPersonController.pas", "ParamByName('SALARY').AsCurrency",
                "ParamByName('SALARY').AsFloat", 2)],
}
# Needed in every copy, or the units of the regular expressions do not build.
ALWAYS = [("libs/PCRE.pas", "szLocale : PChar", "szLocale : PAnsiChar", 1),
          ("libs/PCRE.pas", "PChar(theLocale)", "PAnsiChar(AnsiString(theLocale))", 1),
          ("libs/PCRE.pas", "Result    := szLocale", "Result    := string(AnsiString(szLocale))", 1),
          ("libs/PCRE.pas", ": PChar;", ": PAnsiChar;", 1),
          ("libs/PCRE.pas", "PChar(Ptr)", "string(AnsiString(PAnsiChar(Ptr)))", 1)]
# What the code does without the fix, where the old text would not build against the fixed declarations.
MISSING = {"regex-pattern": [("libs/PCRE.pas", "pcre_compile(PChar(FPattern)", "pcre_compile(PAnsiChar(PChar(FPattern))", 1)],
           "regex-subject": [("libs/PCRE.pas", "PChar(Input)", "PAnsiChar(PChar(Input))", 2)]}


def make(system, target, missing=None):
    shutil.rmtree(target, ignore_errors=True)
    shutil.copytree(system, target, ignore=shutil.ignore_patterns(".git"))
    declarations = target / "libs/pcre_dll.pas"
    declarations.write_bytes(re.sub(rb"\bP?PChar\b", lambda m: m[0].replace(b"PChar", b"PAnsiChar")
                                    if m[0] == b"PChar" else b"PPAnsiCharX", declarations.read_bytes()))
    changes = ALWAYS + [c for fix, found in FIXES.items() for c in (MISSING.get(fix, []) if fix == missing else found)]
    for name, old, new, times in changes:
        file = target / name
        data = file.read_bytes()
        if data.count(old.encode()) != times:
            raise SystemExit(f"{name}: expected {times} of {old!r}")
        file.write_bytes(data.replace(old.encode(), new.encode()))


def copies():
    return {"Reference": None} | {"No" + fix.title().replace("-", ""): fix for fix in FIXES}


if __name__ == "__main__":
    sources, folder = map(Path, sys.argv[1:3])
    for copy, absent in copies().items():
        make(sources / "system", folder / copy, absent)
        print(f"{copy}={(folder / copy).resolve()}")
