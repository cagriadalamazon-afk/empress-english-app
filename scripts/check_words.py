#!/usr/bin/env python3
"""CI check for the word files. Usage: python3 scripts/check_words.py EmpressWords/Resources/Content"""
import json, os, sys

LANGS = ["tr", "es", "pt", "de", "ru", "uk"]
LEVELS = ["A1", "A2", "B1", "B2", "C1", "C2"]
POS = {"n", "v", "adj", "adv", "phr", "pv", "prep", "conj", "pron"}

def stem_in_example(word, example):
    ex = example.lower()
    w = word.lower()
    return w in ex or w[: max(3, len(w) - 2)] in ex or w[:4] in ex

def main(folder):
    errors, ids, words_seen = [], set(), set()
    count = 0
    for level in LEVELS:
        path = os.path.join(folder, f"words_{level.lower()}.json")
        with open(path, encoding="utf-8") as f:
            words = json.load(f)
        if len(words) < 20:
            errors.append(f"{level}: only {len(words)} words")
        meanings = {lang: {} for lang in LANGS}
        for w in words:
            count += 1
            wid = w["id"]
            if wid in ids: errors.append(f"duplicate id {wid}")
            ids.add(wid)
            if w["w"].lower() in words_seen: errors.append(f"word appears twice: {w['w']}")
            words_seen.add(w["w"].lower())
            if w["lvl"] != level: errors.append(f"{wid}: level {w['lvl']} in {level} file")
            if w["pos"] not in POS: errors.append(f"{wid}: unknown pos {w['pos']}")
            for key in ("w", "ipa", "def", "ex"):
                if not w.get(key): errors.append(f"{wid}: empty {key}")
            if not stem_in_example(w["w"], w["ex"]): errors.append(f"{wid}: example does not contain the word")
            for lang in LANGS:
                value = w["m"].get(lang, "")
                if not value: errors.append(f"{wid}: missing {lang}")
                # Quiz options come from the same level: two words with one meaning would make two right answers.
                other = meanings[lang].get(value.lower())
                if other: errors.append(f"{level}/{lang}: '{value}' is the meaning of both {other} and {wid}")
                meanings[lang][value.lower()] = wid
                definition = (w.get("d") or {}).get(lang, "")
                if len(definition) < 4: errors.append(f"{wid}: missing {lang} definition")
                elif definition.rstrip(".").lower() == value.lower(): errors.append(f"{wid}: {lang} definition only repeats the meaning")
    if errors:
        print("\n".join(errors)); sys.exit(1)
    print(f"OK: {count} words, {len(LEVELS)} levels, {len(LANGS)} languages")

if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "EmpressWords/Resources/Content")
