"""Short helpers for writing lessons. Imported by the lesson files; not a lesson file itself."""


def L(en, tr, es, pt, de, ru, uk):
    return {"en": en, "tr": tr, "es": es, "pt": pt, "de": de, "ru": ru, "uk": uk}


def card(rule, examples, prompt, options, answer=0, table=None):
    """One small rule card: one idea, a few examples and a quick question."""
    item = {"rule": rule, "examples": examples, "quiz": {"kind": "choose", "prompt": prompt, "options": options, "answer": answer}}
    if table:
        item["table"] = table
    return item


def ch(prompt, options, answer=0):
    return {"kind": "choose", "prompt": prompt, "options": options, "answer": answer}


def li(sentence, options, answer=0):
    return {"kind": "listen", "sentence": sentence, "options": options, "answer": answer}


def bu(sentence):
    return {"kind": "build", "sentence": sentence}


def fx(sentence, wrong, fix):
    return {"kind": "fix", "sentence": sentence, "wrong": wrong, "fix": fix}


def ma(*words):
    return {"kind": "match", "words": list(words)}


def rp(who, say, hint, keys):
    return {"who": who, "say": say, "hint": hint, "keys": keys}


def lesson(number, emoji, title, words, dialogue, check, cards, tasks, roleplay, story, level="A1"):
    """dialogue: [(who, text)], check: [(L question, options, answer)], story: [(text, placeholder)]."""
    return {
        "id": f"{level.lower()}-{number:02d}", "level": level, "number": number, "emoji": emoji, "title": title,
        "words": words,
        "dialogue": [{"who": who, "text": text} for who, text in dialogue],
        "check": [{"q": q, "options": options, "answer": answer} for q, options, answer in check],
        "rule": {}, "cards": cards, "table": [], "examples": [],
        "tasks": tasks, "roleplay": roleplay,
        "story": [{"text": text, "placeholder": placeholder} for text, placeholder in story],
    }


def load(name):
    import importlib.util as u, pathlib as p
    spec = u.spec_from_file_location(name, p.Path(__file__).with_name(f"{name}.py"))
    module = u.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module
