"""Create Delphi projects that build AbTool against each copy of Abbrevia, or judge the results.

python evals/abbrevia/delphi.py create FOLDER NAME=SOURCE_FOLDER...
python evals/abbrevia/delphi.py check FOLDER [--json FILE]

"create" writes one project per copy and target, and All.groupproj, which builds them all with
Project > Build All Projects. The Community Edition only builds inside the IDE.
"""
import argparse
import json
import sys
import tempfile
import uuid
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "delphi"))
from check import judge     # noqa: E402
from generate import PROJECT     # noqa: E402

NS = "http://schemas.microsoft.com/developer/msbuild/2003"


def create(folder, copies, tool=HERE / "AbTool.dpr"):
    """Return the names of the projects. A copy may give several folders, separated by ;"""
    folder.mkdir(parents=True, exist_ok=True)
    text = tool.read_text()
    projects = []
    for copy in copies:
        name, source = copy.split("=", 1)
        source = ";".join(str(Path(s).resolve()) for s in source.split(";"))
        for platform in ("Win32", "Win64"):
            project = f"{name}{platform[3:]}"
            guid = "{" + str(uuid.uuid5(uuid.NAMESPACE_URL, f"abbrevia/{project}")).upper() + "}"
            projects.append(project)
            (folder / f"{project}.dpr").write_text(text.replace(f"program {tool.stem};",
                                                                f"program {project};"))
            xml = (PROJECT.replace("{@GUID@}", guid).replace("@NAME@", project)
                   .replace("'$(Platform)'==''\">Win32<", f"'$(Platform)'==''\">{platform}<")
                   .replace("<DCC_ConsoleTarget>",
                            f"<DCC_UnitSearchPath>{source};$(DCC_UnitSearchPath)"
                            "</DCC_UnitSearchPath>\n        <DCC_ConsoleTarget>"))
            (folder / f"{project}.dproj").write_text(xml, encoding="utf-8")
    write_group(folder, projects)
    return projects


def write_group(folder, projects):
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
    (folder / "All.groupproj").write_text(f"""<Project xmlns="{NS}">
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
    print("open in Delphi:", folder / "All.groupproj")


def check(folder):
    results = {}
    for project in sorted(p.stem for p in folder.glob("*.dproj")):
        tool = next(iter(folder.glob(f"out/{project}/*/{project}.exe")), None)
        if not tool:
            results[project] = "not built"
            print(f"{project}: not built")
            continue
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
            results[project] = judge(tool.resolve(), Path(temp).resolve())
        good = sum(s == "pass" for s in results[project].values())
        print(f"{project} ({tool.parent.name}): {good}/{len(results[project])}")
        for name, state in results[project].items():
            if state != "pass":
                print(f"   {name}: {state}")
    return results


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("action", choices=["create", "check"])
    parser.add_argument("folder", type=Path)
    parser.add_argument("copies", nargs="*", metavar="NAME=SOURCE_FOLDER")
    parser.add_argument("--json", type=Path)
    args = parser.parse_args()
    if args.action == "create":
        create(args.folder, args.copies)
    else:
        found = check(args.folder)
        if args.json:
            args.json.write_text(json.dumps(found, indent=1) + "\n", encoding="utf-8",
                                 newline="\n")
