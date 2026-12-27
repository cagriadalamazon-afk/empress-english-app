#!/usr/bin/env python3
"""Builds EmpressWords/Resources/Content/words_<level>.json from scripts/words/<level>.psv.

Each .psv line: word|ipa|pos|definition|example|tr|es|pt|de|ru|uk
Run: python3 scripts/build_words.py
"""
import json, os, re, sys

LANGS = ["tr", "es", "pt", "de", "ru", "uk"]
LEVELS = ["a1", "a2", "b1", "b2", "c1", "c2"]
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
        for word in words:
            owner.setdefault(word, category)
    return owner

TOPIC_FIELDS = 8 + 2 * len(LANGS)

def load_topic_files():
    """scripts/words/topics/*.psv — one line per word, everything in one place:
    word|ipa|pos|level|category|emoji|definition|example|6 meanings|6 definitions"""
    extra = {level: [] for level in LEVELS}
    folder = os.path.join(SRC, "topics")
    for name in sorted(os.listdir(folder)) if os.path.isdir(folder) else []:
        if not name.endswith(".psv"):
            continue
        with open(os.path.join(folder, name), encoding="utf-8") as f:
            for n, line in enumerate(f, 1):
                line = line.strip()
                if not line or line.startswith("#"):
                    continue
                p = [x.strip() for x in line.split("|")]
                if len(p) != TOPIC_FIELDS:
                    sys.exit(f"topics/{name} line {n}: expected {TOPIC_FIELDS} fields, got {len(p)}")
                w, ipa, pos, level, category, picture, definition, example = p[:8]
                level = level.lower()
                if level not in LEVELS:
                    sys.exit(f"topics/{name} line {n}: unknown level {level}")
                extra[level].append({
                    "id": f"{level}-{slug(w)}", "w": w, "ipa": ipa, "pos": pos, "lvl": level.upper(),
                    "def": definition, "ex": example,
                    "m": dict(zip(LANGS, p[8:8 + len(LANGS)])),
                    "d": dict(zip(LANGS, p[8 + len(LANGS):])),
                    "e": picture, "c": category,
                })
    return extra

def main():
    os.makedirs(OUT, exist_ok=True)
    extra = load_topic_files()
    emoji = load_emoji()
    categories = load_categories()
    total = 0
    built = {}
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
        words.extend(extra[level])
        built[level] = words
    offered = balance_topics(built)
    # Exact pictures for the Pictures tab (words without one stay out of that tab).
    pictures = {}
    with open(os.path.join(SRC, "pictures.psv"), encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if line and not line.startswith("#"):
                lvl, w, e = line.split("|")
                pictures[(lvl, w)] = e
    for level in LEVELS:
        for word in built[level]:
            if (level, word["w"]) in pictures:
                word["p"] = pictures[(level, word["w"])]
    for level in LEVELS:
        words = built[level]
        with open(os.path.join(OUT, f"words_{level}.json"), "w", encoding="utf-8") as f:
            json.dump(words, f, ensure_ascii=False, indent=0)
            f.write("\n")
        total += len(words)
        print(f"{level}: {len(words)} words")
    print(f"total: {total}")
    write_category_levels(offered)


# --- Topic balancing ------------------------------------------------------------
MIN_PER_TOPIC = 25
EVERYDAY_SECTION = {"personal", "doctor", "schoolNurse", "pharmacy", "emergency", "apartment", "bills",
                    "trafficSafety", "license", "publicTransport", "bank", "townServices", "atSchool",
                    "support", "onlineSafety", "college"}
BUSINESS_SECTION = {"bizMeetings", "bizEmails", "bizPresentations", "bizMarketing", "bizSales",
                    "bizManagement", "bizFinance", "bizNegotiation"}
PROFESSIONAL_SECTION = {"medical", "legal", "tech", "engineering", "hospitality", "aviation", "trucking"}
ALIASES = {"online": "onlineSafety"}
CATCH_ALL = {"topics": "moreTopics", "everyday": "moreEveryday", "business": "moreBusiness",
             "professional": "moreProfessional"}

def section_of(cat):
    if cat in EVERYDAY_SECTION or cat == "moreEveryday": return "everyday"
    if cat in BUSINESS_SECTION or cat == "moreBusiness": return "business"
    if cat in PROFESSIONAL_SECTION or cat == "moreProfessional": return "professional"
    return "topics"

def balance_topics(built):
    """A topic is offered at a level only when it has 25+ words there. Words of smaller groups move to
    the section's "More words" topic, so the topic tiles always add up to the section total."""
    from collections import Counter
    for words in built.values():
        for w in words:
            w["c"] = ALIASES.get(w["c"], w["c"])
    count = Counter((w["c"], w["lvl"]) for words in built.values() for w in words)
    for words in built.values():
        for w in words:
            if count[(w["c"], w["lvl"])] < MIN_PER_TOPIC:
                w["c"] = CATCH_ALL[section_of(w["c"])]
    count = Counter((w["c"], w["lvl"]) for words in built.values() for w in words)
    offered = {}
    for (cat, lvl), n in count.items():
        if n >= MIN_PER_TOPIC or cat in CATCH_ALL.values():
            offered.setdefault(cat, set()).add(lvl.lower())
    return offered


# --- Generate Shared/CategoryLevels.swift from the word counts ----------------
def write_category_levels(offered):
    from pathlib import Path
    lines = ["// Generated by scripts/build_words.py from the word counts. Do not edit.",
             "", "extension WordCategory {",
             "    /// Levels where this topic is offered (25+ words, or any words for the \"More words\" topics).",
             "    var offeredLevels: Set<WordLevel> {", "        switch self {"]
    for cat in sorted(offered):
        items = ", ".join("." + l for l in LEVELS if l in offered[cat])
        lines.append(f"        case .{cat}: [{items}]")
    lines += ["        default: []", "        }", "    }", "}", ""]
    out = Path(__file__).resolve().parent.parent / "Shared" / "CategoryLevels.swift"
    out.write_text("\n".join(lines), encoding="utf-8")


if __name__ == "__main__":
    main()
