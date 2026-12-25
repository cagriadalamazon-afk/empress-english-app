#!/usr/bin/env python3
"""Builds EmpressWords/Resources/Content/words_<level>.json from scripts/words/<level>.psv.

Each .psv line: word|ipa|pos|definition|example|tr|es|pt|de|ru|uk
Run: python3 scripts/build_words.py
"""
import json, os, re, sys

LANGS = ["tr", "es", "pt", "de", "ru", "uk"]
LEVELS = ["a1", "a2", "b1", "b2", "c1"]
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "scripts", "words")
OUT = os.path.join(ROOT, "EmpressWords", "Resources", "Content")

def slug(word):
    return re.sub(r"[^a-z0-9]+", "-", word.lower()).strip("-")

def load_emoji():
    emoji = {}
    with open(os.path.join(SRC, "emoji.psv"), encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if line and not line.startswith("#"):
                word, picture = line.split("|")
                emoji[word.strip()] = picture.strip()
    return emoji

def load_categories():
    sys.path.insert(0, SRC)
    from categories import CATEGORIES
    owner = {}
    for category, words in CATEGORIES.items():
        for word in words.split():
            owner.setdefault(word, category)
    return owner

def main():
    os.makedirs(OUT, exist_ok=True)
    emoji = load_emoji()
    categories = load_categories()
    total = 0
    for level in LEVELS:
        words = []
        with open(os.path.join(SRC, f"{level}.psv"), encoding="utf-8") as f:
            for n, line in enumerate(f, 1):
                line = line.strip()
                if not line or line.startswith("#"):
                    continue
                parts = [p.strip() for p in line.split("|")]
                if len(parts) != 5 + len(LANGS):
                    sys.exit(f"{level}.psv line {n}: expected {5 + len(LANGS)} fields, got {len(parts)}")
                w, ipa, pos, definition, example = parts[:5]
                words.append({
                    "id": f"{level}-{slug(w)}", "w": w, "ipa": ipa, "pos": pos,
                    "lvl": level.upper(), "def": definition, "ex": example,
                    "m": dict(zip(LANGS, parts[5:])),
                })
        defs = {}
        with open(os.path.join(SRC, "defs", f"{level}.psv"), encoding="utf-8") as f:
            for n, line in enumerate(f, 1):
                line = line.strip()
                if not line or line.startswith("#"):
                    continue
                parts = [p.strip() for p in line.split("|")]
                if len(parts) != 1 + len(LANGS):
                    sys.exit(f"defs/{level}.psv line {n}: expected {1 + len(LANGS)} fields, got {len(parts)}")
                defs[parts[0]] = dict(zip(LANGS, parts[1:]))
        for word in words:
            if word["w"] not in defs:
                sys.exit(f"defs/{level}.psv: missing definitions for '{word['w']}'")
            word["d"] = defs.pop(word["w"])
            if word["w"] not in emoji:
                sys.exit(f"emoji.psv: missing picture for '{word['w']}'")
            word["e"] = emoji[word["w"]]
            word["c"] = categories.get(word["w"], "everyday" if level in ("a1", "a2") else "ideas")
        if defs:
            sys.exit(f"defs/{level}.psv: unknown words {sorted(defs)}")
        with open(os.path.join(OUT, f"words_{level}.json"), "w", encoding="utf-8") as f:
            json.dump(words, f, ensure_ascii=False, indent=0)
            f.write("\n")
        total += len(words)
        print(f"{level}: {len(words)} words")
    print(f"total: {total}")

if __name__ == "__main__":
    main()
