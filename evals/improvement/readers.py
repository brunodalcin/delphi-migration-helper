"""Give fresh Claude readers one version of the README and the quiz, and mark their answers.

python evals/improvement/readers.py OLD_README NEW_README --json evals/improvement/quiz-results.json
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "models"))
from cases import MODELS     # noqa: E402

PROMPT = """You are a first-time visitor of a software project. Answer the questions using only the README below, not
what you know or guess. When it does not answer a question, choose "The text does not say".

<readme>
{readme}
</readme>

{questions}

Answer with one line for each question, such as "7: C", and nothing else."""


def ask(claude, model, prompt):
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as empty:
        done = subprocess.run([claude, "-p", "--model", MODELS[model], "--effort", "medium", "--output-format", "json",
                               "--no-session-persistence", "--setting-sources", "project", "--strict-mcp-config",
                               "--tools", ""], cwd=empty, input=prompt, capture_output=True, text=True,
                              encoding="utf-8", timeout=600, env={**os.environ, "CLAUDE_CODE_DISABLE_AUTO_MEMORY": "1"})
    result = json.loads(done.stdout)
    if result.get("is_error"):
        raise RuntimeError(str(result.get("result"))[:300])
    return result["result"]


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("old", type=Path)
    parser.add_argument("new", type=Path)
    parser.add_argument("--quiz", type=Path, default=HERE.parent / "docs/quiz.json")
    parser.add_argument("--readers", type=int, default=5)
    parser.add_argument("--model", choices=MODELS, default="haiku")
    parser.add_argument("--json", type=Path)
    args = parser.parse_args()
    claude = os.environ.get("CLAUDE") or shutil.which("claude")
    quiz = json.loads(args.quiz.read_text("utf-8"))["questions"]
    questions = "\n\n".join(f"{n}. {q['question']}\n" + "\n".join(f"{'ABCDE'[i]}) {o}" for i, o in enumerate(q["options"]))
                            for n, q in enumerate(quiz, 1))
    # What a visitor sees: neither the target of a link nor the code of an image.
    texts = {v: re.sub(r"!\[([^\]]*)\]\([^)]*\)", r"[image: \1]", f.read_text("utf-8"))
             for v, f in (("old", args.old), ("new", args.new))}

    def one(job):
        version, number = job
        answer = ask(claude, args.model, PROMPT.format(readme=texts[version], questions=questions))
        given = {int(n): "ABCDE".index(c) for n, c in re.findall(r"^\W*(\d+)\W+([A-E])\b", answer, re.M)}
        if len(given) != len(quiz):
            raise RuntimeError(f"{len(given)} answers: {answer[:300]}")
        return {"version": version, "reader": number,
                "right": {q["id"]: int(given[n] == q["answer"]) for n, q in enumerate(quiz, 1)},
                "given": {q["id"]: given[n] for n, q in enumerate(quiz, 1)}}
    with ThreadPoolExecutor(4) as pool:
        readers = list(pool.map(one, [(v, n) for n in range(1, args.readers + 1) for v in ("old", "new")]))
    words = {v: len(re.sub(r"\]\([^)]*\)", "]", t).split()) for v, t in texts.items()}
    for v in ("old", "new"):
        mine = [r for r in readers if r["version"] == v]
        print(f"{v}: {[sum(r['right'].values()) for r in mine]} of {len(quiz)}, {words[v]} words")
    if args.json:
        args.json.write_text(json.dumps({"model": MODELS[args.model], "words": words, "readers": readers}, indent=1)
                             + "\n", "utf-8", newline="\n")


if __name__ == "__main__":
    main()
