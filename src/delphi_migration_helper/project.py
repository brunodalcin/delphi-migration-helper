"""Safe access to the files of one Delphi project."""
import os
import re
from dataclasses import dataclass
from pathlib import Path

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


def decode(data):
    if data.startswith(b"\xef\xbb\xbf"):
        encoding = "utf-8-sig"
    else:
        encoding = "latin-1"
        for option in ("utf-8", "cp1252"):
            try:
                data.decode(option)
            except UnicodeDecodeError:
                continue
            encoding = option
            break
        if encoding == "utf-8" and data.isascii():
            encoding = "cp1252"     # an old compiler reads new accents as ANSI
    text = data.decode(encoding)
    crlf = "\r\n" in text and text.count("\n") == text.count("\r\n")
    return TextFile(text.replace("\r\n", "\n") if crlf else text, encoding, crlf)


class Project:
    def __init__(self, root):
        self.root = Path(root).resolve()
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
        return decode(full.read_bytes())

    def files(self, kinds=TEXT):
        for folder, folders, names in os.walk(self.root):
            folders[:] = sorted(f for f in folders if f not in SKIP)
            for name in sorted(names):
                full = Path(folder) / name
                if (full.suffix.lower() in kinds and not full.is_symlink()
                        and full.stat().st_size <= MAX_BYTES):
                    yield full
