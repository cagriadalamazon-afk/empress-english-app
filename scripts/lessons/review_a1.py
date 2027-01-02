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



def _t(a, b):
    """Title 'Review: lessons a–b' in every language."""
    return L(f"Review: lessons {a}–{b}", f"Tekrar: ders {a}–{b}", f"Repaso: lecciones {a}–{b}", f"Revisão: lições {a}–{b}",
             f"Wiederholung: Lektionen {a}–{b}", f"Повторение: уроки {a}–{b}", f"Повторення: уроки {a}–{b}")


def C(prompt, options): return {"kind": "choose", "prompt": prompt, "options": options, "answer": 0}
def H(sentence, options): return {"kind": "listen", "sentence": sentence, "options": options, "answer": 0}
def B(sentence): return {"kind": "build", "sentence": sentence}
def F(sentence, wrong, fix): return {"kind": "fix", "sentence": sentence, "wrong": wrong, "fix": fix}
def M(*words): return {"kind": "match", "words": list(words)}


REVIEW_2 = review("a1-r2", 2, _t(5, 8), [
    C("I ___ twenty years old.", ["am", "have", "is"]),
    H("She is thirteen.", ["She is thirteen.", "She is thirty.", "She is three."]),
    C("40 = ___", ["forty", "fourteen", "four"]),
    C("How do you ___ your name?", ["spell", "old", "number"]),
    M("a1-mother", "a1-father", "a1-twenty", "a1-hundred"),
    C("___ is my brother, Leo.", ["This", "These", "They"]),
    C("I ___ got two sisters.", ["have", "has", "am"]),
    C("Have you got a brother? – No, I ___.", ["haven't", "don't", "am not"]),
    F("I have thirty.", 1, "am"),
    B("What's your phone number?"),
    H("I've got one brother.", ["I've got one brother.", "I've got one mother.", "I'm one brother."]),
    B("This is my family."),
])

REVIEW_3 = review("a1-r3", 3, _t(9, 12), [
    C("She ___ got a son.", ["has", "have", "is"]),
    C("___ he got a wife?", ["Has", "Have", "Is"]),
    C("This is Tom. ___ sister is Kate.", ["His", "Her", "Its"]),
    C("This is Kate. ___ husband is Sam.", ["Her", "His", "Their"]),
    C("one child, two ___", ["children", "childs", "childrens"]),
    M("a1-son", "a1-daughter", "a1-grandmother", "a1-woman"),
    C("He is a ___.", ["tall man", "man tall", "talls man"]),
    H("She's young and tall.", ["She's young and tall.", "She's old and tall.", "She's young and short."]),
    F("He have got two daughters.", 1, "has"),
    F("They are olds women.", 2, "old"),
    B("Their names are Mia and Zoe."),
    B("My grandfather is very old."),
])

REVIEW_4 = review("a1-r4", 4, _t(13, 16), [
    C("What's your friend ___? – She's very funny.", ["like", "likes", "is"]),
    C("He is ___ happy.", ["very", "many", "much"]),
    C("Tom is my friend. I like ___.", ["him", "he", "his"]),
    C("My parents? I love ___.", ["them", "they", "their"]),
    C("There ___ two bedrooms.", ["are", "is", "am"]),
    C("___ there a bathroom?", ["Is", "Are", "Has"]),
    C("It's ___ old house.", ["an", "a", "the"]),
    M("a1-kitchen", "a1-bedroom", "a1-chair", "a1-window"),
    H("There are two bedrooms.", ["There are two bedrooms.", "There's a bedroom.", "There are two bathrooms."]),
    F("There are a kitchen.", 1, "is"),
    F("I like she very much.", 2, "her"),
    B("There's a table in the kitchen."),
])

REVIEW_5 = review("a1-r5", 5, _t(17, 20), [
    C("The cat is ___ the couch. (on top)", ["on", "in", "under"]),
    C("The dog is ___ the table. (below)", ["under", "on", "in"]),
    C("___ are my keys. (here)", ["These", "This", "That"]),
    C("___ bag over there is black.", ["That", "This", "These"]),
    C("___ umbrella is this? – It's Sam's.", ["Whose", "Who", "Who's"]),
    M("a1-bag", "a1-phone", "a1-umbrella", "a1-couch"),
    C("I ___ up at seven every day.", ["get", "gets", "getting"]),
    C("I have breakfast ___ eight.", ["at", "in", "on"]),
    H("My cat is on the couch.", ["My cat is on the couch.", "My cat is under the couch.", "My dog is on the couch."]),
    F("This is Kate book.", 2, "Kate's"),
    F("These is my phone.", 0, "This"),
    B("What time do you get up?"),
])

REVIEW_6 = review("a1-r6", 6, _t(21, 24), [
    C("She ___ TV in the evening.", ["watches", "watch", "watchs"]),
    C("He ___ to bed at ten.", ["goes", "go", "gos"]),
    C("___ your sister cook dinner?", ["Does", "Do", "Is"]),
    C("I ___ work on the weekend.", ["don't", "doesn't", "not"]),
    C("0% = ___", ["never", "always", "sometimes"]),
    C("He is ___ happy. (100%)", ["always", "never", "sometimes"]),
    C("___ you like a coffee?", ["Would", "Do", "Are"]),
    M("a1-coffee", "a1-tea", "a1-water", "a2-usually"),
    H("Does he have breakfast?", ["Does he have breakfast?", "Do you have breakfast?", "Does she have breakfast?"]),
    F("She don't cook dinner.", 1, "doesn't"),
    F("He watch TV every day.", 1, "watches"),
    B("I'd like a tea, please."),
])

REVIEW_7 = review("a1-r7", 7, _t(25, 28), [
    C("I'd like ___ salad, please.", ["some", "any", "a"]),
    C("We haven't got ___ juice.", ["any", "some", "a"]),
    C("How much ___ these shoes?", ["are", "is", "am"]),
    C("A hundred dollars? That's ___!", ["expensive", "cheap", "young"]),
    C("___ I pay by card?", ["Can", "Do", "Is"]),
    C("I'd like a ___.", ["blue shirt", "shirt blue", "blues shirt"]),
    C("I love ___.", ["dancing", "dance", "dances"]),
    M("a1-soup", "a1-jacket", "a1-cheap", "a1-music"),
    H("How much is this bag?", ["How much is this bag?", "How much are these bags?", "How many bags?"]),
    F("How much is these glasses?", 2, "are"),
    F("She likes read books.", 2, "reading"),
    B("Can I try it on?"),
])

REVIEW_8 = review("a1-r8", 8, _t(29, 32), [
    C("She ___ play the guitar.", ["can", "cans", "can to"]),
    C("Can you swim? – No, I ___.", ["can't", "don't", "am not"]),
    C("___ left at the traffic lights.", ["Turn", "Turns", "Turning"]),
    C("___ turn right. Turn left!", ["Don't", "No", "Not"]),
    C("The hospital is ___ the park. (across the street)", ["opposite", "on", "under"]),
    C("I ___ eating now.", ["am", "is", "are"]),
    C("He is ___ in the park.", ["running", "runing", "runs"]),
    M("a1-piano", "a2-bus-stop", "a1-bank", "a1-sleep"),
    H("Go straight and turn right.", ["Go straight and turn right.", "Go straight and turn left.", "Turn right and go straight."]),
    F("She cans play tennis.", 1, "can"),
    F("They is sleeping now.", 1, "are"),
    B("Where is the train station?"),
])

REVIEW_9 = review("a1-r9", 9, _t(33, 36), [
    C("What ___ you doing?", ["are", "is", "do"]),
    C("Look! He ___ TV now.", ["is watching", "watches", "watch"]),
    C("We ___ at home last night.", ["were", "was", "are"]),
    C("Were you at work? – No, I ___.", ["wasn't", "weren't", "didn't"]),
    C("Yesterday I ___ shopping.", ["went", "goed", "go"]),
    C("___ you meet Kate yesterday?", ["Did", "Do", "Were"]),
    C("I ___ see you tomorrow.", ["will", "am", "do"]),
    M("a1-yesterday", "a1-tomorrow", "a1-tonight", "a1-rain"),
    H("I was at home last night.", ["I was at home last night.", "I was at work last night.", "I'm at home tonight."]),
    F("They was in the park.", 1, "were"),
    F("I will visits my parents.", 2, "visit"),
    B("What will you do tomorrow?"),
])
