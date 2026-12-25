"""Safe access to the files of one Delphi project."""
import codecs
import html
import os
import re
import sys
from dataclasses import dataclass
from pathlib import Path

from .analyzer import blank, used_units

SOURCE = {".pas", ".dpr", ".dpk", ".inc", ".dfm"}
TEXT = SOURCE | {".md", ".txt"}
SKIP = {".git", ".svn", "__history", "__recovery", "node_modules", ".venv"}
MAX_BYTES = 2_000_000


class ToolError(Exception):
    """A problem the model or the user can act on."""


@dataclass
class TextFile:
    text: str       # always with \n line ends when the file uses only \r\n
    encoding: str
    crlf: bool

    def encode(self, text):
        if self.crlf:
            text = text.replace("\r\n", "\n").replace("\n", "\r\n")
        try:
            return text.encode(self.encoding)
        except UnicodeEncodeError as error:
            bad = text[error.start]
            raise ToolError(f"{bad!r} does not exist in this file's encoding "
                            f"({self.encoding}). Use #$ codes instead.") from None


def ansi_codepage():
    """The code page in which old Delphi and Windows on this machine read a file without a mark at its start."""
    if sys.platform == "win32":
        import ctypes
        page = f"cp{ctypes.windll.kernel32.GetACP()}"
        try:
            codecs.lookup(page)
        except LookupError:
            page = "cp1252"
        return "cp1252" if page == "cp65001" else page
    return "cp1252"


def decode(data, ansi="cp1252"):
    if data.startswith(b"\xef\xbb\xbf"):
        encoding = "utf-8-sig"
    elif data.startswith((b"\xff\xfe", b"\xfe\xff")):
        encoding = "utf-16"
    else:
        encoding = "latin-1"
        for option in ("utf-8", ansi):
            try:
                data.decode(option)
            except UnicodeDecodeError:
                continue
            encoding = option
            break
        if encoding == "utf-8" and data.isascii():
            encoding = ansi     # an old compiler reads new accents as ANSI
    # Damaged Unicode is still shown, and broken_letters names the file.
    text = data.decode(encoding, "replace" if encoding in ("utf-16", "utf-8-sig") else "strict")
    crlf = "\r\n" in text and text.count("\n") == text.count("\r\n")
    return TextFile(text.replace("\r\n", "\n") if crlf else text, encoding, crlf)


class Project:
    def __init__(self, root, codepage=None):
        """codepage is the one of the old files, such as 1251. Without it, the one of this machine is used."""
        self.root, self.codepage = Path(root).resolve(), codepage
        self.ansi = f"cp{codepage}" if codepage else ansi_codepage()
        try:
            codecs.lookup(self.ansi)
        except LookupError:
            raise ToolError(f"Unknown code page: {codepage}") from None
        if not self.root.is_dir():
            raise ToolError(f"Project folder not found: {root}")

    def path(self, relative, kinds=SOURCE):
        full = (self.root / relative).resolve()
        if not full.is_relative_to(self.root) or SKIP & set(full.relative_to(self.root).parts):
            raise ToolError(f"{relative} is outside the project")
        if full.suffix.lower() not in kinds:
            raise ToolError(f"{relative}: only {', '.join(sorted(kinds))} files are allowed")
        if not full.is_file():
            raise ToolError(f"File not found: {relative}")
        return full

    def find(self, given, kinds=SOURCE):
        """Like path, but also takes a name alone, such as Orders, when only one file has it."""
        if not re.search(r"[\\/]", given) and not (self.root / given).is_file():
            found = [f for f in self.files(kinds) if given.lower() in (f.name.lower(), f.stem.lower())]
            if len(found) == 1:
                return found[0]
            if found:
                raise ToolError(f"{given} is more than one file. Give one of: "
                                f"{', '.join(self.name(f) for f in found[:10])}")
        return self.path(given, kinds)

    def name(self, full):
        return full.relative_to(self.root).as_posix()

    def read(self, full):
        return decode(full.read_bytes(), self.ansi)

    def too_large(self):
        """Source files that no tool reads, so that nobody takes silence for a good sign."""
        return [self.name(f) for f in self.files({".pas", ".dpr", ".inc"}, large=True) if f.stat().st_size > MAX_BYTES]

    def broken_letters(self):
        """Files whose accents an editor has probably damaged. The compiler accepts them and shows wrong text."""
        rows = []
        for full in self.files({".pas", ".dpr", ".inc"}):
            file = self.read(full)
            if "\ufffd" in file.text:
                rows.append({"file": self.name(full), "problem": "It holds the character U+FFFD, which an editor writes in place "
                                                                 "of a letter that it could not read. Restore these letters."})
            elif file.encoding == "utf-8":
                rows.append({"file": self.name(full), "problem": "It is UTF-8 without a mark at its start. Delphi reads it as "
                             "ANSI, and accents in strings turn into two wrong letters. Save it as UTF-8 with BOM."})
        return rows[:20]

    def files(self, kinds=TEXT, large=False):
        for folder, folders, names in os.walk(self.root):
            folders[:] = sorted(f for f in folders if f not in SKIP)
            for name in sorted(names):
                full = Path(folder) / name
                if (full.suffix.lower() in kinds and not full.is_symlink()
                        and (large or full.stat().st_size <= MAX_BYTES)):
                    yield full

    def folders(self, seeds, paths=()):
        """Return the folders with source code, in the order in which a compiler must search them.

        Old projects keep copies of a unit, such as Backup/Orders.pas. Taking the wrong one would test code that nobody
        ships. The right copy is one that was given, that a program names, or that lies beside the code in use or in a
        search path of the project. When none of this decides, or no order of the folders gives the right one, we ask.
        """
        copies = {}
        for full in self.files({".pas", ".inc"}):
            copies.setdefault(full.name.lower(), []).append(full)
        # The first one is what is built. The others only help: units by themselves, and programs by the units they name.
        main, others = seeds[0], [f for f in seeds[1:] if f != seeds[0]]
        names = [f.name.lower() for f in others]
        given = [f for f in others if f.suffix.lower() == ".pas" and names.count(f.name.lower()) == 1]

        def named_by(program):
            found = ((program.parent / name).resolve() for _, _, name in named_paths(self.read(program).text))
            return {f.name.lower(): f for f in found if f.is_file()} if program.suffix.lower() == ".dpr" else {}
        chosen = {main.name.lower(): main} | {k: v for k, v in named_by(main).items() if v != main}
        for full in given:
            chosen.setdefault(full.name.lower(), full)
        helpful = [named_by(f) for f in others]
        trusted = [main.parent, *(f.parent for f in given)]
        hints = {k: v for part in helpful for k, v in part.items() if all(p.get(k, v) == v for p in helpful)}
        named = [f.parent for f in chosen.values()]
        work = [(f, True) for f in chosen.values()]
        for name, full in hints.items():
            chosen.setdefault(name, full)
        trusted += [p for p in map(Path, paths) if p.is_dir()]
        contents = {}

        def differ(one, two):
            for f in (one, two):
                if f not in contents:
                    contents[f] = f.read_bytes()
            return contents[one] != contents[two]

        def ask(name):
            advice = ("Name its folder in the search path of the project file (.dproj or .dof), or " if name.endswith(".inc") else
                      "Give the right one together with the program, name it in the uses clause of the program with in 'path', or ")
            raise ToolError(f"There are {len(copies[name])} different files for {copies[name][0].name}, and it is not certain "
                            f"which one the compiler would take: {', '.join(self.name(f) for f in copies[name][:5])}. "
                            f"{advice}move the other copies out of the project.")

        # Whether a file is one of several equal copies. Then the folder where it lies says nothing about the others.
        reached, open_names, used = {f for f, _ in work}, {}, []
        while work:
            user, certain = work.pop(0)
            text = self.read(user).text
            wanted = {f"{u.lower()}.pas" for u in used_units(text)}
            for name in re.findall(r"\{\$I(?:NCLUDE)?\s+'?([^'}*\n]+?)'?\s*\}", text, re.I):
                if not (user.parent / name).is_file():
                    wanted.add(re.split(r"[\\/]", name)[-1].lower())
            for name in sorted(wanted & copies.keys()):
                here = copies[name]
                beside = next((f for f in here if certain and f.parent == user.parent), None)
                known = chosen.get(name)
                if known:
                    if beside and name in open_names and differ(known, beside):
                        ask(name)       # two units would each take their own copy
                    if known not in reached:
                        reached.add(known)
                        work.append((known, True))
                    continue
                full = next((f for p in trusted for f in here if f.parent == p), None)
                if not full and beside:
                    full, open_names[name] = beside, True
                sure = bool(full) or len(here) == 1
                if not full and any(differ(here[0], f) for f in here[1:]):
                    used.append(name)
                    continue
                chosen[name] = full = full or here[0]
                if full not in reached:
                    reached.add(full)
                    work.append((full, sure))
        for name in used:
            if name not in chosen:
                ask(name)

        others = sorted({f.parent for f in self.files({".pas", ".inc", ".dfm"})})
        order = list(dict.fromkeys([*trusted, *named, *(f.parent for f in chosen.values()), *others]))
        # A compiler searches folder by folder. So the folder of the right copy must come before those of the others.
        after = {}
        for name, full in chosen.items():
            if full not in reached:
                continue
            for other in copies.get(name, ()):
                if other.parent != full.parent and differ(full, other):
                    after.setdefault(other.parent, {})[full.parent] = name
        sorted_folders = []
        while order:
            free = next((p for p in order if not any(q in order for q in after.get(p, ()))), None)
            # The folder of the program is always searched first.
            if free is None or not sorted_folders and free != order[0]:
                ask(next(name for q, name in after[order[0]].items() if q in order))
            order.remove(free)
            sorted_folders.append(free)
        return sorted_folders

    def shared_settings(self, file, target):
        """Like settings. For a test or a unit without a project file, each part on which all other programs agree."""
        if any(file.with_suffix(kind).is_file() for kind in (".dproj", ".bdsproj", ".dof", ".cfg")):
            return self.settings(file, target)
        others = [self.settings(f, target) for f in self.files({".dpr"})]
        agreed = [{tuple(o[part]) for o in others if o[part]} for part in range(3)]
        return tuple(list(a.pop()) if len(a) == 1 else [] for a in agreed)

    def settings(self, program, target="win32"):
        """Return the search paths, defines and namespaces of the project file beside a program, and none of its commands."""
        for kind, read in ((".dproj", from_dproj), (".bdsproj", from_bdsproj), (".dof", from_dof), (".cfg", from_cfg)):
            file = program.with_suffix(kind)
            if file.is_file():
                paths, defines, namespaces = read(decode(file.read_bytes(), self.ansi).text, target)
                break
        else:
            return [], [], []
        clean = lambda values: list(dict.fromkeys(v for v in (v.strip().strip('"') for v in values) if v
                                                  and not v.startswith("$(DCC_") and "$" not in re.sub(r"\$\(\w+\)", "", v)))
        # A path to another computer would make Windows sign in there.
        paths = [p for p in clean(paths) if not re.match(r"\$\(DELPHI\)|[\\/]{2}", p, re.I)]
        return ([p if p.startswith("$") else str((program.parent / p).resolve()) for p in paths],
                [d for d in clean(defines) if re.fullmatch(r"\w+(=\w*)?", d)], clean(namespaces))


def named_paths(text):
    """Yield (start, end, path) for each unit in 'path' of a uses clause. The same words in a string are left alone."""
    code = blank(text)
    for clause in re.finditer(r"\b(?:uses|contains)\b[^;]*;", code, re.I):
        for match in re.finditer(r"\bin\s+('[^']*')", clause[0], re.I):
            start, end = clause.start() + match.start(1), clause.start() + match.end(1)
            name = text[start + 1:end - 1].replace("''", "'")
            if not re.match(r"[\\/]{2}", name):
                yield start, end, name


def from_dproj(text, target):
    """Only the groups of the default configuration and of this platform, as Delphi would do."""
    chosen = re.search(r"<Config\s+Condition=\"'\$\(Config\)'==''\">\s*(\w+)", text)
    keys = dict(re.findall(r'<BuildConfiguration\s+Include="([^"]+)">\s*<Key>(\w+)</Key>', text))
    keys = {name.lower(): key for name, key in keys.items()}
    key = keys.get(chosen[1].lower() if chosen else "debug", keys.get("debug"))
    parents = dict(re.findall(r"<Key>(\w+)</Key>\s*<CfgParent>(\w+)</CfgParent>", text))
    mine = {key}
    while (above := parents.get(key)) and above not in mine:
        mine.add(above)
        key = above
    older = re.search(r"<Configuration\s+Condition=\"[^\"]*\">\s*(\w+)", text)     # Delphi 2007
    kept = []
    for condition, body in re.findall(r"<PropertyGroup(?:\s+Condition=\"([^\"]*)\")?\s*>(.*?)</PropertyGroup>", text, re.S):
        other = [k for k in re.findall(r"\$\((Cfg_\d+)(?:_\w+)?\)", condition) if key and k not in mine]
        platforms = re.findall(r"\$\((?:Base|Cfg_\d+)_(\w+)\)", condition)
        named = re.search(r"==\s*'(\w+)\|", condition)
        if named and named[1].lower() != (older[1].lower() if older else "debug"):
            continue
        if not other and (not platforms or target in (p.lower() for p in platforms)):
            kept.append(body)
    values = lambda name: [v for body in kept for block in re.findall(rf"<{name}>([^<]*)</{name}>", body)
                           for v in html.unescape(block).split(";")]
    return values("DCC_UnitSearchPath") + values("DCC_IncludePath"), values("DCC_Define"), values("DCC_Namespace")


def from_bdsproj(text, target):
    value = lambda name: [v for block in re.findall(rf'<Directories\s+Name="{name}">([^<]*)<', text, re.I)
                          for v in html.unescape(block).split(";")]
    return value("SearchPath"), value("Conditionals"), []


def from_dof(text, target):
    value = lambda name: [v for line in re.findall(rf"^{name}=(.*)$", text, re.I | re.M) for v in line.split(";")]
    return value("SearchPath"), value("Conditionals"), []


def from_cfg(text, target):
    value = lambda letters: [v for line in re.findall(rf'^-[{letters}]"?([^"\n]*)"?\s*$', text, re.M) for v in line.split(";")]
    return value("UI"), value("D"), []
