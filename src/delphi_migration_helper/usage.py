"""Find where the routines of a unit are used: in code, in form events and inside strings."""
import bisect
import re

from .analyzer import blank, used_units
from .project import decode

HEADING = re.compile(r"\b(?:function|procedure|constructor|destructor)\s+(\w+(?:\.\w+)*)", re.I)
SHOWN = 3       # places listed for each routine and kind in the report of a whole unit
SHOWN_ROUTINES = 40     # a unit of a large library may declare hundreds
SHOWN_ONE = 200
NOTE = ("Matched by name, so another routine with the same name may be included. "
        "'more' counts places that are not listed; give the routine's name to see them. A routine "
        "with no use found is not proven dead: it may be an override, a message handler, or be "
        "called by code outside this project.")


def declared_routines(text):
    """Names of the functions and procedures other units can see, in order."""
    code = blank(text)
    visible = re.split(r"\bimplementation\b", code, maxsplit=1, flags=re.I)[0]
    names = re.findall(r"\b(?:function|procedure)\s+(\w+)\s*[(;:]", visible, re.I)
    return list({n.lower(): n for n in reversed(names)}.values())[::-1]


def code_uses(text, wanted):
    """Yield (name, line, kind, routine around it)."""
    code = blank(text)
    body = re.search(r"\bimplementation\b", code, re.I)
    heads = list(HEADING.finditer(code))
    declared = {m.end(1) for m in heads}
    inside = [m for m in heads if not body or m.start() > body.start()]
    starts = [m.start() for m in inside]

    def place(position):
        index = bisect.bisect_right(starts, position) - 1
        return code.count("\n", 0, position) + 1, inside[index][1] if index >= 0 else ""

    for match in re.finditer(r"\w+", code):
        if match[0].lower() in wanted and match.end() not in declared:
            line, routine = place(match.start())
            yield match[0].lower(), line, "code", routine
    for match in re.finditer(r"'(\w+)'", text):
        # Comments are blank in code, so a quote there means a real string.
        if match[1].lower() in wanted and code[match.start()] == "'":
            line, routine = place(match.start())
            yield match[1].lower(), line, "string", routine


def form_uses(text, wanted):
    """Yield (name, line, component and event) for each event wired in a form."""
    component = ""
    for number, line in enumerate(text.split("\n"), 1):
        start = re.match(r"\s*(?:object|inherited|inline)\s+(\w+)", line, re.I)
        if start:
            component = start[1]
        event = re.match(r"\s*(On\w+(?:\.\w+)*)\s*=\s*(\w+)\s*$", line)
        if event and event[2].lower() in wanted:
            yield event[2].lower(), number, f"{component}.{event[1]}"


def find_uses(project, full, texts, routine=None):
    names = [routine] if routine else declared_routines(texts[full])
    wanted = {n.lower() for n in names}
    limit = SHOWN_ONE if routine else SHOWN
    places = {n.lower(): {"code": [], "string": [], "form": []} for n in names}
    unit = full.stem.lower()
    for file, text in texts.items():
        near = (routine or file == full or file.suffix.lower() == ".inc"
                or unit in {u.lower().split(".")[-1] for u in used_units(text)})
        for name, line, kind, around in code_uses(text, wanted):
            if near or kind == "string":
                places[name][kind].append(f"{project.name(file)}:{line}"
                                          + (f" in {around}" if around else ""))
    unreadable = []
    for form in project.files({".dfm"}):
        data = form.read_bytes()
        own = form.stem.lower() == unit
        if data[:1] == b"\xff" or data[:4] == b"TPF0":
            unreadable.append(project.name(form))
            continue
        text = decode(data, project.ansi).text
        # An unrelated form may have its own handler with the same name, such as FormCreate.
        if own or routine or re.match(r"\s*inherited\b", text, re.I):
            for name, line, event in form_uses(text, wanted):
                places[name]["form"].append(f"{project.name(form)}:{line} {event}")
    uses, unused = {}, []
    for name in names:
        found = {kind: p for kind, p in places[name.lower()].items() if p}
        if not found:
            unused.append(name)
            continue
        uses[name] = {kind: p[:limit] for kind, p in found.items()}
        hidden = sum(max(0, len(p) - limit) for p in found.values())
        if hidden:
            uses[name]["more"] = hidden
    result = {"uses": uses, "no_use_found": unused, "uses_note": NOTE}
    if len(uses) > SHOWN_ROUTINES or len(unused) > SHOWN_ROUTINES:
        # Those used by other units matter most when a routine changes.
        others = lambda name: sum(not place.startswith(project.name(full) + ":")
                                  for kind in uses[name] if kind != "more" for place in uses[name][kind])
        keep = sorted(uses, key=others, reverse=True)[:SHOWN_ROUTINES]
        result["routines_not_listed"] = len(uses) - len(keep) + max(0, len(unused) - SHOWN_ROUTINES)
        result["uses"] = {name: uses[name] for name in uses if name in keep}
        result["no_use_found"] = unused[:SHOWN_ROUTINES]
    if unreadable:
        result["binary_forms_not_read"] = unreadable
    return result
