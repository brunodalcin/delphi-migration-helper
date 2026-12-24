"""Judge the screens of a copy of Mercadinho, or check the checks with Free Pascal.

python demo/checks/judge.py create WORK_FOLDER NAME=SOURCE_FOLDER...   write the Delphi projects
python demo/checks/judge.py check WORK_FOLDER [--json FILE]            run what Delphi built
python demo/checks/judge.py logic SOURCE_FOLDER [--old]                units without screens

The Community Edition only builds inside the IDE: open All.groupproj and use Build All Projects.
The files the program must read and write are computed here, not with its own code.
"""
import argparse
import json
import re
import struct
import subprocess
import sys
import tempfile
import uuid
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path[:0] = [str(ROOT / "src"), str(ROOT / "delphi")]
from delphi_migration_helper.compiler import find_fpc, run, without_unicode     # noqa: E402
from generate import PROJECT     # noqa: E402

PRODUCTS = [(1, "Pão francês", "kg", 149000, 80), (2, "Leite integral", "l", 52900, 30),
            (3, "Café Extra – 500g", "pct", 187500, 5), (4, "Água mineral", "un", 25000, 200),
            (5, "Queijo de Minas", "kg", 99900, 4), (6, "Pão de açúcar", "un", 75000, 40)]
SCENARIOS = ("login login-wrong list sort-name sort-price search search-long menu edit new "
             "numbers sale").split()


def products(rows):
    return b"".join(struct.pack("<i30s4sqi", code, name.encode("cp1252")[:29],
                                unit.encode("cp1252")[:3], price, stock)
                    for code, name, unit, price, stock in rows)


def password(text):
    value = 5381
    for byte in text.encode("cp1252")[:20].ljust(20, b"\0"):
        value = ((value << 5 | value >> 27) & 0xFFFFFFFF) ^ byte
    return value


def users():
    return b"".join(struct.pack("<B15sI", len(login.encode("cp1252")), login.encode("cp1252"),
                                password("maçã2004")) for login in ("maria", "josé"))


def receipt():
    lines = [f"{'MERCADINHO DA PRAÇA':40}", "-" * 40, f"{'Pão francês':25}{10:5}{'149,00':>10}",
             f"{'Café Extra – 500g':25}{2:5}{'37,50':>10}", "-" * 40, f"{'TOTAL':25}{'186,50':>15}"]
    text = "".join(line + "\r\n" for line in lines).encode("cp1252")
    return b"\x1b@" + struct.pack("<H", len(text)) + text + bytes([sum(text) % 256])


def changed(**stock):
    return [(c, n, u, p, stock.get(f"p{c}", s)) for c, n, u, p, s in PRODUCTS]


EXPECTED = {
    "edit": {"Produtos.dat": products([*PRODUCTS[:5], (6, "Pão de queijo", "un", 82500, 40)])},
    "new": {"Produtos.dat": products(
        [*PRODUCTS, (7, "Biscoito de coco com açúcar e canela", "caixa", 31000, 12)])},
    "sale": {"Produtos.dat": products(changed(p1=70, p3=3)), "Cupom.prn": receipt()}}


def prepare(folder):
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.iterdir():
        old.unlink()
    prepare_files(folder)


def prepare_files(folder):
    (folder / "Produtos.dat").write_bytes(products(PRODUCTS))
    (folder / "Usuarios.dat").write_bytes(users())


def wrong_file(folder, files):
    for name, wanted in files.items():
        file = folder / name
        got = file.read_bytes() if file.exists() else b""
        if got != wanted:
            at = next((i for i, (a, b) in enumerate(zip(got, wanted)) if a != b),
                      min(len(got), len(wanted)))
            return f"{name}: {len(got)} bytes, expected {len(wanted)}, first difference at {at}"


def scenario(exe, name, folder):
    prepare(folder)
    try:
        code = subprocess.run([str(exe), name, str(folder)], timeout=60).returncode
    except subprocess.TimeoutExpired:
        return "no answer in 60 seconds"
    result = folder / "result.txt"
    if not result.exists():
        return f"the program stopped with code {code & 0xFFFFFFFF:#x}"
    text = result.read_text("utf-8-sig").strip()
    if text != "pass":
        return text
    return wrong_file(folder, EXPECTED.get(name, {"Produtos.dat": products(PRODUCTS)})) or "pass"


def write_project(work, project, platform, text, source):
    text = text.replace("program Mercadinho;", f"program {project};")
    (work / f"{project}.dpr").write_bytes(text.encode("cp1252"))
    guid = str(uuid.uuid5(uuid.NAMESPACE_URL, f"mercadinho/{project}")).upper()
    xml = (PROJECT.replace("@GUID@", guid).replace("@NAME@", project)
           .replace("'$(Platform)'==''\">Win32<", f"'$(Platform)'==''\">{platform}<")
           .replace("<AppType>Console", "<AppType>Application")
           .replace("<FrameworkType>None", "<FrameworkType>VCL")
           .replace("<DCC_ConsoleTarget>true</DCC_ConsoleTarget>",
                    f"<DCC_UnitSearchPath>{source};$(DCC_UnitSearchPath)</DCC_UnitSearchPath>")
           .replace("System;Winapi;System.Win;", "Vcl;Vcl.Imaging;System;Winapi;System.Win;"))
    (work / f"{project}.dproj").write_text(xml, encoding="utf-8")


def create(work, copies):
    work.mkdir(parents=True, exist_ok=True)
    names, sources = [], {}
    for copy in copies:
        name, source = copy.split("=", 1)
        sources[name] = str(Path(source).resolve())
        app = (Path(source) / "Mercadinho.dpr").read_bytes().decode("cp1252")
        app = re.sub(r"in '(\w+\.pas)'", lambda m: f"in '{sources[name]}\\{m[1]}'", app)
        test = (f"program Mercadinho;\n\nuses\n  Vcl.Forms,\n  ScreenTest in "
                f"'{HERE / 'ScreenTest.pas'}';\n\nbegin\n  RunScenario;\nend.\n")
        for prefix, text in (("", test), ("App", app)):
            for platform in ("Win32", "Win64"):
                project = f"{prefix}{name}{platform[3:]}"
                names.append(project)
                write_project(work, project, platform, text, sources[name])
    (work / "sources.json").write_text(json.dumps(sources, indent=1))
    # The IDE opens the group empty unless it is laid out like its own files.
    kinds = (("", ""), (":Clean", ' Targets="Clean"'), (":Make", ' Targets="Make"'))
    items = "".join(f'        <Projects Include="{n}.dproj">\n            <Dependencies/>\n'
                    "        </Projects>\n" for n in names)
    targets = "".join(f'    <Target Name="{n}{kind}">\n        <MSBuild Projects="{n}.dproj"'
                      f"{action}/>\n    </Target>\n" for n in names for kind, action in kinds)
    targets += "".join(f'    <Target Name="{label}">\n        <CallTarget Targets="'
                       f"{';'.join(n + kind for n in names)}\"/>\n    </Target>\n"
                       for label, kind in (("Build", ""), ("Clean", ":Clean"), ("Make", ":Make")))
    guid = str(uuid.uuid5(uuid.NAMESPACE_URL, "mercadinho/all")).upper()
    (work / "All.groupproj").write_text(
        '<Project xmlns="http://schemas.microsoft.com/developer/msbuild/2003">\n'
        f"    <PropertyGroup>\n        <ProjectGuid>{{{guid}}}</ProjectGuid>\n    </PropertyGroup>\n"
        f"    <ItemGroup>\n{items}    </ItemGroup>\n    <ProjectExtensions>\n"
        "        <Borland.Personality>Default.Personality.12</Borland.Personality>\n"
        "        <Borland.ProjectType/>\n        <BorlandProject>\n"
        "            <Default.Personality/>\n        </BorlandProject>\n    </ProjectExtensions>\n"
        f'{targets}    <Import Project="$(BDS)\\Bin\\CodeGear.Group.Targets" '
        "Condition=\"Exists('$(BDS)\\Bin\\CodeGear.Group.Targets')\"/>\n</Project>\n",
        encoding="utf-8-sig", newline="\r\n")
    print("open in Delphi:", work / "All.groupproj")


def check(work):
    results = {}
    sources = json.loads((work / "sources.json").read_text())
    for project in sorted(p.stem for p in work.glob("*.dproj")):
        if project.startswith("App"):
            continue        # the program itself, to be used by hand
        exe = next(iter(work.glob(f"out/{project}/*/{project}.exe")), None)
        source = Path(sources[project[:-2]])
        off = without_unicode({f: f.read_text("latin-1") for f in source.glob("*.pas")})
        if not exe or off:
            results[project] = "Unicode strings are turned off" if off else "not built"
            print(f"{project}: {results[project]}")
            continue
        with ThreadPoolExecutor(4) as pool:
            found = pool.map(lambda n: scenario(exe, n, work / "runs" / project / n), SCENARIOS)
            results[project] = dict(zip(SCENARIOS, found))
        good = sum(r == "pass" for r in results[project].values())
        print(f"{project}: {good}/{len(SCENARIOS)}")
        for name, state in results[project].items():
            if state != "pass":
                print(f"   {name}: {ascii(state)}")
    return results


def logic(source, old):
    """The units without screens, as Delphi 7 (--old) or as Delphi 13 would build them."""
    jobs = [("i386", "win32")] if old else [("i386", "win32"), ("x86_64", "win64")]
    bad = 0
    for cpu, target in jobs:
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
            base = Path(temp).resolve()
            code, output = run([find_fpc(), f"-P{cpu}", f"-T{target}",
                                f"-M{'delphi' if old else 'delphiunicode'}", "-l-", "-ve",
                                "-Fccp1252", f"-FE{base}", f"-FU{base}", f"-Fu{source}",
                                str(HERE / "LogicTest.dpr")], base, 120)
            data = base / "data"
            prepare(data)
            if not code:
                code, output = run([str(base / "LogicTest.exe"), str(data)], base, 40)
            state = f"exit {code}: {output[-300:]}" if code else wrong_file(
                data, {"Copia.dat": products(PRODUCTS), "Cupom.prn": receipt()}) or "pass"
            print(f"{target}: {state}")
            bad += state != "pass"
    return bad


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("action", choices=["create", "check", "logic"])
    parser.add_argument("folder", type=Path)
    parser.add_argument("copies", nargs="*", metavar="NAME=SOURCE_FOLDER")
    parser.add_argument("--old", action="store_true")
    parser.add_argument("--json", type=Path)
    args = parser.parse_args()
    if args.action == "create":
        create(args.folder.resolve(), args.copies)
    elif args.action == "logic":
        sys.exit(logic(args.folder.resolve(), args.old))
    else:
        found = check(args.folder.resolve())
        if args.json:
            args.json.write_text(json.dumps(found, indent=1, ensure_ascii=False) + "\n",
                                 encoding="utf-8", newline="\n")
