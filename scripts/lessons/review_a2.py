"""A2 review tests (practice tasks only). Imported by the A2 lesson files."""


def L(en, tr, es, pt, de, ru, uk):
    return {"en": en, "tr": tr, "es": es, "pt": pt, "de": de, "ru": ru, "uk": uk}


def review(rid, number, title, tasks):
    return {"id": rid, "level": "A2", "number": number, "emoji": "🏆", "review": True, "title": title,
            "words": [], "dialogue": [], "check": [], "rule": {}, "table": [], "examples": [],
            "tasks": tasks, "roleplay": [], "story": []}


REVIEW_1 = review("a2-r1", 1, L("Review: A2 lessons 1–4", "Tekrar: A2 ders 1–4", "Repaso: lecciones A2 1–4", "Revisão: lições A2 1–4",
                                "Wiederholung: A2-Lektionen 1–4", "Повторение: уроки A2 1–4", "Повторення: уроки A2 1–4"), [
    {"kind": "choose", "prompt": "___ you enjoy your trip?", "options": ["Did", "Were", "Do"], "answer": 0},
    {"kind": "choose", "prompt": "We didn't ___ any souvenirs.", "options": ["buy", "bought", "buying"], "answer": 0},
    {"kind": "choose", "prompt": "I ___ TV when the phone rang.", "options": ["was watching", "watched", "am watching"], "answer": 0},
    {"kind": "choose", "prompt": "What ___ they doing at 9 p.m.?", "options": ["were", "was", "did"], "answer": 0},
    {"kind": "match", "words": ["a2-passport", "a2-accident", "a1-plan", "a2-crowded"]},
    {"kind": "choose", "prompt": "Next summer we ___ going to visit Spain.", "options": ["are", "will", "do"], "answer": 0},
    {"kind": "choose", "prompt": "Look at those clouds! It's ___ rain.", "options": ["going to", "will", "go to"], "answer": 0},
    {"kind": "choose", "prompt": "The city is ___ than the village.", "options": ["noisier", "more noisy", "noisiest"], "answer": 0},
    {"kind": "fix", "sentence": "My car is more fast than yours.", "wrong": 3, "fix": "faster"},
    {"kind": "listen", "sentence": "While I was cooking, my brother came home.", "options": ["While I was cooking, my brother came home.", "When I cooked, my brother was coming home.", "While I was cooking, my brother called."], "answer": 0},
    {"kind": "build", "sentence": "Where did you go last summer?"},
    {"kind": "build", "sentence": "I'm going to learn Spanish."},
])

REVIEW_2 = review("a2-r2", 2, L("Review: A2 lessons 5–8", "Tekrar: A2 ders 5–8", "Repaso: lecciones A2 5–8", "Revisão: lições A2 5–8",
                                "Wiederholung: A2-Lektionen 5–8", "Повторение: уроки A2 5–8", "Повторення: уроки A2 5–8"), [
    {"kind": "choose", "prompt": "It's ___ hottest day of the year.", "options": ["the", "a", "more"], "answer": 0},
    {"kind": "choose", "prompt": "This is the ___ expensive hotel in the city.", "options": ["most", "more", "much"], "answer": 0},
    {"kind": "choose", "prompt": "You have a fever. You ___ go to work.", "options": ["shouldn't", "should", "have to"], "answer": 0},
    {"kind": "choose", "prompt": "It's free. You ___ pay.", "options": ["don't have to", "mustn't", "must"], "answer": 0},
    {"kind": "match", "words": ["a2-headache", "a2-island", "a2-colleague", "a2-twice"]},
    {"kind": "choose", "prompt": "⛔ You ___ use your phone in the exam.", "options": ["mustn't", "don't have to", "should"], "answer": 0},
    {"kind": "choose", "prompt": "Have you ever ___ to Japan?", "options": ["been", "went", "go"], "answer": 0},
    {"kind": "choose", "prompt": "I've never ___ sushi.", "options": ["eaten", "ate", "eat"], "answer": 0},
    {"kind": "fix", "sentence": "She have to wear a uniform.", "wrong": 1, "fix": "has"},
    {"kind": "listen", "sentence": "You should drink a lot of water.", "options": ["You should drink a lot of water.", "You shouldn't drink a lot of water.", "You have to drink a little water."], "answer": 0},
    {"kind": "build", "sentence": "What is the best restaurant in your city?"},
    {"kind": "build", "sentence": "Have you ever been to London?"},
])

REVIEW_3 = review("a2-r3", 3, L("Review: A2 lessons 9–12", "Tekrar: A2 ders 9–12", "Repaso: lecciones A2 9–12", "Revisão: lições A2 9–12",
                                "Wiederholung: A2-Lektionen 9–12", "Повторение: уроки A2 9–12", "Повторення: уроки A2 9–12"), [
    {"kind": "choose", "prompt": "How ___ rice do we need?", "options": ["much", "many", "a few"], "answer": 0},
    {"kind": "choose", "prompt": "There are only ___ apples left.", "options": ["a few", "a little", "much"], "answer": 0},
    {"kind": "choose", "prompt": "These jeans are ___ big for me.", "options": ["too", "enough", "very enough"], "answer": 0},
    {"kind": "choose", "prompt": "Are you old ___ to drive?", "options": ["enough", "too", "many"], "answer": 0},
    {"kind": "match", "words": ["a2-recipe", "a2-raincoat", "a2-download", "a2-salary"]},
    {"kind": "choose", "prompt": "___ you open the window, please?", "options": ["Could", "Should", "Must"], "answer": 0},
    {"kind": "choose", "prompt": "When I was six, I ___ ride a bike.", "options": ["could", "can", "couldn't to"], "answer": 0},
    {"kind": "choose", "prompt": "I enjoy ___ with children.", "options": ["working", "to work", "work"], "answer": 0},
    {"kind": "fix", "sentence": "I want being a pilot.", "wrong": 2, "fix": "to be"},
    {"kind": "listen", "sentence": "It's too cold, so let's stay at home.", "options": ["It's too cold, so let's stay at home.", "It's warm enough, so let's go out.", "It's too cold because we're at home."], "answer": 0},
    {"kind": "build", "sentence": "How many eggs do we need?"},
    {"kind": "build", "sentence": "I'd like to be a nurse."},
])
