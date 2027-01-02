"""A2 review tests (practice tasks only). Imported by the A2 lesson files."""


def L(en, tr, es, pt, de, ru, uk):
    return {"en": en, "tr": tr, "es": es, "pt": pt, "de": de, "ru": ru, "uk": uk}


def review(rid, number, title, tasks):
    return {"id": rid, "level": "A2", "number": number, "emoji": "🏆", "review": True, "title": title,
            "words": [], "dialogue": [], "check": [], "rule": {}, "table": [], "examples": [],
            "tasks": tasks, "roleplay": [], "story": []}


def _t(a, b):
    return L(f"Review: A2 lessons {a}–{b}", f"Tekrar: A2 ders {a}–{b}", f"Repaso: lecciones A2 {a}–{b}", f"Revisão: lições A2 {a}–{b}",
             f"Wiederholung: A2-Lektionen {a}–{b}", f"Повторение: уроки A2 {a}–{b}", f"Повторення: уроки A2 {a}–{b}")


def C(prompt, options): return {"kind": "choose", "prompt": prompt, "options": options, "answer": 0}
def H(sentence, options): return {"kind": "listen", "sentence": sentence, "options": options, "answer": 0}
def B(sentence): return {"kind": "build", "sentence": sentence}
def F(sentence, wrong, fix): return {"kind": "fix", "sentence": sentence, "wrong": wrong, "fix": fix}
def M(*words): return {"kind": "match", "words": list(words)}


REVIEW_1 = review("a2-r1", 1, _t(1, 4), [
    C("Last summer we ___ to Rome.", ["flew", "flied", "fly"]),
    C("___ you stay in a hotel?", ["Did", "Were", "Do"]),
    C("We didn't ___ any souvenirs.", ["buy", "bought", "buying"]),
    C("At eight I ___ a movie.", ["was watching", "watched", "am watching"]),
    C("What ___ they doing at 9 p.m.?", ["were", "was", "did"]),
    C("I was sleeping when you ___.", ["called", "were calling", "call"]),
    M("a2-airport", "a2-passport", "a2-accident", "a2-thief"),
    H("While we were driving, it started to rain.", ["While we were driving, it started to rain.", "When we drove, it rained.", "While we were driving, it was raining."]),
    F("We didn't went to the beach.", 2, "go"),
    F("They was sleeping at midnight.", 1, "were"),
    B("What did you do there?"),
    B("I was walking to work when it started to rain."),
])

REVIEW_2 = review("a2-r2", 2, _t(5, 8), [
    C("I'm going ___ Spanish.", ["to learn", "learn", "learning"]),
    C("___ you going to travel this summer?", ["Are", "Do", "Will"]),
    C("Look at those clouds! It's ___ rain.", ["going to", "will", "goes to"]),
    C("I'm cold. I ___ close the window.", ["'ll", "am going", "going to"]),
    C("The city is ___ than the village.", ["noisier", "noisyer", "more noisy"]),
    C("The village is ___ than the city.", ["more peaceful", "peacefuler", "most peaceful"]),
    C("My new phone is ___ than my old one.", ["better", "gooder", "more good"]),
    M("a2-travel", "a2-save", "a2-crowded", "a2-modern"),
    H("It's quieter than the city.", ["It's quieter than the city.", "It's quiet in the city.", "It's quieter in the city."]),
    F("He are going to learn Spanish.", 1, "is"),
    F("Istanbul is big than Antalya.", 2, "bigger"),
    B("What are you going to do this weekend?"),
])

REVIEW_3 = review("a2-r3", 3, _t(9, 12), [
    C("It's the ___ river in the world.", ["longest", "longer", "most long"]),
    C("He's the tallest ___ our class.", ["in", "from", "than"]),
    C("It's the ___ museum in the city.", ["most famous", "famousest", "more famous"]),
    C("This is the ___ day of my life!", ["best", "goodest", "better"]),
    C("You ___ drink a lot of water.", ["should", "should to", "shoulds"]),
    C("You have a fever. You ___ go to work.", ["shouldn't", "should", "don't should"]),
    C("I have a headache. What ___ I do?", ["should", "do", "am"]),
    M("a2-island", "a2-tower", "a2-fever", "a2-pharmacy"),
    H("You should see a doctor.", ["You should see a doctor.", "You shouldn't see a doctor.", "You should see a dentist."]),
    F("It's the bigest planet.", 2, "biggest"),
    F("She shoulds stay in bed.", 1, "should"),
    B("Everest is the highest mountain in the world."),
])

REVIEW_4 = review("a2-r4", 4, _t(13, 16), [
    C("She ___ to work on Saturdays.", ["has", "have", "must"]),
    C("It's Sunday. You ___ get up early.", ["don't have to", "mustn't", "has to"]),
    C("It's illegal. You ___ do it.", ["mustn't", "don't have to", "must"]),
    C("You ___ wear a helmet. It's the rule.", ["must", "mustn't", "don't have to"]),
    C("I ___ been to Japan twice.", ["have", "has", "am"]),
    C("Have you ever ___ snow?", ["seen", "saw", "see"]),
    C("Have you done your homework ___?", ["yet", "already", "just"]),
    M("a2-boss", "a2-helmet", "a2-adventure", "a2-already"),
    H("I've never tried it.", ["I've never tried it.", "I've tried it twice.", "I never try it."]),
    F("She have to be on time.", 1, "has"),
    F("I have eat sushi many times.", 2, "eaten"),
    B("Have you ever been to Japan?"),
])

REVIEW_5 = review("a2-r5", 5, _t(17, 20), [
    C("How ___ eggs do we need?", ["many", "much", "lot"]),
    C("How ___ sugar do we need?", ["much", "many", "few"]),
    C("We need a ___ lemons.", ["few", "little", "much"]),
    C("Add a ___ salt.", ["little", "few", "many"]),
    C("I can't drink it. It's ___ hot.", ["too", "enough", "a lot"]),
    C("My coat isn't warm ___.", ["enough", "too", "very"]),
    C("He is ten. He isn't ___ to drive.", ["old enough", "enough old", "too old"]),
    M("a2-sugar", "a2-onion", "a2-windy", "a2-gloves"),
    H("Is your coat warm enough?", ["Is your coat warm enough?", "Is your coat too warm?", "Is your coat new?"]),
    F("How many salt do we need?", 1, "much"),
    F("This soup is to hot.", 3, "too"),
    B("We have only a little sugar."),
])

REVIEW_6 = review("a2-r6", 6, _t(21, 24), [
    C("___ you help me, please?", ["Could", "Should", "Must"]),
    C("Could I use your phone? – ___.", ["Of course", "Yes, I could", "No, you can"]),
    C("When I was a child, I ___ ride a bike.", ["could", "can", "could to"]),
    C("The wifi was bad. I ___ send the message.", ["couldn't", "can't", "didn't could"]),
    C("I want ___ a new job.", ["to find", "finding", "find"]),
    C("She'd like ___ an engineer.", ["to be", "being", "be"]),
    C("I enjoy ___ new people.", ["meeting", "to meet", "meet"]),
    M("a2-app", "a2-laptop", "a2-salary", "a2-retire"),
    H("I couldn't sleep last night.", ["I couldn't sleep last night.", "I could sleep last night.", "I can't sleep at night."]),
    F("Could you helping me, please?", 2, "help"),
    F("He enjoys fly planes.", 2, "flying"),
    B("What would you like to do?"),
])
