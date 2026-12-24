"""Use the registration system as a person would, and compare what it says and stores.

python evals/registration/judge.py SOURCES_FOLDER PROJECTS_FOLDER NAME=COPY... [--json FILE]

Give the same names and copies as to prepare.py create, after Delphi built them. Every session runs in its own
folder, with a new copy of the database that comes with the system. The windows open on the screen, but the mouse
and the keyboard are not used. Four sessions run at the same time, and one copy takes less than a minute.
"""
import argparse
import ctypes
import json
import shutil
import sqlite3
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from ctypes import wintypes
from datetime import date
from pathlib import Path

user = ctypes.WinDLL("user32")
HANDLE, UINT, WORD, LONG = wintypes.HWND, wintypes.UINT, ctypes.c_size_t, ctypes.c_ssize_t
for call, result, arguments in (
        ("PostMessageW", wintypes.BOOL, [HANDLE, UINT, WORD, LONG]),
        ("SendMessageTimeoutW", LONG, [HANDLE, UINT, WORD, ctypes.c_void_p, UINT, UINT, ctypes.c_void_p]),
        ("GetParent", HANDLE, [HANDLE]), ("GetMenu", wintypes.HMENU, [HANDLE]),
        ("GetSubMenu", wintypes.HMENU, [wintypes.HMENU, ctypes.c_int]),
        ("GetMenuItemCount", ctypes.c_int, [wintypes.HMENU]),
        ("GetMenuItemID", UINT, [wintypes.HMENU, ctypes.c_int]),
        ("GetMenuStringW", ctypes.c_int, [wintypes.HMENU, UINT, wintypes.LPWSTR, ctypes.c_int, UINT])):
    getattr(user, call).restype, getattr(user, call).argtypes = result, arguments
VISIT = ctypes.WINFUNCTYPE(wintypes.BOOL, HANDLE, wintypes.LPARAM)
SETTEXT, GETTEXT, COMMAND, CLOSE, SETCURSEL, GETCURSEL, GETCHECK = 0x0C, 0x0D, 0x111, 0x10, 0x14E, 0x147, 0xF0
WAIT = 15
CPF, OTHER_CPF = "52998224725", "11144477735"     # valid check digits, belong to nobody we know


class Wrong(Exception):
    pass


def send(handle, message, first=0, second=None):
    """SendMessage that gives up, because a program that hangs must not hang the judge."""
    answer = ctypes.c_size_t()
    if not user.SendMessageTimeoutW(handle, message, first, second, 2, WAIT * 1000, ctypes.byref(answer)):
        raise Wrong("the program does not answer")
    return answer.value


def kind(handle):
    buffer = ctypes.create_unicode_buffer(64)
    user.GetClassNameW(HANDLE(handle), buffer, 64)
    return buffer.value


def text(handle):
    buffer = ctypes.create_unicode_buffer(1024)
    send(handle, GETTEXT, 1024, ctypes.cast(buffer, ctypes.c_void_p))
    return buffer.value


def write(handle, value):
    send(handle, SETTEXT, 0, ctypes.cast(ctypes.c_wchar_p(value), ctypes.c_void_p))


def children(parent, wanted):
    """Controls of one class, from the top of the window to the bottom."""
    found = []

    def visit(handle, _):
        if kind(handle) == wanted:
            box = wintypes.RECT()
            user.GetWindowRect(HANDLE(handle), ctypes.byref(box))
            found.append((box.top, box.left, handle))
        return True
    user.EnumChildWindows(HANDLE(parent), VISIT(visit), 0)
    return [handle for _, _, handle in sorted(found)]


def one(parent, wanted, index=0):
    found = children(parent, wanted)
    if len(found) <= index:
        raise Wrong(f"{wanted} is missing")
    return found[index]


class Program:
    def __init__(self, exe):
        self.process = subprocess.Popen([str(exe)], cwd=exe.parent)

    def windows(self):
        found = []

        def visit(handle, _):
            owner = wintypes.DWORD()
            user.GetWindowThreadProcessId(HANDLE(handle), ctypes.byref(owner))
            if owner.value == self.process.pid and user.IsWindowVisible(HANDLE(handle)):
                found.append((kind(handle), handle))
            return True
        user.EnumWindows(VISIT(visit), 0)
        return found

    def wait(self, *wanted):
        """The first window of one of these classes. A message that nobody expects is a failure."""
        end = time.time() + WAIT
        while time.time() < end:
            for name, handle in self.windows():
                if name in wanted:
                    return handle
                if name == "#32770":
                    raise Wrong(f"unexpected message: {self.words(handle)}")
            if self.process.poll() is not None:
                raise Wrong("the program closed")
            time.sleep(0.05)
        raise Wrong(f"{' or '.join(wanted)} did not open")

    @staticmethod
    def words(handle):
        return " ".join(filter(None, map(text, children(handle, "Static"))))

    def message(self):
        """Read a message, press OK and wait until it is gone."""
        handle = self.wait("#32770")
        words = self.words(handle)
        button = one(handle, "Button")
        user.PostMessageW(handle, COMMAND, user.GetDlgCtrlID(HANDLE(button)), button)
        self.gone(handle)
        return words

    def gone(self, handle):
        end = time.time() + WAIT
        while user.IsWindow(HANDLE(handle)) and user.IsWindowVisible(HANDLE(handle)):
            if time.time() > end:
                raise Wrong("a window does not close")
            time.sleep(0.05)

    def yes(self):
        """Answer Yes. Delphi shows these questions in a window of its own or in one of Windows."""
        end = time.time() + WAIT
        while time.time() < end:
            for name, handle in self.windows():
                if name == "TMessageForm":
                    press(handle, "Yes", "Sim")
                    return self.gone(handle)
                if name == "#32770":
                    user.PostMessageW(handle, COMMAND, 6, 0)
                    return self.gone(handle)
            time.sleep(0.05)
        raise Wrong("no question was asked")

    def login(self, name="admin", password="admin"):
        window = self.wait("TFrmLogin")
        for handle, value in zip(children(window, "TEdit"), (name, password)):
            write(handle, value)
        press(window, "Login")
        return window

    def menu(self, *path):
        window = self.wait("TFrmPrincipal")
        menu = user.GetMenu(window)
        for step, name in enumerate(path):
            for i in range(user.GetMenuItemCount(menu)):
                buffer = ctypes.create_unicode_buffer(64)
                user.GetMenuStringW(menu, i, buffer, 64, 0x400)
                if buffer.value.replace("&", "") == name:
                    break
            else:
                raise Wrong(f"menu {name} is missing")
            if step == len(path) - 1:
                user.PostMessageW(window, COMMAND, user.GetMenuItemID(menu, i), 0)
            else:
                menu = user.GetSubMenu(menu, i)

    def register(self):
        self.menu("Registration", "Physical Person", "To Register")
        return self.wait("TFrmRegistration")

    def search(self, value, by="For Name"):
        window = self.wait("TFrmSearch")
        press(window, by, wanted="TRadioButton")
        time.sleep(0.2)
        write(one(window, "TEdit"), value)
        press(window, "SEARCH")
        return window

    def open_first(self, window):
        """Double click the first line of the list and return the registration window."""
        end = time.time() + WAIT
        while not (grids := [g for g in children(window, "TDBGrid") if user.IsWindowVisible(HANDLE(g))]):
            if any(name == "#32770" for name, _ in self.windows()):
                raise Wrong(self.message())
            if time.time() > end:
                raise Wrong("the list did not appear")
            time.sleep(0.05)
        time.sleep(0.2)
        user.PostMessageW(grids[0], 0x203, 1, 45 << 16 | 150)
        user.PostMessageW(grids[0], 0x202, 0, 45 << 16 | 150)
        return self.wait("TFrmRegistration")


def press(window, *captions, wanted="TButton"):
    for handle in children(window, wanted):
        if text(handle).replace("&", "") in captions:
            user.PostMessageW(user.GetParent(handle), COMMAND, 0, handle)
            return
    raise Wrong(f"{captions[0]} is missing")


PERSON = {"cpf": CPF, "name": "João da Conceição", "email": "joao@example.com", "salary": "1500",
          "comment": "Ação às 10h – café", "gender": 0}


def fill(window, **values):
    for field, value in values.items():
        if field == "gender":
            send(one(window, "TComboBox"), SETCURSEL, value)
        elif field == "cpf":
            write(one(window, "TMaskEdit"), f"{value[:3]}.{value[3:6]}.{value[6:9]}-{value[9:]}")
        else:
            write(one(window, *{"name": ("TEdit", 0), "email": ("TEdit", 1), "salary": ("TCurrencyEdit",),
                                "comment": ("TMemo",)}[field]), value)


def money(value):
    """The number in a text such as 2500,5 or R$ 2.500,50"""
    value = "".join(c for c in value if c.isdigit() or c in ",.-")
    return float(value.replace(".", "").replace(",", ".") if "," in value else value or 0)


def shown(window):
    digits = "".join(c for c in text(one(window, "TMaskEdit")) if c.isdigit())
    return {"cpf": digits, "name": text(one(window, "TEdit")), "email": text(one(window, "TEdit", 1)),
            "comment": text(one(window, "TMemo")), "salary": money(text(one(window, "TCurrencyEdit"))),
            "gender": send(one(window, "TComboBox"), GETCURSEL)}


def stored(folder):
    with sqlite3.connect(f"file:{(folder / 'db.db').as_posix()}?mode=ro", uri=True) as base:
        rows = base.execute("select p.id, cpf, name, email, status, comment, salary, birthday, gender from person p "
                            "join physicalperson f on f.person_id = p.id order by p.id").fetchall()
    base.close()
    return rows


def expect(got, wanted):
    if got != wanted:
        raise Wrong(f"expected {wanted!r}, got {got!r}")


def eighteen_years_ago():
    day = date.today()
    return day.replace(year=day.year - 18, day=28 if (day.month, day.day) == (2, 29) else day.day)


# Each session is a function that names a check with "yield" right before doing it.

def enter(start, _):
    yield "opens the login window"
    program = start()
    window = program.wait("TFrmLogin")
    yield "refuses a wrong password"
    program.login(password="wrong")
    expect(program.message(), "Invalid username and password.")
    yield "accepts the right password"
    program.login()
    program.wait("TFrmPrincipal")
    program.gone(window)


def refuse(start, folder):
    yield "opens the registration window"
    program = start()
    program.login()
    window = program.register()

    def errors(**values):
        fill(window, **values)
        press(window, "Insert")
        return program.message().split("\r\n")
    yield "refuses an empty form, and says why"
    expect(errors(), ["", "CPF is empty.", "Name is Empty.", "E-mail is empty.", "Comment is Empty."])
    yield "refuses a wrong CPF"
    expect(errors(**PERSON | {"cpf": "52998224724"}), ["", "Invalid CPF."])
    yield "refuses a wrong e-mail"
    expect(errors(**PERSON | {"email": "joao.example.com"}), ["", "Invalid e-mail."])
    yield "stores nothing when it refuses"
    expect(stored(folder), [])


def insert(start, folder):
    yield "registers a person"
    program = start()
    program.login()
    window = program.register()
    fill(window, **PERSON)
    press(window, "Insert")
    expect(program.message(), "Successfully inserted.")
    yield "clears the form afterwards"
    expect(shown(window), {"cpf": "", "name": "", "email": "", "comment": "", "salary": 0, "gender": 0})
    yield "stores the person"
    row = stored(folder)[0]
    expect(row[:6] + row[8:], (1, CPF, PERSON["name"], PERSON["email"], 1, PERSON["comment"], "M"))
    yield "stores the salary and the birthday"
    expect((float(row[6]), str(row[7])[:10]), (1500.0, eighteen_years_ago().isoformat()))
    yield "refuses the same CPF and e-mail again"
    fill(window, **PERSON)
    press(window, "Insert")
    expect(program.message(), "\r\nCPF already registered.\r\nE-mail already registered.")
    yield "registers a name of 45 letters with accents"
    long = {"cpf": OTHER_CPF, "name": "Á" + "ção " * 11, "email": "ana@example.com"}
    fill(window, **PERSON | long)
    press(window, "Insert")
    expect(program.message(), "Successfully inserted.")
    expect(stored(folder)[1][2], long["name"])
    yield "shows both again after a restart"
    program.process.kill()
    program = start()
    program.login()
    program.menu("Registration", "Physical Person", "To Search")
    expect(shown(program.open_first(program.search("João"))), PERSON | {"salary": 1500})


def change(start, folder):
    # Plain letters, because we do not know how the Delphi 7 program stored accents.
    with sqlite3.connect(folder / "db.db") as base:
        for i, name, cpf in ((1, "Maria Souza", CPF), (2, "Pedro Lima", OTHER_CPF)):
            base.execute("insert into person values (?, ?, ?, 1, 'old customer', '2024-05-06 07:08:09')",
                         (i, name, f"{name[:5].lower()}@example.com"))
            base.execute("insert into physicalperson values (?, ?, ?, 2500.5, '1980-02-03', 'F')", (i, i, cpf))
    base.close()
    maria = {"cpf": CPF, "name": "Maria Souza", "email": "maria@example.com", "comment": "old customer",
             "salary": 2500.5, "gender": 1}
    yield "says when nobody is found"
    program = start()
    program.login()
    window = program.register()
    press(window, "Search")
    program.search("Zeca")
    expect(program.message(), "No records found.")
    yield "finds a person by code"
    expect(shown(program.open_first(program.search("2", by="For Code"))),
           maria | {"name": "Pedro Lima", "cpf": OTHER_CPF, "email": "pedro@example.com"})
    yield "finds a person by the start of the name"
    press(window, "Search")
    expect(shown(program.open_first(program.search("Mar"))), maria)
    yield "changes a person"
    fill(window, name="Maria Conceição", gender=0)
    press(window, "Edit")
    program.yes()
    expect(program.message(), "Successfully edited.")
    expect([(r[0], r[2], float(r[6]), r[8]) for r in stored(folder)],
           [(1, "Maria Conceição", 2500.5, "M"), (2, "Pedro Lima", 2500.5, "F")])
    yield "deletes only that person"
    press(window, "Delete")
    program.yes()
    expect(program.message(), "Successfully deleted.")
    expect([r[2] for r in stored(folder)], ["Pedro Lima"])


SESSIONS = (enter, refuse, insert, change)


def play(session, exe, copy, system):
    """Return {check: "pass" or what went wrong}. After a failure the session stops."""
    results, programs = {}, []
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        folder = Path(temp).resolve()
        shutil.copy(exe, folder)
        shutil.copy(system / "db.db", folder)     # always the original data, whatever the copy did to its own
        for library in copy.glob("*.dll"):
            shutil.copy(library, folder)

        def start():
            programs.append(Program(folder / exe.name))
            return programs[-1]
        name = None
        try:
            for name in session(start, folder):
                results[name] = "pass"
        except (Wrong, sqlite3.Error, IndexError, UnicodeError) as error:
            results[name] = f"{type(error).__name__}: {error}" if not isinstance(error, Wrong) else str(error)
        finally:
            for program in programs:
                program.process.kill()
                program.process.wait(10)
    return results


def names(session):
    import inspect
    import re
    return re.findall(r'^    yield "(.+)"', inspect.getsource(session), re.M)


def judge(exe, copy, system):
    everything = {name: "not reached" for session in SESSIONS for name in names(session)}
    if not exe:
        return dict.fromkeys(everything, "not built")
    with ThreadPoolExecutor(len(SESSIONS)) as pool:
        for found in pool.map(lambda s: play(s, exe, copy, system), SESSIONS):
            everything |= found
    return everything


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("sources", type=Path)
    parser.add_argument("projects", type=Path)
    parser.add_argument("copies", nargs="+", metavar="NAME=COPY")
    parser.add_argument("--json", type=Path)
    args = parser.parse_args()
    report = {}
    for item in args.copies:
        label, place = item.split("=", 1)
        program = next(iter(args.projects.resolve().glob(f"out/{label}32/Win32/{label}32.exe")), None)
        report[label] = judge(program, Path(place).resolve(), args.sources.resolve() / "system")
        print(f"{label}: {sum(s == 'pass' for s in report[label].values())}/{len(report[label])}")
        for check, state in report[label].items():
            if state != "pass":
                print(f"   {check}: {state}")
    if args.json:
        args.json.write_text(json.dumps(report, indent=1, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
    sys.exit(any(s != "pass" for checks in report.values() for s in checks.values()))
