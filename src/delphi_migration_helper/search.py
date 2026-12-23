"""Keyword search (BM25) over the documents and code of a project."""
import math
import re
import unicodedata
from collections import Counter

STOP = set("a o e as os de da do das dos em no na nos nas um uma por para com que se ou ao "
           "the of to in is and or for begin end var".split())
CHUNK = 30


def tokens(text):
    text = re.sub(r"(?<=[a-z])(?=[A-Z])", " ", text)
    plain = unicodedata.normalize("NFD", text.lower())
    plain = "".join(c for c in plain if not unicodedata.combining(c))
    return [w[:6] for w in re.findall(r"[a-z0-9]+", plain) if w not in STOP and len(w) > 1]


def search(project, query, limit=8):
    words = set(tokens(query))
    chunks = []
    for full in project.files():
        lines = project.read(full).text.split("\n")
        for start in range(0, len(lines), CHUNK):
            body = "\n".join(lines[start:start + CHUNK])
            count = Counter(tokens(full.stem + " " + body))
            if count:
                chunks.append((project.name(full), start + 1, body, count, sum(count.values())))
    if not chunks or not words:
        return []
    mean = sum(c[4] for c in chunks) / len(chunks)
    seen = Counter(w for c in chunks for w in words if w in c[3])
    scored = []
    for name, line, body, count, size in chunks:
        score = 0.0
        for w in words & count.keys():
            idf = math.log(1 + (len(chunks) - seen[w] + 0.5) / (seen[w] + 0.5))
            score += idf * count[w] * 2.5 / (count[w] + 1.5 * (0.25 + 0.75 * size / mean))
        if score:
            scored.append((-score, name, line, body))
    return [{"file": name, "line": line, "score": round(-score, 2), "text": body.strip("\n")}
            for score, name, line, body in sorted(scored)[:limit]]
