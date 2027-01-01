#!/usr/bin/env python3
"""Builds EmpressWords/Resources/Content/lessons.json from the lesson files in this folder.

Each lesson file defines LESSONS = [...]. Localized texts are dicts with the keys
en, tr, es, pt, de, ru, uk. Run from the repo root: python3 scripts/lessons/build_lessons.py
"""
import importlib.util, json, pathlib, sys

HERE = pathlib.Path(__file__).parent
ROOT = HERE.parent.parent
LANGS = ["en", "tr", "es", "pt", "de", "ru", "uk"]
KINDS = {"choose", "listen", "build", "fix", "match"}


def load_words():
    ids = {}
    for f in (ROOT / "EmpressWords/Resources/Content").glob("words_*.json"):
        for w in json.loads(f.read_text()):
            ids[w["id"]] = w
    return ids


def check_loc(value, where):
    if not isinstance(value, dict) or any(not value.get(l) for l in LANGS):
        sys.exit(f"{where}: needs text in {', '.join(LANGS)}")


def main():
    words = load_words()
    lessons = []
    for path in sorted(HERE.glob("[a-c][12]_*.py")):
        spec = importlib.util.spec_from_file_location(path.stem, path)
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        lessons.extend(mod.LESSONS)
    seen = set()
    for n, lesson in enumerate(lessons):
        lid = lesson["id"]
        if lid in seen: sys.exit(f"duplicate lesson id {lid}")
        seen.add(lid)
        check_loc(lesson["title"], f"{lid} title")
        if not lesson.get("review"):
            check_loc(lesson["rule"], f"{lid} rule")
        elif len(lesson["tasks"]) < 8:
            sys.exit(f"{lid}: a review needs at least 8 tasks")
        for w in lesson["words"]:
            if w not in words: sys.exit(f"{lid}: unknown word id {w}")
        for i, q in enumerate(lesson["check"]):
            check_loc(q["q"], f"{lid} check {i}")
            if not 0 <= q["answer"] < len(q["options"]): sys.exit(f"{lid} check {i}: bad answer")
        for i, t in enumerate(lesson["tasks"]):
            k = t["kind"]
            if k not in KINDS: sys.exit(f"{lid} task {i}: unknown kind {k}")
            if k in ("choose", "listen") and not 0 <= t["answer"] < len(t["options"]):
                sys.exit(f"{lid} task {i}: bad answer")
            if k == "choose" and "___" not in t["prompt"]: sys.exit(f"{lid} task {i}: prompt needs ___")
            if k == "build" and len(t["sentence"].split()) < 3: sys.exit(f"{lid} task {i}: sentence too short")
            if k == "fix":
                parts = t["sentence"].split()
                if not 0 <= t["wrong"] < len(parts): sys.exit(f"{lid} task {i}: bad wrong index")
            if k == "match":
                for w in t["words"]:
                    if w not in words: sys.exit(f"{lid} task {i}: unknown word id {w}")
        for i, turn in enumerate(lesson["roleplay"]):
            if not turn["keys"]: sys.exit(f"{lid} roleplay {i}: needs keys")
    out = ROOT / "EmpressWords/Resources/Content/lessons.json"
    out.write_text(json.dumps(lessons, ensure_ascii=False, indent=1))
    print(f"OK: {len(lessons)} lessons")


if __name__ == "__main__":
    main()
