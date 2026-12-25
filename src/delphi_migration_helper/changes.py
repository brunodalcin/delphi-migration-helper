"""Propose edits, apply them as single Git commits, and undo them."""
import difflib
import hashlib
import re
import subprocess

from .project import ToolError

BRANCH = "delphi-migration"
TRAILER = "Migration-Id"


class Changes:
    def __init__(self, project):
        self.project = project
        self.pending = {}

    def git(self, *args, check=True):
        try:
            done = subprocess.run(["git", *args], cwd=self.project.root, capture_output=True,
                                  text=True, encoding="utf-8", errors="replace",
                                  stdin=subprocess.DEVNULL, timeout=60)
        except (FileNotFoundError, subprocess.TimeoutExpired) as error:
            raise ToolError(f"Git could not run: {error}") from None
        if check and done.returncode:
            raise ToolError(f"git {args[0]} failed: {(done.stderr or done.stdout).strip()}")
        return done

    def propose(self, summary, edits):
        summary = " ".join(str(summary).split())
        if not summary or not edits:
            raise ToolError("A summary and at least one edit are required")
        new = {}
        originals = {}
        for edit in edits:
            full = self.project.path(edit["file"])
            if full not in originals:
                originals[full] = (full.read_bytes(), self.project.read(full))
                new[full] = originals[full][1].text
                if "\ufffd" in new[full] or originals[full][1].encode(new[full]) != originals[full][0]:
                    raise ToolError(f"{edit['file']} has bytes that cannot be written back unchanged, so this tool does not "
                                    "change it. Edit the file directly, and keep the other bytes as they are.")
            old = edit["old_text"].replace("\r\n", "\n")
            # A file may have both kinds of line end.
            found = list(re.finditer(r"\r?\n".join(map(re.escape, old.split("\n"))), new[full])) if old else []
            times = len(found)
            if times != 1:
                raise ToolError(f"{edit['file']}: old_text must occur exactly once, "
                                f"but it occurs {times} times")
            fresh = edit["new_text"].replace("\r\n", "\n")
            if "\r\n" in found[0][0]:
                fresh = fresh.replace("\n", "\r\n")
            new[full] = new[full][:found[0].start()] + fresh + new[full][found[0].end():]
        files, diff = {}, []
        for full, (raw, file) in originals.items():
            data = file.encode(new[full])
            if data == raw:
                continue
            files[full] = (raw, data)
            name = self.project.name(full)
            diff += difflib.unified_diff(file.text.splitlines(), new[full].splitlines(),
                                         f"a/{name}", f"b/{name}", lineterm="")
        if not files:
            raise ToolError("These edits change nothing")
        digest = hashlib.sha256(summary.encode())
        for full, (raw, data) in sorted(files.items()):
            for part in (self.project.name(full).encode(), raw, data):
                digest.update(len(part).to_bytes(8, "big") + part)
        key = digest.hexdigest()[:12]
        self.pending[key] = (summary, files, "\n".join(diff))
        return {"proposal": key, "summary": summary, "diff": "\n".join(diff),
                "status": "Nothing was changed yet."}

    def get(self, key):
        if key not in self.pending:
            raise ToolError(f"Unknown proposal {key}. Call propose first.")
        return self.pending[key]

    def check_ready(self, files):
        if self.git("rev-parse", "--verify", "HEAD", check=False).returncode:
            raise ToolError("The project must be a Git repository with at least one commit")
        if self.git("status", "--porcelain", "--untracked-files=no").stdout.strip():
            raise ToolError("There are uncommitted changes. Commit or stash them first.")
        for full, (raw, _) in files.items():
            name = self.project.name(full)
            if full.read_bytes() != raw:
                raise ToolError(f"{name} changed after the proposal. Propose again.")
            if self.git("ls-files", "--error-unmatch", "--", name, check=False).returncode:
                raise ToolError(f"{name} is not tracked by Git, so it could not be undone")

    def apply(self, key):
        summary, files, _ = self.get(key)
        self.check_ready(files)
        here = self.git("branch", "--show-current").stdout.strip()
        if here != BRANCH:
            exists = self.git("rev-parse", "--verify", f"refs/heads/{BRANCH}", check=False).returncode == 0
            if exists and self.git("merge-base", "--is-ancestor", "HEAD", BRANCH, check=False).returncode:
                raise ToolError(f"The branch {BRANCH} already exists and does not have the newest commits of "
                                f"{here or 'the current commit'}. Working there would hide them. Nothing was changed. The user "
                                f"can merge these commits into {BRANCH}, or rename or delete that branch.")
            back = [here] if here else ["--detach", self.git("rev-parse", "HEAD").stdout.strip()]
            self.git("switch", *([BRANCH] if exists else ["-c", BRANCH]))
            try:
                self.check_ready(files)     # an existing branch may hold other contents
            except (ToolError, OSError) as error:
                self.git("switch", *back)
                raise ToolError(f"{error} This is about the branch {BRANCH}, which has other contents than "
                                f"{here or 'the current commit'}. You are still on {here or 'the same commit'}.") from None
        names = [self.project.name(full) for full in files]
        try:
            for full, (_, data) in files.items():
                full.write_bytes(data)
            self.git("commit", "-m", summary, "-m", f"{TRAILER}: {key}", "--", *names)
        except BaseException:
            for full, (raw, _) in files.items():
                full.write_bytes(raw)
            self.git("reset", "-q", "--", *names, check=False)
            if here != BRANCH:
                self.git("switch", *back, check=False)
            raise
        del self.pending[key]
        commit = self.git("rev-parse", "HEAD").stdout.strip()
        return {"change": key, "commit": commit, "branch": BRANCH, "files": names,
                "next": "Compile and test it. If it fails, call undo with this change id."}

    def before(self):
        """Return the commit before the first change this server applied, or None."""
        log = self.git("log", "--format=%H", f"--grep=^{TRAILER}: ", check=False)
        if log.returncode or not log.stdout.strip():
            return None
        parent = self.git("rev-parse", "--verify", log.stdout.split()[-1] + "^", check=False)
        return parent.stdout.strip() if parent.returncode == 0 else None

    def undo(self, key):
        if not re.fullmatch(r"[0-9a-f]{12}", key):
            raise ToolError("Invalid change id")
        if self.git("branch", "--show-current").stdout.strip() != BRANCH:
            raise ToolError(f"Switch to the {BRANCH} branch first")
        if self.git("status", "--porcelain", "--untracked-files=no").stdout.strip():
            raise ToolError("There are uncommitted changes. Commit or stash them first.")
        log = self.git("log", f"--format=%H%x1f%B%x1e").stdout
        commit = None
        for entry in log.split("\x1e"):     # newest first
            sha, _, body = entry.strip().partition("\x1f")
            if re.search(rf"^{TRAILER}: {key}$", body, re.M):
                commit = sha
                break
            if re.search(rf"^{TRAILER}-Undone: {key}$", body, re.M):
                raise ToolError(f"Change {key} was already undone")
        if not commit:
            raise ToolError(f"No change {key} on this branch")
        done = self.git("revert", "--no-commit", commit, check=False)
        if done.returncode:
            self.git("revert", "--abort", check=False)
            raise ToolError("Later changes depend on this one. Undo those first.")
        try:
            self.git("commit", "-m", f"Undo migration change {key}",
                     "-m", f"{TRAILER}-Undone: {key}")
        except ToolError:
            self.git("revert", "--abort", check=False)
            raise
        return {"undone": key, "commit": self.git("rev-parse", "HEAD").stdout.strip()}
