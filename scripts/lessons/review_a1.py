"""A1 review tests (practice tasks only). Imported by the lesson files; not a lesson file itself."""


def L(en, tr, es, pt, de, ru, uk):
    return {"en": en, "tr": tr, "es": es, "pt": pt, "de": de, "ru": ru, "uk": uk}


def review(rid, number, title, tasks, block=None):
    item = {"id": rid, "level": "A1", "number": number, "emoji": "🏆", "review": True, "title": title,
            "words": [], "dialogue": [], "check": [], "rule": {}, "table": [], "examples": [],
            "tasks": tasks, "roleplay": [], "story": []}
    if block:
        item["block"] = block
    return item


REVIEW_1 = review("a1-r1", 1, L("Review: Start (lessons 1–4)", "Tekrar: Başlangıç (ders 1–4)", "Repaso: Inicio (lecciones 1–4)",
                                "Revisão: Início (lições 1–4)", "Wiederholung: Start (Lektionen 1–4)",
                                "Повторение: Старт (уроки 1–4)", "Повторення: Старт (уроки 1–4)"), [
    {"kind": "choose", "prompt": "It's 9 p.m. You meet a friend: ___", "options": ["Good evening!", "Good morning!", "Good night!"], "answer": 0},
    {"kind": "choose", "prompt": "Thank you! – ___", "options": ["You're welcome.", "Excuse me.", "Sorry."], "answer": 0},
    {"kind": "choose", "prompt": "My sister is a doctor. ___ works in a hospital.", "options": ["She", "He", "It"], "answer": 0},
    {"kind": "choose", "prompt": "We ___ from Turkey.", "options": ["are", "is", "am"], "answer": 0},
    {"kind": "match", "words": ["a1-hello", "a1-sorry", "a1-they", "a1-please"]},
    {"kind": "choose", "prompt": "___ you a student? – No, I'm not.", "options": ["Are", "Is", "Do"], "answer": 0},
    {"kind": "listen", "sentence": "Nice to meet you, Kate.", "options": ["Nice to meet you, Kate.", "Nice to see you, Kate.", "Nice to meet you, Tom."], "answer": 0},
    {"kind": "fix", "sentence": "He are my brother.", "wrong": 1, "fix": "is"},
    {"kind": "choose", "prompt": "You want to ask a stranger the way: ___", "options": ["Excuse me,", "Goodbye,", "You're welcome,"], "answer": 0},
    {"kind": "build", "sentence": "Where are you from?"},
    {"kind": "fix", "sentence": "I not a teacher.", "wrong": 1, "fix": "am not"},
    {"kind": "build", "sentence": "They are my friends."},
], block="A0")

REVIEW_2 = review("a1-r2", 2, L("Review: lessons 5–8", "Tekrar: ders 5–8", "Repaso: lecciones 5–8", "Revisão: lições 5–8",
                                "Wiederholung: Lektionen 5–8", "Повторение: уроки 5–8", "Повторення: уроки 5–8"), [
    {"kind": "choose", "prompt": "How old are you? – I ___ 30.", "options": ["am", "have", "is"], "answer": 0},
    {"kind": "listen", "sentence": "I'm fifteen years old.", "options": ["I'm fifteen years old.", "I'm fifty years old.", "I'm five years old."], "answer": 0},
    {"kind": "choose", "prompt": "My brother ___ two children.", "options": ["has got", "have got", "is"], "answer": 0},
    {"kind": "choose", "prompt": "This is Anna and ___ husband, Sam.", "options": ["her", "his", "their"], "answer": 0},
    {"kind": "match", "words": ["a1-daughter", "a1-grandmother", "a1-tall", "a1-kitchen"]},
    {"kind": "choose", "prompt": "She is a ___.", "options": ["funny woman", "woman funny", "funnys woman"], "answer": 0},
    {"kind": "choose", "prompt": "I like Tom and Kate. I see ___ every week.", "options": ["them", "they", "their"], "answer": 0},
    {"kind": "choose", "prompt": "___ two bathrooms in our house.", "options": ["There are", "There is", "It is"], "answer": 0},
    {"kind": "fix", "sentence": "There is four chairs in the kitchen.", "wrong": 1, "fix": "are"},
    {"kind": "choose", "prompt": "🐱 🔝 🛏 The cat is ___ the bed.", "options": ["on", "under", "next"], "answer": 0},
    {"kind": "build", "sentence": "I have got one brother."},
    {"kind": "build", "sentence": "There is a big window in my room."},
])

REVIEW_3 = review("a1-r3", 3, L("Review: lessons 9–12", "Tekrar: ders 9–12", "Repaso: lecciones 9–12", "Revisão: lições 9–12",
                                "Wiederholung: Lektionen 9–12", "Повторение: уроки 9–12", "Повторення: уроки 9–12"), [
    {"kind": "choose", "prompt": "👆 over there: ___ is my car.", "options": ["That", "This", "These"], "answer": 0},
    {"kind": "choose", "prompt": "___ umbrella is this? – It's Kate's.", "options": ["Whose", "Who", "Where"], "answer": 0},
    {"kind": "choose", "prompt": "My mother ___ up at six every day.", "options": ["gets", "get", "getting"], "answer": 0},
    {"kind": "choose", "prompt": "___ your brother work in a bank?", "options": ["Does", "Do", "Is"], "answer": 0},
    {"kind": "match", "words": ["a1-get-up", "a1-go-to-bed", "a2-menu", "a1-expensive"]},
    {"kind": "choose", "prompt": "I ___ drink coffee. I hate it. (0%)", "options": ["never", "always", "usually"], "answer": 0},
    {"kind": "choose", "prompt": "I'd like ___ water, please.", "options": ["some", "a", "an"], "answer": 0},
    {"kind": "choose", "prompt": "How much ___ these shoes?", "options": ["are", "is", "am"], "answer": 0},
    {"kind": "fix", "sentence": "She don't have breakfast.", "wrong": 1, "fix": "doesn't"},
    {"kind": "listen", "sentence": "Can I try it on, please?", "options": ["Can I try it on, please?", "Can I pay by card, please?", "Can I have the check, please?"], "answer": 0},
    {"kind": "build", "sentence": "Would you like a drink?"},
    {"kind": "build", "sentence": "These are my brother's books."},
])

REVIEW_4 = review("a1-r4", 4, L("Review: lessons 13–16", "Tekrar: ders 13–16", "Repaso: lecciones 13–16", "Revisão: lições 13–16",
                                "Wiederholung: Lektionen 13–16", "Повторение: уроки 13–16", "Повторення: уроки 13–16"), [
    {"kind": "choose", "prompt": "I love ___ to music.", "options": ["listening", "listen", "listens"], "answer": 0},
    {"kind": "choose", "prompt": "My sister ___ play the guitar. She never learned.", "options": ["can't", "can", "cans"], "answer": 0},
    {"kind": "choose", "prompt": "➡️ ___ right at the bank.", "options": ["Turn", "Turns", "Turning"], "answer": 0},
    {"kind": "choose", "prompt": "The café is ___ the park. (🅿️ | ☕)", "options": ["next to", "under", "in"], "answer": 0},
    {"kind": "match", "words": ["a2-swim", "a2-station", "a1-yesterday", "a1-tomorrow"]},
    {"kind": "choose", "prompt": "Be quiet! The baby ___.", "options": ["is sleeping", "sleeps", "sleep"], "answer": 0},
    {"kind": "choose", "prompt": "Where ___ you last night?", "options": ["were", "was", "are"], "answer": 0},
    {"kind": "choose", "prompt": "Yesterday I ___ my grandparents.", "options": ["visited", "visit", "will visit"], "answer": 0},
    {"kind": "fix", "sentence": "We goed to the beach last summer.", "wrong": 1, "fix": "went"},
    {"kind": "listen", "sentence": "I'll call you tomorrow.", "options": ["I'll call you tomorrow.", "I called you yesterday.", "I call you every day."], "answer": 0},
    {"kind": "build", "sentence": "What are you doing now?"},
    {"kind": "build", "sentence": "I went shopping yesterday."},
])
