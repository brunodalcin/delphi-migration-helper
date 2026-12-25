"""Build in the installed Delphi and return what it says.

The Community Edition has no command line compiler, but its IDE builds what it is given with -b. So this opens the
IDE, answers the questions that may stop it, reads its messages and closes it. A Delphi that was already open is left
alone. Everything is written in a temporary folder and not in the project.
"""
import contextlib
import ctypes
import functools
import html
import re
import shutil
import subprocess
import tempfile
import time
import uuid
from ctypes import wintypes
from pathlib import Path

from . import analyzer
from .project import ToolError

PLATFORMS = {"win32": "Win32", "win64": "Win64"}
NAMESPACES = ("System;System.Win;Winapi;Vcl;Vcl.Imaging;Vcl.Samples;Vcl.Shell;Data;Data.Win;Datasnap;Datasnap.Win;"
              "Bde;Soap;Xml;Xml.Win;Web;Web.Win")
FAILURE = re.compile(r"\[\w+ (?:Fatal )?Error\].*|^.*\bFatal:.*|^.*\berror MSB.*", re.M)
MESSAGE = re.compile(r"\[\w+ ((?:Fatal )?Error|Warning)\] (.+?)\((\d+)\): (\w\d+) (.*)")
# Strings that change type or lose letters, and pointers that lose bits. These come first in the list.
STRINGS = {"W1044", "W1050", "W1057", "W1058", "W1059", "W1060", "W1062", "W1068", "W1071", "W1072"}
MAX_MESSAGES = 30
MINUTES = 10
RUN_SECONDS = 60
BM_CLICK = 0xF5
BUILT = ("Delphi built it. This shows that the code compiles, not that it works: wrong text, sizes and file formats "
         "give no message. Read warnings and risks_left, and build a console test program with run true.")
RAN = "Delphi built it and the programs ended with exit code 0. Only what these programs check was tested."
FAILED = "Delphi built it, but a program did not end with exit code 0. Read its output, correct the code and build again."
REFUSED = ("Delphi refused this code. The first message is usually the cause and the next ones may follow from it. "
           "Correct it, look for the same mistake in other places, and build again.")

PROJECT = """<Project xmlns="http://schemas.microsoft.com/developer/msbuild/2003">
    <PropertyGroup>
        <ProjectGuid>{@GUID@}</ProjectGuid>
        <ProjectVersion>20.1</ProjectVersion>
        <FrameworkType>None</FrameworkType>
        <Base>True</Base>
        <Config Condition="'$(Config)'==''">Debug</Config>
        <Platform Condition="'$(Platform)'==''">Win32</Platform>
        <TargetedPlatforms>3</TargetedPlatforms>
        <AppType>Console</AppType>
        <MainSource>@NAME@.dpr</MainSource>
    </PropertyGroup>
    <PropertyGroup Condition="'$(Config)'=='Base' or '$(Base)'!=''">
        <Base>true</Base>
    </PropertyGroup>
    <PropertyGroup Condition="'$(Config)'=='Debug' or '$(Cfg_1)'!=''">
        <Cfg_1>true</Cfg_1>
        <CfgParent>Base</CfgParent>
        <Base>true</Base>
    </PropertyGroup>
    <PropertyGroup Condition="'$(Base)'!=''">
        <DCC_DcuOutput>.\\out\\@NAME@\\$(Platform)</DCC_DcuOutput>
        <DCC_ExeOutput>.\\out\\@NAME@\\$(Platform)</DCC_ExeOutput>
        <DCC_Namespace>System;Winapi;System.Win;$(DCC_Namespace)</DCC_Namespace>
        <DCC_ConsoleTarget>true</DCC_ConsoleTarget>
        <SanitizedProjectName>@NAME@</SanitizedProjectName>
    </PropertyGroup>
    <PropertyGroup Condition="'$(Cfg_1)'!=''">
        <DCC_Define>DEBUG;$(DCC_Define)</DCC_Define>
        <DCC_Optimize>false</DCC_Optimize>
        <DCC_DebugInformation>2</DCC_DebugInformation>
    </PropertyGroup>
    <ItemGroup>
        <DelphiCompile Include="$(MainSource)">
            <MainSource>MainSource</MainSource>
        </DelphiCompile>
        <BuildConfiguration Include="Base">
            <Key>Base</Key>
        </BuildConfiguration>
        <BuildConfiguration Include="Debug">
            <Key>Cfg_1</Key>
            <CfgParent>Base</CfgParent>
        </BuildConfiguration>
    </ItemGroup>
    <ProjectExtensions>
        <Borland.Personality>Delphi.Personality.12</Borland.Personality>
        <Borland.ProjectType>Application</Borland.ProjectType>
        <BorlandProject>
            <Delphi.Personality>
                <Source>
                    <Source Name="MainSource">@NAME@.dpr</Source>
                </Source>
            </Delphi.Personality>
            <Platforms>
                <Platform value="Win32">True</Platform>
                <Platform value="Win64">True</Platform>
            </Platforms>
        </BorlandProject>
        <ProjectFileVersion>12</ProjectFileVersion>
    </ProjectExtensions>
    <Import Project="$(BDS)\\Bin\\CodeGear.Delphi.Targets" Condition="Exists('$(BDS)\\Bin\\CodeGear.Delphi.Targets')"/>
</Project>
"""



def find_ide(explicit=None):
    if explicit == "off":
        raise ToolError("Building in Delphi is turned off for this server (--delphi off).")
    if explicit:
        if Path(explicit).is_file():
            return Path(explicit)
        raise ToolError(f"Delphi not found: {explicit}")
    found = sorted(Path("C:/Program Files (x86)/Embarcadero/Studio").glob("*/bin/bds.exe"),
                   key=lambda p: float(p.parts[-3]))
    if not found:
        raise ToolError("Delphi not found. Start the server with --delphi PATH_OF_BDS.EXE, or build in Delphi by "
                        "hand and give its messages to the model.")
    return found[-1]


def write_group(folder, projects, name="All.groupproj"):
    # The IDE opens the group empty unless it is laid out like its own files.
    items = "".join(f"""        <Projects Include="{p}.dproj">
            <Dependencies/>
        </Projects>
""" for p in projects)
    targets = "".join(f"""    <Target Name="{p}{suffix}">
        <MSBuild Projects="{p}.dproj"{action}/>
    </Target>
""" for p in projects for suffix, action in (
        ("", ""), (":Clean", ' Targets="Clean"'), (":Make", ' Targets="Make"')))
    calls = "".join(f"""    <Target Name="{name}">
        <CallTarget Targets="{';'.join(p + suffix for p in projects)}"/>
    </Target>
""" for name, suffix in (("Build", ""), ("Clean", ":Clean"), ("Make", ":Make")))
    (folder / name).write_text(f"""<Project xmlns="http://schemas.microsoft.com/developer/msbuild/2003">
    <PropertyGroup>
        <ProjectGuid>{{{str(uuid.uuid5(uuid.NAMESPACE_URL, "abbrevia/all")).upper()}}}</ProjectGuid>
    </PropertyGroup>
    <ItemGroup>
{items}    </ItemGroup>
    <ProjectExtensions>
        <Borland.Personality>Default.Personality.12</Borland.Personality>
        <Borland.ProjectType/>
        <BorlandProject>
            <Default.Personality/>
        </BorlandProject>
    </ProjectExtensions>
{targets}{calls}    <Import Project="$(BDS)\\Bin\\CodeGear.Group.Targets" Condition="Exists('$(BDS)\\Bin\\CodeGear.Group.Targets')"/>
</Project>
""", encoding="utf-8-sig", newline="\r\n")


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


@contextlib.contextmanager
def one_at_a_time(seconds):
    """Wait until no other server is building, because two sessions of the IDE may write the same settings.

    Windows releases the lock when its owner ends, also when it crashes.
    """
    import msvcrt
    with (Path(tempfile.gettempdir()) / "delphi-migration-helper.lock").open("a+b") as file:
        end = time.time() + seconds
        while True:
            try:
                file.seek(0)
                msvcrt.locking(file.fileno(), msvcrt.LK_NBLCK, 1)
                break
            except OSError:
                if time.time() > end:
                    raise ToolError("Another migration has been using Delphi for a long time. Try again later.") from None
                time.sleep(0.5)
        try:
            yield
        finally:
            file.seek(0)
            msvcrt.locking(file.fileno(), msvcrt.LK_UNLCK, 1)


def run_ide_alone(ide, group, seconds):
    with one_at_a_time(3 * MINUTES * 60):
        return run_ide(ide, group, seconds)


def run_ide(ide, group, seconds):
    """Build one group and return the log of the IDE."""
    log = group.with_suffix(".err")
    log.unlink(missing_ok=True)
    # Nothing of the IDE may reach stdout, which belongs to the protocol of the server.
    quiet = subprocess.DEVNULL
    # Minimized and without the focus, so that it does not get in the way of the user.
    window = subprocess.STARTUPINFO(dwFlags=subprocess.STARTF_USESHOWWINDOW, wShowWindow=7)
    process = subprocess.Popen([str(ide), "-pDelphi", "-ns", "-b", str(group)], stdin=quiet, stdout=quiet,
                               stderr=quiet, startupinfo=window)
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
    raise ToolError(f"Delphi left no messages in {seconds:.0f} seconds. Open it once by hand: a question, such as one "
                    "about the licence, may be waiting. Only a Delphi in English is understood.")


def build_group(folder, seconds, ide):
    """Build All.groupproj of a folder. Return {project: (was it built, log)}.

    The IDE stops at the first project that fails, so the rest is built again without it.
    ide(group, seconds) builds one group and returns the log.
    """
    folder = folder.resolve()
    wanted = re.findall(r'<Projects Include="([^"]+)\.dproj"', (folder / "All.groupproj").read_text("utf-8-sig"))
    programs = lambda name: [p for p in folder.glob(f"out/{name}/*/{name}.*") if p.suffix.lower() in (".exe", ".dll")]
    left, results, end = list(wanted), {}, time.time() + seconds
    for name in wanted:     # an old program must not pass for a new one
        for old in programs(name):
            old.unlink()
    group = folder / "Unattended.groupproj"
    try:
        while left:
            write_group(folder, left, group.name)
            log = ide(group, max(1, end - time.time()))
            started = re.findall(r"^Building (.+)\.dproj \(", log, re.M)
            built = [n for n in left if programs(n)]
            failed = [n for n in started if n in left and n not in built]
            if not failed and len(built) < len(left):
                raise ToolError(f"Delphi stopped without saying why:\n{log[-1500:]}")
            results |= {n: (n in built, log) for n in built + failed}
            left = [n for n in left if n not in results]
    finally:
        for file in (group, group.with_suffix(".err")):
            file.unlink(missing_ok=True)
    return {n: results[n] for n in wanted}


def failures(log):
    return [m.strip() for m in dict.fromkeys(FAILURE.findall(log))] or [log[-1500:]]


def settings(program):
    """Read the search paths and defines that a newer project file already has, but none of its commands."""
    file = program.with_suffix(".dproj")
    text = file.read_bytes().decode("utf-8-sig", "replace") if file.is_file() else ""

    def values(name):
        found = [v.strip() for block in re.findall(rf"<{name}>([^<]*)</{name}>", text)
                 for v in html.unescape(block).split(";")]
        return [v for v in dict.fromkeys(found) if v and not v.startswith("$(DCC_")
                and "$" not in re.sub(r"\$\(\w+\)", "", v)]
    paths = [p if p.startswith("$") else str((program.parent / p).resolve())
             for p in values("DCC_UnitSearchPath") + values("DCC_IncludePath")]
    return paths, values("DCC_Define"), values("DCC_Namespace")


def quoted(path):
    return "'" + str(path).replace("'", "''") + "'"


def absolute(text, base):
    """Make the paths inside a program file work from another folder."""
    def unit(match):
        return match[1] + quoted((base / match[2].replace("''", "'")).resolve())

    def directive(match):
        full = base / match[2].strip()
        return f"{match[1]}{quoted(full.resolve())}}}" if full.is_file() else match[0]
    text = re.sub(r"(?i)(\bin\s+)'((?:[^'\n]|'')+)'", unit, text)
    return re.sub(r"(?i)(\{\$(?:R|RESOURCE|I|INCLUDE|L|LINK)\s+)'?([^'}*\n]+)'?\s*\}", directive, text)


def write_project(project, folder, name, program, units, target):
    """Write one Delphi project in the folder: for a program, or for units that are only compiled together."""
    base = program.parent if program else units[0].parent
    paths, defines, namespaces = settings(program) if program else ([], [], [])
    if program:
        # The IDE wants the name of the program to be the name of its file.
        text = re.sub(r"(?im)^(\s*(?:program|library)\s+)[\w.]+", rf"\g<1>{name}", absolute(
            project.read(program).text, base), count=1)
        if program.with_suffix(".res").is_file():
            shutil.copy(program.with_suffix(".res"), folder / f"{name}.res")
    else:
        uses = ",\n".join(f"  {u.stem} in {quoted(u)}" for u in units)
        text = f"program {name};\nuses\n{uses};\nbegin\nend.\n"
    (folder / f"{name}.dpr").write_text(text, encoding="utf-8-sig", newline="\r\n")
    own = sorted({str(f.parent) for f in project.files({".pas", ".inc", ".dfm"})})
    search = html.escape(";".join(dict.fromkeys([str(base), *paths, *own])))
    spaces = ";".join(dict.fromkeys([*NAMESPACES.split(";"), *namespaces]))
    xml = (PROJECT.replace("@GUID@", str(uuid.uuid4()).upper()).replace("@NAME@", name)
           .replace("'$(Platform)'==''\">Win32<", f"'$(Platform)'==''\">{PLATFORMS[target]}<")
           .replace("<DCC_Namespace>System;Winapi;System.Win;", f"<DCC_Namespace>{html.escape(spaces)};")
           .replace("<DCC_Define>DEBUG;", f"<DCC_Define>{html.escape(';'.join(dict.fromkeys(['DEBUG', *defines])))};")
           .replace("<DCC_ConsoleTarget>true</DCC_ConsoleTarget>", "".join(
               f"<{key}>{search};$({key})</{key}>" for key in
               ("DCC_UnitSearchPath", "DCC_IncludePath", "DCC_ResourcePath"))))
    (folder / f"{name}.dproj").write_text(xml, encoding="utf-8")


def read_messages(project, log, sources):
    """Return the errors and warnings of a log, each with its file in the project and the line it is about.

    Some errors, such as a missing resource or one of the linker, have no line. They keep only their message.
    """
    by_name = {}
    for full in project.files({".pas", ".dpr", ".inc"}):
        by_name.setdefault(full.name.lower(), []).append(full)
    by_name |= {name: [full] for name, full in sources.items()}
    texts, errors, warnings = {}, [], []
    for text in dict.fromkeys(log.splitlines()):
        found = MESSAGE.search(text)
        if not found:
            if FAILURE.search(text):
                errors.append({"message": text.strip()})
            continue
        kind, file, line, code, words = found.groups()
        name = re.split(r"[\\/]", file)[-1]
        places, row = by_name.get(name.lower(), []), {"file": name, "line": int(line), "message": f"{code} {words}"}
        if len(places) == 1:
            full = places[0]
            row["file"] = project.name(full)
            if full not in texts:
                texts[full] = project.read(full).text.split("\n")
            if 0 < int(line) <= len(texts[full]):
                row["code"] = texts[full][int(line) - 1].strip()[:200]
        if kind != "Warning":
            errors.append(row)
        elif places:        # not those of Delphi itself or of installed libraries
            warnings.append(row)
    return errors, warnings


def execute(program):
    """Run a console program that was just built, away from the project, as the tool test does."""
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as empty:
        try:
            done = subprocess.run([str(program)], cwd=empty, capture_output=True, text=True, errors="replace",
                                  stdin=subprocess.DEVNULL, timeout=RUN_SECONDS)
        except subprocess.TimeoutExpired:
            return {"status": "failed", "output": f"stopped after {RUN_SECONDS} seconds"}
        except OSError as error:
            return {"status": "failed", "output": str(error)}
    # A crash of Windows itself, such as 0xC0000005, has a code but no text.
    code = done.returncode & 0xFFFFFFFF
    text = (done.stdout + done.stderr).strip()[-3000:]
    return {"status": "failed" if code else "passed", "exit_code": hex(code) if code > 0xFFFF else code, "output": text}


def build(project, files, target="both", ide=None, seconds=MINUTES * 60, run=False):
    """Build programs, and units together in an empty program. Programs are only run when that is asked for."""
    if not files:
        raise ToolError("Give at least one .dpr program or .pas unit")
    if target not in (*PLATFORMS, "both"):
        raise ToolError(f"target must be {', '.join(PLATFORMS)} or both")
    given = list(dict.fromkeys(project.find(f, {".pas", ".dpr"}) for f in files))
    if len({f.stem.lower() for f in given}) < len(given):
        raise ToolError("Two of these files have the same name. Build them in separate calls.")
    units = [f for f in given if f.suffix.lower() == ".pas"]
    if run:
        for file in given:
            if file not in units and not re.search(r"\{\$APPTYPE\s+CONSOLE\}", project.read(file).text, re.I):
                raise ToolError(f"{project.name(file)} has no {{$APPTYPE CONSOLE}}. Only console programs are run here, "
                                "because nobody can answer a window. Build it with run false.")
        if len(units) == len(given):
            raise ToolError("run needs a console program: give a .dpr that uses these units and checks them")
    if not callable(ide):
        ide = functools.partial(run_ide_alone, find_ide(ide))
    programs = {f.stem: (f, [f]) for f in given if f not in units}
    if units:
        programs["UnitsOnly"] = (None, units)
    targets = list(PLATFORMS) if target == "both" else [target]
    jobs = {name if t == targets[0] else f"{name}_64": (t, *job) for t in targets for name, job in programs.items()}
    results, warnings = [], []
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        folder = Path(temp).resolve()
        for name, (platform, program, found) in jobs.items():
            write_project(project, folder, name, program, found, platform)
        write_group(folder, list(jobs))
        logs = build_group(folder, seconds, ide)
        for name, (platform, program, found) in jobs.items():
            good, log = logs[name]
            errors, noticed = read_messages(project, log, {f"{n}.dpr".lower(): j[1] for n, j in jobs.items() if j[1]})
            result = {"files": [project.name(f) for f in found], "target": platform,
                      "status": "built" if good else "refused"}
            if not good:
                result["errors"] = errors[:MAX_MESSAGES] or failures(log)[:MAX_MESSAGES]
            elif run and program:
                result |= execute(next(folder.glob(f"out/{name}/*/{name}.exe")))
            results.append(result)
            warnings += [w for w in noticed if w not in warnings]
    near = tuple({project.name(f.parent) for f in given} - {"."})
    warnings.sort(key=lambda w: (w["message"].split()[0] not in STRINGS, bool(near) and not w["file"].startswith(near)))
    states = {r["status"] for r in results}
    verdict = ("refused" if "refused" in states else "failed" if "failed" in states else
               "passed" if run else "built")
    answer = {"verdict": verdict, "results": results, "warnings": warnings[:MAX_MESSAGES],
              "note": {"refused": REFUSED, "failed": FAILED, "passed": RAN, "built": BUILT}[verdict]}
    if len(warnings) > MAX_MESSAGES:
        answer["warnings_not_listed"] = len(warnings) - MAX_MESSAGES
    if verdict != "refused":        # first what Delphi says, then what it does not say
        answer["risks_left"] = analyzer.risks_left(project, given)[0]
    return answer
