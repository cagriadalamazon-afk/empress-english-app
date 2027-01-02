#!/usr/bin/env python3
"""Builds EmpressWords/Resources/Content/lessons.json from the lesson files in this folder.

Each lesson file defines LESSONS = [...]. Localized texts are dicts with the keys
en, tr, es, pt, de, ru, uk. Run from the repo root: python3 scripts/lessons/build_lessons.py
"""
from pathlib import Path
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


# Words a learner can read without having met them in a lesson.
BASE = set("""a an the and or but so because to of for with from at in on by up out about than then too very not no yes
i you he she it we they me him her us them my your his its our their this that these those here there what who where when
why how which whose be am is are was were been being have has had got do does did done can could will would should must
let lets need oh ok okay well just also only all some any many much more most one two three four five six seven eight nine ten
eleven twelve fifteen twenty thirty forty fifty eighty hundred first last next again really now look wow great mr mrs ms s m re
ve ll d t""".split())
NAMES = {"tom", "anna", "kate", "sam", "leo", "mia", "zoe", "max", "baker", "smith", "elif", "brazil", "canada", "turkey",
         "istanbul", "antalya", "london", "mexico", "italy", "rome", "japan", "china", "spanish", "english",
         "amazon", "everest", "nile", "paris"}


def tokens(text):
    import re
    text = text.lower().replace("’", "'")
    text = text.replace("won't", "will not").replace("can't", "can not")
    text = re.sub(r"n't\b", " not", text)
    text = re.sub(r"'(s|m|re|ve|ll|d)\b", " ", text)
    return re.findall(r"[a-z]+", text)


IRREGULAR = {"went": "go", "gone": "go", "ate": "eat", "eaten": "eat", "flew": "fly", "ran": "run", "stole": "steal", "saw": "see",
             "seen": "see", "bought": "buy", "took": "take", "taken": "take", "made": "make", "came": "come", "gave": "give",
             "met": "meet", "sat": "sit", "wrote": "write", "drank": "drink", "slept": "sleep", "found": "find", "told": "tell",
             "said": "say", "thought": "think", "knew": "know", "felt": "feel", "left": "leave", "rang": "ring", "dropped": "drop",
             "better": "good", "best": "good", "worse": "bad", "worst": "bad", "children": "child", "men": "man", "women": "woman"}


def known(token, vocab):
    if token in vocab or len(token) == 1: return True
    if IRREGULAR.get(token) in vocab or token + "s" in vocab: return True
    for cut, add in (("ies", "y"), ("es", ""), ("s", ""), ("ing", ""), ("ing", "e"), ("ed", ""), ("ed", "e"), ("d", ""),
                     ("ren", ""), ("er", ""), ("est", ""), ("ier", "y"), ("iest", "y")):
        if token.endswith(cut) and token[: len(token) - len(cut)] + add in vocab: return True
    if len(token) > 3 and token[-1] == token[-2] == token[-1]:
        pass
    # doubled consonant: running, stopped, sitting
    for cut in ("ing", "ed", "er", "est"):
        if token.endswith(cut) and len(token) > 5 and token[-len(cut) - 1] == token[-len(cut) - 2] and token[: -len(cut) - 1] in vocab:
            return True
    return False


def check_vocabulary(lessons, words):
    """A1 lessons from number 5 may use only words from earlier lessons (plus BASE). A few new ones per lesson are allowed."""
    vocab = set(BASE) | NAMES
    a1_added = False
    for lesson in lessons:
        if lesson["level"] == "A2" and not a1_added:
            # By A2 the learner knows the whole A1 word list.
            for w in words.values():
                if w["id"].startswith("a1-"): vocab.update(tokens(w["w"]))
            a1_added = True
        for w in lesson["words"]:
            vocab.update(tokens(words[w]["w"]))
        vocab.update(lesson.get("extra_words", []))
        if lesson["level"] not in ("A1", "A2") or lesson.get("review") or lesson.get("block") \
                or (lesson["level"] == "A1" and lesson["number"] < 5):
            continue
        texts = [l["text"] for l in lesson["dialogue"]] + [e for c in lesson.get("cards", []) for e in c["examples"]]
        unknown = sorted({t for x in texts for t in tokens(x) if not known(t, vocab)})
        if unknown: print(f"  new in {lesson['id']}: {', '.join(unknown)}")
        if len(unknown) > 3:
            sys.exit(f"{lesson['id']}: too many words the learner hasn't met yet: {', '.join(unknown)}")
        vocab.update(unknown)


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
        if lesson.get("cards"):
            for ci, card in enumerate(lesson["cards"]):
                check_loc(card["rule"], f"{lid} card {ci}")
                if not card.get("examples"): sys.exit(f"{lid} card {ci}: needs examples")
                q = card.get("quiz")
                if q:
                    if "___" not in q["prompt"]: sys.exit(f"{lid} card {ci}: quiz needs ___")
                    if not 0 <= q["answer"] < len(q["options"]): sys.exit(f"{lid} card {ci}: bad quiz answer")
        elif not lesson.get("review"):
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
    # Translations of dialogue lines and examples: translations_*.psv, en|tr|es|pt|de|ru|uk
    langs = ["en", "tr", "es", "pt", "de", "ru", "uk"]
    tr = {}
    for f in sorted(Path(__file__).parent.glob("translations_*.psv")):
        for n, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
            if not line.strip(): continue
            parts = line.split("|")
            if len(parts) != 7 or not all(x.strip() for x in parts): sys.exit(f"{f.name}:{n}: needs 7 fields")
            tr[parts[0]] = dict(zip(langs, parts))
    missing = []
    for lesson in lessons:
        for line in lesson["dialogue"]:
            if line["text"] in tr: line["t"] = tr[line["text"]]
            else: missing.append(line["text"])
        lesson["exampleTranslations"] = []
        for ex in lesson["examples"]:
            if ex in tr: lesson["exampleTranslations"].append(tr[ex])
            else: missing.append(ex)
        for card in lesson.get("cards", []):
            card["exampleTranslations"] = []
            for ex in card["examples"]:
                if ex in tr: card["exampleTranslations"].append(tr[ex])
                else: missing.append(ex)
    check_vocabulary(lessons, words)
    if missing:
        seen_missing = list(dict.fromkeys(missing))
        Path("/tmp/missing_translations.txt").write_text("\n".join(seen_missing))
        sys.exit(f"No translation for {len(seen_missing)} sentences:\n" + "\n".join(seen_missing))
    out = ROOT / "EmpressWords/Resources/Content/lessons.json"
    out.write_text(json.dumps(lessons, ensure_ascii=False, indent=1))
    print(f"OK: {len(lessons)} lessons")


if __name__ == "__main__":
    main()
