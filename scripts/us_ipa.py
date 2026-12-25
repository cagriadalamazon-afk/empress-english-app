"""Convert the British IPA in scripts/words/<level>.psv to General American (run once)."""
import re

LEVEL_FILES = [f"scripts/words/{l}.psv" for l in ("a1", "a2", "b1", "b2", "c1")]
BATH = re.compile(r"ɑː(?=\.?(s|f|θ|n\.?[tsdʒ]))")   # plaster, after, dance, aunt, class → æ

def add_r(s, vowel, spelled):
    # British drops r after these vowels; American keeps it. Add r after the first such vowel without one.
    if not spelled:
        return s
    return re.sub(vowel + r"(?![rː]*r)", vowel + "r", s, count=1)

def to_us(word, ipa):
    w = word.lower()
    s = BATH.sub("æ", ipa)
    s = s.replace("əʊ", "oʊ").replace("ɒ", "ɑ")
    s = re.sub(r"ɪə(?!r)", "ɪr", s); s = re.sub(r"eə(?!r)", "er", s); s = re.sub(r"ʊə(?!r)", "ʊr", s)
    s = s.replace("ɪər", "ɪr").replace("eər", "er").replace("ʊər", "ʊr")
    s = re.sub(r"ɜː(?!r)", "ɜr", s)
    s = add_r(s, "ɑː", re.search(r"ar", w) is not None)
    s = add_r(s, "ɔː", re.search(r"or|oar|our|oor|war|quar", w) is not None)
    s = re.sub(r"(t|d|n|s)j(u|ʊ)", r"\1\2", s)          # student, new, due → stu, nu, du
    return s.replace("ː", "")

for path in LEVEL_FILES:
    out = []
    for line in open(path, encoding="utf-8"):
        if line.startswith("#") or "|" not in line:
            out.append(line); continue
        p = line.rstrip("\n").split("|")
        p[1] = to_us(p[0], p[1])
        out.append("|".join(p) + "\n")
    open(path, "w", encoding="utf-8").writelines(out)
print("converted")
