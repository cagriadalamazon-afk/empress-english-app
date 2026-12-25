#!/usr/bin/env python3
"""Writes <lang>.lproj/Localizable.strings and InfoPlist.strings for every interface language.

Run: python3 scripts/gen_strings.py EmpressWords/Resources
Each entry: key -> (en, tr, es, pt, de, ru, uk). Formats: %ld for numbers, %@ for text.
"""
import os, sys

LANGS = ["en", "tr", "es", "pt", "de", "ru", "uk"]

S = {
"tab.home": ("Home", "Ana Sayfa", "Inicio", "Início", "Start", "Главная", "Головна"),
"tab.speak": ("Speak", "Söyle", "Habla", "Fale", "Sprechen", "Говори", "Говори"),
"tab.practice": ("Practice", "Alıştırma", "Práctica", "Prática", "Üben", "Практика", "Практика"),
"tab.widgets": ("Widgets", "Widgetlar", "Widgets", "Widgets", "Widgets", "Виджеты", "Віджети"),
"common.continue": ("Continue", "Devam et", "Continuar", "Continuar", "Weiter", "Продолжить", "Продовжити"),
"common.done": ("Done", "Bitti", "Listo", "Concluir", "Fertig", "Готово", "Готово"),
"common.close": ("Close", "Kapat", "Cerrar", "Fechar", "Schließen", "Закрыть", "Закрити"),
"streak.days": ("%ld-day streak", "%ld günlük seri", "Racha de %ld días", "Sequência de %ld dias", "%ld Tage in Folge", "Серия: %ld дн.", "Серія: %ld дн."),

"onb.welcome.title": ("A new English word every time you look at your phone",
    "Telefonuna her baktığında yeni bir İngilizce kelime",
    "Una palabra nueva en inglés cada vez que miras el móvil",
    "Uma palavra nova em inglês toda vez que você olha o celular",
    "Jedes Mal, wenn du aufs Handy schaust, ein neues englisches Wort",
    "Новое английское слово каждый раз, когда смотришь на телефон",
    "Нове англійське слово щоразу, коли дивишся на телефон"),
"onb.welcome.body": ("Learn words on your lock screen, hear them, and say them out loud. First, let's find your level.",
    "Kelimeleri kilit ekranında öğren, dinle ve sesli söyle. Önce seviyeni bulalım.",
    "Aprende palabras en la pantalla de bloqueo, escúchalas y dilas en voz alta. Primero, veamos tu nivel.",
    "Aprenda palavras na tela de bloqueio, ouça e fale em voz alta. Primeiro, vamos descobrir seu nível.",
    "Lerne Wörter auf dem Sperrbildschirm, hör sie dir an und sprich sie laut. Zuerst finden wir dein Niveau.",
    "Учи слова на экране блокировки, слушай и произноси вслух. Сначала определим твой уровень.",
    "Вчи слова на екрані блокування, слухай і вимовляй уголос. Спершу визначимо твій рівень."),
"onb.welcome.start": ("Check my level", "Seviyemi ölç", "Ver mi nivel", "Ver meu nível", "Mein Niveau testen", "Проверить уровень", "Перевірити рівень"),
"onb.test.title": ("Let's check your words", "Kelime bilgini kontrol edelim", "Comprobemos tu vocabulario", "Vamos testar seu vocabulário", "Lass uns deinen Wortschatz prüfen", "Проверим твой словарный запас", "Перевіримо твій словниковий запас"),
"onb.test.progress": ("%ld/%ld words", "%ld/%ld kelime", "%ld/%ld palabras", "%ld/%ld palavras", "%ld/%ld Wörter", "%ld/%ld слов", "%ld/%ld слів"),
"onb.result.score": ("You knew %ld of %ld words", "%ld/%ld kelimeyi bildin", "Sabías %ld de %ld palabras", "Você sabia %ld de %ld palavras", "Du kanntest %ld von %ld Wörtern", "Ты знал(а) %ld из %ld слов", "Ти знав(ла) %ld з %ld слів"),
"onb.result.level": ("Your starting level: %@", "Başlangıç seviyen: %@", "Tu nivel inicial: %@", "Seu nível inicial: %@", "Dein Startniveau: %@", "Твой начальный уровень: %@", "Твій початковий рівень: %@"),
"onb.result.missed": ("You missed words like these. Let's learn them together:",
    "Bu kelimeleri kaçırdın. Hadi birlikte öğrenelim:",
    "Te faltaron palabras como estas. Aprendámoslas juntos:",
    "Você errou palavras como estas. Vamos aprender juntos:",
    "Diese Wörter kanntest du noch nicht. Lernen wir sie zusammen:",
    "Ты не знал(а) такие слова. Давай выучим их вместе:",
    "Ти не знав(ла) такі слова. Вивчімо їх разом:"),
"onb.result.perfect": ("Impressive! You'll find more advanced words in C1.", "Harika! C1 seviyesinde seni daha ileri kelimeler bekliyor.", "¡Impresionante! En C1 encontrarás palabras más avanzadas.", "Impressionante! No C1 você encontra palavras mais avançadas.", "Beeindruckend! In C1 warten noch schwierigere Wörter.", "Отлично! На уровне C1 тебя ждут более сложные слова.", "Чудово! На рівні C1 на тебе чекають складніші слова."),
"onb.counter.title": ("You can grow your vocabulary.", "Kelime dağarcığını geliştirebilirsin.", "Puedes ampliar tu vocabulario.", "Você pode ampliar seu vocabulário.", "Du kannst deinen Wortschatz erweitern.", "Ты можешь расширить словарный запас.", "Ти можеш розширити словниковий запас."),
"onb.counter.words": ("words from A1 to C1", "kelime, A1'den C1'e", "palabras de A1 a C1", "palavras do A1 ao C1", "Wörter von A1 bis C1", "слов от A1 до C1", "слів від A1 до C1"),
"onb.counter.body": ("Add the widget to your lock screen and learn a new word every time you look at it.",
    "Widget'ı kilit ekranına ekle, her baktığında yeni bir kelime öğren.",
    "Añade el widget a la pantalla de bloqueo y aprende una palabra cada vez que la mires.",
    "Adicione o widget à tela de bloqueio e aprenda uma palavra cada vez que olhar.",
    "Füge das Widget zum Sperrbildschirm hinzu und lerne bei jedem Blick ein neues Wort.",
    "Добавь виджет на экран блокировки и учи новое слово при каждом взгляде.",
    "Додай віджет на екран блокування й вивчай нове слово щоразу, як глянеш."),
"onb.counter.start": ("Start learning", "Öğrenmeye başla", "Empezar a aprender", "Começar a aprender", "Jetzt lernen", "Начать учиться", "Почати навчання"),
"onb.trial.days": ("%ld days", "%ld gün", "%ld días", "%ld dias", "%ld Tage", "%ld дней", "%ld днів"),
"onb.trial.free": ("Free!", "Ücretsiz!", "¡Gratis!", "Grátis!", "Gratis!", "Бесплатно!", "Безкоштовно!"),
"onb.trial.body": ("Try every level, the speaking check and all practice stages.", "Tüm seviyeleri, telaffuz kontrolünü ve bütün alıştırmaları dene.", "Prueba todos los niveles, la práctica de pronunciación y todas las etapas.", "Experimente todos os níveis, a checagem de pronúncia e todas as etapas.", "Teste alle Niveaus, die Aussprache-Prüfung und alle Übungsstufen.", "Попробуй все уровни, проверку произношения и все этапы практики.", "Спробуй усі рівні, перевірку вимови та всі етапи практики."),

"home.wordOfHour": ("Word of the hour", "Saatin kelimesi", "Palabra de la hora", "Palavra da hora", "Wort der Stunde", "Слово часа", "Слово години"),
"home.card": ("%ld of %ld", "%ld / %ld", "%ld de %ld", "%ld de %ld", "%ld von %ld", "%ld из %ld", "%ld з %ld"),
"home.save": ("Save", "Kaydet", "Guardar", "Salvar", "Merken", "Сохранить", "Зберегти"),
"home.saved": ("Saved", "Kaydedildi", "Guardada", "Salva", "Gemerkt", "Сохранено", "Збережено"),
"home.previous": ("Previous word", "Önceki kelime", "Palabra anterior", "Palavra anterior", "Vorheriges Wort", "Предыдущее слово", "Попереднє слово"),
"home.next": ("Next word", "Sonraki kelime", "Siguiente palabra", "Próxima palavra", "Nächstes Wort", "Следующее слово", "Наступне слово"),
"home.locked": ("%@ words are part of Premium. Unlock them to see every card and practise speaking.",
    "%@ kelimeleri Premium'da. Tüm kartları görmek ve telaffuz çalışmak için kilidi aç.",
    "Las palabras %@ son parte de Premium. Desbloquéalas para ver todas las tarjetas y practicar.",
    "As palavras %@ fazem parte do Premium. Desbloqueie para ver todos os cartões e praticar.",
    "%@-Wörter gehören zu Premium. Schalte sie frei, um alle Karten zu sehen und zu üben.",
    "Слова уровня %@ входят в Premium. Открой их, чтобы видеть все карточки и тренировать произношение.",
    "Слова рівня %@ входять до Premium. Відкрий їх, щоб бачити всі картки й тренувати вимову."),
"word.definition": ("DEFINITION", "TANIM", "DEFINICIÓN", "DEFINIÇÃO", "DEFINITION", "ОПРЕДЕЛЕНИЕ", "ВИЗНАЧЕННЯ"),
"word.example": ("EXAMPLE", "ÖRNEK CÜMLE", "EJEMPLO", "EXEMPLO", "BEISPIEL", "ПРИМЕР", "ПРИКЛАД"),
"word.listen": ("Listen", "Dinle", "Escuchar", "Ouvir", "Anhören", "Слушать", "Слухати"),
"word.listenSlow": ("Listen slowly", "Yavaş dinle", "Escuchar despacio", "Ouvir devagar", "Langsam anhören", "Слушать медленно", "Слухати повільно"),

"say.button": ("Say it", "Söyle", "Dilo", "Fale", "Sag es", "Скажи", "Скажи"),
"say.listening": ("Listening…", "Dinliyorum…", "Escuchando…", "Ouvindo…", "Ich höre zu…", "Слушаю…", "Слухаю…"),
"say.correct": ("Great pronunciation!", "Harika telaffuz!", "¡Muy buena pronunciación!", "Ótima pronúncia!", "Super ausgesprochen!", "Отличное произношение!", "Чудова вимова!"),
"say.tryAgain": ("Listen and try again", "Dinle ve tekrar dene", "Escucha e inténtalo otra vez", "Ouça e tente de novo", "Hör zu und versuch es noch mal", "Послушай и попробуй ещё раз", "Послухай і спробуй ще раз"),
"say.heard": ("We heard: “%@”", "Duyduğumuz: “%@”", "Oímos: “%@”", "Ouvimos: “%@”", "Wir haben gehört: „%@“", "Мы услышали: «%@»", "Ми почули: «%@»"),
"say.permission": ("Allow the microphone and speech recognition in Settings to use this.", "Bunu kullanmak için Ayarlar'da mikrofona ve konuşma tanımaya izin ver.", "Permite el micrófono y el reconocimiento de voz en Ajustes para usar esto.", "Permita o microfone e o reconhecimento de fala nos Ajustes para usar isso.", "Erlaube Mikrofon und Spracherkennung in den Einstellungen, um das zu nutzen.", "Разреши микрофон и распознавание речи в Настройках.", "Дозволь мікрофон і розпізнавання мовлення в Параметрах."),
"say.unavailable": ("Speech recognition is not available right now. Check your internet connection.", "Konuşma tanıma şu an kullanılamıyor. İnternet bağlantını kontrol et.", "El reconocimiento de voz no está disponible ahora. Revisa tu conexión.", "O reconhecimento de fala não está disponível agora. Verifique sua conexão.", "Spracherkennung ist gerade nicht verfügbar. Prüfe deine Internetverbindung.", "Распознавание речи сейчас недоступно. Проверь подключение к интернету.", "Розпізнавання мовлення зараз недоступне. Перевір інтернет."),

"speak.current": ("Current streak", "Mevcut seri", "Racha actual", "Sequência atual", "Aktuelle Serie", "Текущая серия", "Поточна серія"),
"speak.best": ("Best streak", "En iyi seri", "Mejor racha", "Melhor sequência", "Beste Serie", "Лучшая серия", "Найкраща серія"),
"speak.title": ("How many words can you say right in a row?", "Kaç kelimeyi art arda doğru telaffuz edebilirsin?", "¿Cuántas palabras puedes pronunciar bien seguidas?", "Quantas palavras você consegue falar certo em sequência?", "Wie viele Wörter schaffst du hintereinander richtig?", "Сколько слов подряд ты произнесёшь правильно?", "Скільки слів поспіль ти вимовиш правильно?"),
"speak.step1": ("Say", "Söyle", "Di", "Fale", "Sprich", "Скажи", "Скажи"),
"speak.step1.sub": ("Read the word out loud", "Kelimeyi sesli oku", "Lee la palabra en voz alta", "Leia a palavra em voz alta", "Lies das Wort laut", "Прочитай слово вслух", "Прочитай слово вголос"),
"speak.step2": ("Listen", "Dinle", "Escucha", "Ouça", "Hör zu", "Слушай", "Слухай"),
"speak.step2.sub": ("Hear the right sound", "Doğru telaffuzu dinle", "Oye cómo suena", "Ouça a pronúncia certa", "Hör die richtige Aussprache", "Услышь правильное звучание", "Почуй правильну вимову"),
"speak.step3": ("Check", "Kontrol et", "Comprueba", "Confira", "Prüfe", "Проверь", "Перевір"),
"speak.step3.sub": ("Did you say it right?", "Doğru söyledin mi?", "¿Lo dijiste bien?", "Você falou certo?", "Hast du es richtig gesagt?", "Правильно ли ты сказал(а)?", "Чи правильно ти сказав(ла)?"),
"speak.start": ("Start the challenge", "Meydan okumaya başla", "Empezar el reto", "Começar o desafio", "Challenge starten", "Начать испытание", "Почати виклик"),
"speak.newRound": ("Start again", "Yeniden başla", "Empezar de nuevo", "Recomeçar", "Neu starten", "Начать заново", "Почати знову"),
"speak.freeNote": ("Free: A1 and A2 words. Premium adds every level.", "Ücretsiz: A1 ve A2 kelimeleri. Premium tüm seviyeleri açar.", "Gratis: palabras A1 y A2. Premium añade todos los niveles.", "Grátis: palavras A1 e A2. O Premium libera todos os níveis.", "Gratis: A1- und A2-Wörter. Premium schaltet alle Niveaus frei.", "Бесплатно: слова A1 и A2. Premium открывает все уровни.", "Безкоштовно: слова A1 і A2. Premium відкриває всі рівні."),

"practice.mistakes": ("Review mistakes", "Hatalarını tekrar et", "Repasar errores", "Revisar erros", "Fehler wiederholen", "Повторить ошибки", "Повторити помилки"),
"practice.saved": ("Saved words", "Kaydettiğin kelimeler", "Palabras guardadas", "Palavras salvas", "Gemerkte Wörter", "Сохранённые слова", "Збережені слова"),
"practice.noMistakes": ("No mistakes to review. Words you get wrong in a quiz will appear here.", "Tekrar edilecek hata yok. Testlerde yanlış yaptığın kelimeler burada görünür.", "No hay errores que repasar. Las palabras que falles aparecerán aquí.", "Nenhum erro para revisar. As palavras que você errar aparecem aqui.", "Keine Fehler zum Wiederholen. Falsche Wörter aus den Tests erscheinen hier.", "Ошибок нет. Слова, в которых ты ошибёшься, появятся здесь.", "Помилок немає. Слова, у яких ти помилишся, з'являться тут."),
"practice.noSaved": ("No saved words yet. Tap Save on any word card.", "Henüz kaydedilmiş kelime yok. Bir kelime kartında Kaydet'e dokun.", "Aún no hay palabras guardadas. Toca Guardar en una tarjeta.", "Nenhuma palavra salva ainda. Toque em Salvar em um cartão.", "Noch keine gemerkten Wörter. Tippe auf einer Karte auf Merken.", "Пока нет сохранённых слов. Нажми «Сохранить» на карточке.", "Ще немає збережених слів. Натисни «Зберегти» на картці."),
"practice.quizSaved": ("Quiz my saved words", "Kaydettiğim kelimelerle test", "Ponerme a prueba con mis palabras", "Testar minhas palavras salvas", "Meine gemerkten Wörter abfragen", "Тест по сохранённым словам", "Тест зі збережених слів"),
"practice.stage": ("Stage %ld", "Seviye %ld", "Etapa %ld", "Etapa %ld", "Stufe %ld", "Этап %ld", "Етап %ld"),
"practice.words": ("%ld words", "%ld kelime", "%ld palabras", "%ld palavras", "%ld Wörter", "%ld слов", "%ld слів"),

"quiz.whatMeans": ("What does it mean?", "ne anlama gelir?", "¿Qué significa?", "O que significa?", "Was bedeutet das?", "Что это значит?", "Що це означає?"),
"quiz.whichWord": ("Which English word is it?", "Bu hangi İngilizce kelime?", "¿Qué palabra en inglés es?", "Qual é a palavra em inglês?", "Welches englische Wort ist das?", "Какое это английское слово?", "Яке це англійське слово?"),
"quiz.whichHeard": ("Which word did you hear?", "Hangi kelimeyi duydun?", "¿Qué palabra oíste?", "Qual palavra você ouviu?", "Welches Wort hast du gehört?", "Какое слово ты услышал(а)?", "Яке слово ти почув(ла)?"),
"quiz.notQuite": ("Not quite.", "Tam değil.", "Casi.", "Quase.", "Nicht ganz.", "Не совсем.", "Не зовсім."),
"quiz.progress": ("Question %ld of %ld", "Soru %ld / %ld", "Pregunta %ld de %ld", "Pergunta %ld de %ld", "Frage %ld von %ld", "Вопрос %ld из %ld", "Питання %ld з %ld"),
"quiz.score": ("%ld / %ld correct", "%ld / %ld doğru", "%ld / %ld correctas", "%ld / %ld certas", "%ld / %ld richtig", "%ld / %ld верно", "%ld / %ld правильно"),
"quiz.passed": ("Stage passed! The next stage is open.", "Seviye geçildi! Sonraki seviye açıldı.", "¡Etapa superada! La siguiente está abierta.", "Etapa concluída! A próxima foi liberada.", "Stufe geschafft! Die nächste ist offen.", "Этап пройден! Следующий открыт.", "Етап пройдено! Наступний відкрито."),
"quiz.needMore": ("Get %ld or more right to open the next stage.", "Sonraki seviyeyi açmak için en az %ld doğru yap.", "Acierta %ld o más para abrir la siguiente etapa.", "Acerte %ld ou mais para liberar a próxima etapa.", "Schaffe %ld oder mehr, um die nächste Stufe zu öffnen.", "Ответь верно на %ld или больше, чтобы открыть следующий этап.", "Дай %ld чи більше правильних відповідей, щоб відкрити наступний етап."),
"quiz.again": ("Try again", "Tekrar dene", "Intentar de nuevo", "Tentar de novo", "Noch einmal", "Ещё раз", "Ще раз"),

"widgets.title": ("Where do you want your words?", "Kelimeleri nereye eklemek istersin?", "¿Dónde quieres tus palabras?", "Onde você quer suas palavras?", "Wo möchtest du deine Wörter sehen?", "Где показывать слова?", "Де показувати слова?"),
"widgets.subtitle": ("Pick the lock screen or the home screen. The word changes every hour.", "Kilit ekranını veya ana ekranı seç. Kelime her saat değişir.", "Elige la pantalla de bloqueo o la de inicio. La palabra cambia cada hora.", "Escolha a tela de bloqueio ou a tela inicial. A palavra muda a cada hora.", "Wähle Sperrbildschirm oder Home-Bildschirm. Das Wort wechselt jede Stunde.", "Выбери экран блокировки или домашний экран. Слово меняется каждый час.", "Обери екран блокування або домашній екран. Слово змінюється щогодини."),
"widgets.lock": ("Lock Screen widgets", "Kilit Ekranı widgetları", "Widgets de bloqueo", "Widgets da tela de bloqueio", "Sperrbildschirm-Widgets", "Виджеты экрана блокировки", "Віджети екрана блокування"),
"widgets.home": ("Home Screen widgets", "Ana Ekran widgetları", "Widgets de inicio", "Widgets da tela inicial", "Home-Bildschirm-Widgets", "Виджеты домашнего экрана", "Віджети домашнього екрана"),
"widgets.how": ("How to add", "Nasıl eklenir", "Cómo añadirlo", "Como adicionar", "So geht's", "Как добавить", "Як додати"),
"widgets.tip": ("Tap the widget to open that word in the app.", "Widget'a dokunarak o kelimeyi uygulamada aç.", "Toca el widget para abrir esa palabra en la app.", "Toque no widget para abrir a palavra no app.", "Tippe auf das Widget, um das Wort in der App zu öffnen.", "Нажми на виджет, чтобы открыть это слово в приложении.", "Натисни на віджет, щоб відкрити це слово в застосунку."),
"widgets.configure": ("Long-press the widget and tap Edit Widget to choose your language and level.", "Widget'a basılı tut ve Widget'ı Düzenle'ye dokunarak dilini ve seviyeni seç.", "Mantén pulsado el widget y toca Editar widget para elegir idioma y nivel.", "Toque e segure o widget e toque em Editar Widget para escolher idioma e nível.", "Halte das Widget gedrückt und tippe auf Widget bearbeiten, um Sprache und Niveau zu wählen.", "Удерживай виджет и нажми «Изменить виджет», чтобы выбрать язык и уровень.", "Утримуй віджет і натисни «Редагувати віджет», щоб вибрати мову та рівень."),
"widgets.lock.1": ("Lock your iPhone, then touch and hold the Lock Screen.", "iPhone'unu kilitle, sonra kilit ekranına basılı tut.", "Bloquea el iPhone y mantén pulsada la pantalla de bloqueo.", "Bloqueie o iPhone e toque e segure a tela de bloqueio.", "Sperre dein iPhone und halte den Sperrbildschirm gedrückt.", "Заблокируй iPhone и удерживай экран блокировки.", "Заблокуй iPhone і утримуй екран блокування."),
"widgets.lock.2": ("Tap Customize, then choose Lock Screen.", "Özelleştir'e dokun, sonra Kilit Ekranı'nı seç.", "Toca Personalizar y elige Pantalla de bloqueo.", "Toque em Personalizar e escolha Tela Bloqueada.", "Tippe auf Anpassen und wähle Sperrbildschirm.", "Нажми «Настроить» и выбери «Экран блокировки».", "Натисни «Налаштувати» й вибери «Екран блокування»."),
"widgets.lock.3": ("Tap the box under the clock, then find Empress Words.", "Saatin altındaki kutuya dokun ve Empress Words'ü bul.", "Toca el recuadro bajo el reloj y busca Empress Words.", "Toque na caixa abaixo do relógio e procure Empress Words.", "Tippe auf das Feld unter der Uhr und suche Empress Words.", "Нажми на поле под часами и найди Empress Words.", "Натисни на поле під годинником і знайди Empress Words."),
"widgets.lock.4": ("Tap the widget to add it, then tap Done.", "Eklemek için widget'a dokun, sonra Bitti'ye dokun.", "Toca el widget para añadirlo y luego OK.", "Toque no widget para adicionar e depois em OK.", "Tippe auf das Widget, um es hinzuzufügen, dann auf Fertig.", "Нажми на виджет, чтобы добавить, затем «Готово».", "Натисни на віджет, щоб додати, потім «Готово»."),
"widgets.home.1": ("Touch and hold an empty spot on your Home Screen.", "Ana ekranında boş bir yere basılı tut.", "Mantén pulsado un espacio vacío de la pantalla de inicio.", "Toque e segure um espaço vazio da tela inicial.", "Halte eine freie Stelle auf dem Home-Bildschirm gedrückt.", "Удерживай пустое место на домашнем экране.", "Утримуй порожнє місце на домашньому екрані."),
"widgets.home.2": ("Tap Edit in the top corner, then Add Widget.", "Üst köşedeki Düzenle'ye, sonra Widget Ekle'ye dokun.", "Toca Editar arriba y luego Añadir widget.", "Toque em Editar no canto superior e depois em Adicionar Widget.", "Tippe oben auf Bearbeiten und dann auf Widget hinzufügen.", "Нажми «Править» вверху, затем «Добавить виджет».", "Натисни «Змінити» вгорі, потім «Додати віджет»."),
"widgets.home.3": ("Search for Empress Words and pick a size.", "Empress Words'ü ara ve bir boyut seç.", "Busca Empress Words y elige un tamaño.", "Procure Empress Words e escolha um tamanho.", "Suche Empress Words und wähle eine Größe.", "Найди Empress Words и выбери размер.", "Знайди Empress Words і вибери розмір."),
"widgets.home.4": ("Tap Add Widget, place it, then tap Done.", "Widget Ekle'ye dokun, yerleştir ve Bitti'ye dokun.", "Toca Añadir widget, colócalo y toca OK.", "Toque em Adicionar Widget, posicione e toque em OK.", "Tippe auf Widget hinzufügen, platziere es und tippe auf Fertig.", "Нажми «Добавить виджет», размести и нажми «Готово».", "Натисни «Додати віджет», розмісти й натисни «Готово»."),

"paywall.title": ("Unlock everything", "Tüm özellikleri aç", "Desbloquéalo todo", "Desbloqueie tudo", "Alles freischalten", "Открой всё", "Відкрий усе"),
"paywall.unlock": ("Unlock Premium", "Premium'u aç", "Desbloquear Premium", "Desbloquear Premium", "Premium freischalten", "Открыть Premium", "Відкрити Premium"),
"paywall.f1": ("All %ld words, A1 to C1", "A1'den C1'e %ld kelimenin tamamı", "Las %ld palabras, de A1 a C1", "Todas as %ld palavras, do A1 ao C1", "Alle %ld Wörter, A1 bis C1", "Все %ld слов, от A1 до C1", "Усі %ld слів, від A1 до C1"),
"paywall.f2": ("Pronunciation check on every word", "Her kelimede telaffuz kontrolü", "Pronunciación revisada en cada palabra", "Checagem de pronúncia em cada palavra", "Aussprache-Prüfung bei jedem Wort", "Проверка произношения каждого слова", "Перевірка вимови кожного слова"),
"paywall.f3": ("All 10 practice stages", "10 alıştırma seviyesinin tamamı", "Las 10 etapas de práctica", "Todas as 10 etapas de prática", "Alle 10 Übungsstufen", "Все 10 этапов практики", "Усі 10 етапів практики"),
"paywall.f4": ("Saved words and mistake review", "Kaydedilen kelimeler ve hata tekrarı", "Palabras guardadas y repaso de errores", "Palavras salvas e revisão de erros", "Gemerkte Wörter und Fehler-Wiederholung", "Сохранённые слова и работа над ошибками", "Збережені слова й робота над помилками"),
"paywall.today": ("Today", "Bugün", "Hoy", "Hoje", "Heute", "Сегодня", "Сьогодні"),
"paywall.todaySub": ("Full access, free for %ld days", "Tam erişim, %ld gün ücretsiz", "Acceso total, gratis %ld días", "Acesso total, grátis por %ld dias", "Voller Zugriff, %ld Tage gratis", "Полный доступ, %ld дней бесплатно", "Повний доступ, %ld днів безкоштовно"),
"paywall.reminder": ("We'll remind you", "Sana hatırlatalım", "Te lo recordamos", "Nós avisamos você", "Wir erinnern dich", "Мы напомним", "Ми нагадаємо"),
"paywall.reminderSub": ("Two days before your trial ends", "Deneme süren bitmeden iki gün önce", "Dos días antes de que acabe la prueba", "Dois dias antes do fim do teste", "Zwei Tage vor Ende des Tests", "За два дня до конца пробного периода", "За два дні до кінця пробного періоду"),
"paywall.billing": ("Your subscription starts", "Aboneliğin başlar", "Empieza tu suscripción", "Sua assinatura começa", "Dein Abo beginnt", "Начинается подписка", "Починається підписка"),
"paywall.yearly": ("Yearly", "Yıllık", "Anual", "Anual", "Jährlich", "Годовая", "Річна"),
"paywall.weekly": ("Weekly", "Haftalık", "Semanal", "Semanal", "Wöchentlich", "Недельная", "Тижнева"),
"paywall.best": ("Best value", "En iyi fiyat", "Mejor precio", "Melhor preço", "Bester Preis", "Выгоднее всего", "Найвигідніше"),
"paywall.perWeek": ("only %@ a week", "haftalık sadece %@", "solo %@ por semana", "só %@ por semana", "nur %@ pro Woche", "всего %@ в неделю", "лише %@ на тиждень"),
"paywall.weeklySub": ("billed every week", "her hafta ödenir", "se cobra cada semana", "cobrado toda semana", "wöchentlich berechnet", "оплата каждую неделю", "оплата щотижня"),
"paywall.perYearShort": ("per year", "yıllık", "al año", "por ano", "pro Jahr", "в год", "на рік"),
"paywall.perWeekShort": ("per week", "haftalık", "por semana", "por semana", "pro Woche", "в неделю", "на тиждень"),
"paywall.startTrial": ("Start free trial", "Ücretsiz dene", "Empezar prueba gratis", "Começar teste grátis", "Gratis testen", "Попробовать бесплатно", "Спробувати безкоштовно"),
"paywall.continue": ("Continue", "Devam et", "Continuar", "Continuar", "Weiter", "Продолжить", "Продовжити"),
"paywall.terms": ("%@ %@. Renews automatically. Cancel anytime in Settings.", "%@ %@. Otomatik yenilenir. İstediğin zaman Ayarlar'dan iptal edebilirsin.", "%@ %@. Se renueva automáticamente. Cancela cuando quieras en Ajustes.", "%@ %@. Renova automaticamente. Cancele quando quiser nos Ajustes.", "%@ %@. Verlängert sich automatisch. Jederzeit in den Einstellungen kündbar.", "%@ %@. Продлевается автоматически. Отменить можно в Настройках.", "%@ %@. Поновлюється автоматично. Скасувати можна в Параметрах."),
"paywall.termsTrial": ("Free for %ld days, then %@ %@. Renews automatically. Cancel anytime in Settings.", "%ld gün ücretsiz, sonra %@ %@. Otomatik yenilenir. İstediğin zaman Ayarlar'dan iptal edebilirsin.", "Gratis %ld días, luego %@ %@. Se renueva automáticamente. Cancela cuando quieras en Ajustes.", "Grátis por %ld dias, depois %@ %@. Renova automaticamente. Cancele quando quiser nos Ajustes.", "%ld Tage gratis, dann %@ %@. Verlängert sich automatisch. Jederzeit kündbar.", "%ld дней бесплатно, затем %@ %@. Продлевается автоматически. Отменить можно в Настройках.", "%ld днів безкоштовно, потім %@ %@. Поновлюється автоматично. Скасувати можна в Параметрах."),
"paywall.privacy": ("Privacy", "Gizlilik", "Privacidad", "Privacidade", "Datenschutz", "Конфиденциальность", "Конфіденційність"),
"paywall.termsLink": ("Terms", "Koşullar", "Términos", "Termos", "Bedingungen", "Условия", "Умови"),
"paywall.restore": ("Restore", "Geri yükle", "Restaurar", "Restaurar", "Wiederherstellen", "Восстановить", "Відновити"),
"paywall.loading": ("Loading prices…", "Fiyatlar yükleniyor…", "Cargando precios…", "Carregando preços…", "Preise werden geladen…", "Загрузка цен…", "Завантаження цін…"),
"paywall.retry": ("Try again", "Tekrar dene", "Reintentar", "Tentar de novo", "Erneut versuchen", "Повторить", "Повторити"),
"paywall.trialEnding": ("Your free trial ends in 2 days. Cancel in Settings if you don't want to continue.", "Ücretsiz denemen 2 gün sonra bitiyor. Devam etmek istemiyorsan Ayarlar'dan iptal et.", "Tu prueba gratis termina en 2 días. Cancela en Ajustes si no quieres seguir.", "Seu teste grátis termina em 2 dias. Cancele nos Ajustes se não quiser continuar.", "Dein Gratis-Test endet in 2 Tagen. Kündige in den Einstellungen, wenn du nicht weitermachen willst.", "Пробный период закончится через 2 дня. Отмени в Настройках, если не хочешь продолжать.", "Пробний період закінчиться через 2 дні. Скасуй у Параметрах, якщо не хочеш продовжувати."),

"settings.title": ("Settings", "Ayarlar", "Ajustes", "Ajustes", "Einstellungen", "Настройки", "Налаштування"),
"settings.language": ("Language", "Dil", "Idioma", "Idioma", "Sprache", "Язык", "Мова"),
"settings.level": ("My level", "Seviyem", "Mi nivel", "Meu nível", "Mein Niveau", "Мой уровень", "Мій рівень"),
"settings.reminder": ("Daily word", "Günün kelimesi", "Palabra del día", "Palavra do dia", "Wort des Tages", "Слово дня", "Слово дня"),
"settings.reminderOn": ("Daily reminder", "Günlük hatırlatma", "Recordatorio diario", "Lembrete diário", "Tägliche Erinnerung", "Ежедневное напоминание", "Щоденне нагадування"),
"settings.sounds": ("Sounds", "Sesler", "Sonidos", "Sons", "Töne", "Звуки", "Звуки"),
"settings.soundsOn": ("Right/wrong answer sounds", "Doğru/yanlış cevap sesi", "Sonido de acierto/error", "Som de acerto/erro", "Ton bei richtig/falsch", "Звук верного/неверного ответа", "Звук правильної/неправильної відповіді"),
"settings.autoPlay": ("Read words aloud automatically", "Kelimeyi otomatik seslendir", "Leer las palabras en voz alta", "Ler as palavras em voz alta", "Wörter automatisch vorlesen", "Автоматически озвучивать слова", "Автоматично озвучувати слова"),
"tab.picture": ("Pictures", "Resim", "Imágenes", "Imagens", "Bilder", "Картинки", "Картинки"),
"picture.cards": ("Picture cards", "Resimli kartlar", "Tarjetas", "Cartões", "Bildkarten", "Карточки", "Картки"),
"picture.photo": ("From a photo", "Fotoğraftan", "Desde una foto", "De uma foto", "Aus einem Foto", "По фото", "З фото"),
"picture.tapToFlip": ("Tap to flip the card", "Kartı çevirmek için dokun", "Toca para girar la tarjeta", "Toque para virar o cartão", "Tippen zum Umdrehen", "Нажми, чтобы перевернуть", "Натисни, щоб перевернути"),
"picture.takePhoto": ("Take photo", "Fotoğraf çek", "Hacer foto", "Tirar foto", "Foto machen", "Сфотографировать", "Сфотографувати"),
"picture.choosePhoto": ("Choose photo", "Fotoğraf seç", "Elegir foto", "Escolher foto", "Foto wählen", "Выбрать фото", "Вибрати фото"),
"picture.photoHint": ("Take a photo of anything around you. You'll see the English words for what's in it.", "Etrafındaki herhangi bir şeyin fotoğrafını çek. İçindeki şeylerin İngilizcesini göreceksin.", "Haz una foto de lo que te rodea y verás las palabras en inglés.", "Tire uma foto de algo ao seu redor e veja as palavras em inglês.", "Fotografiere etwas um dich herum und sieh die englischen Wörter dazu.", "Сфотографируй что угодно вокруг — увидишь английские слова.", "Сфотографуй будь-що навколо — побачиш англійські слова."),
"picture.looking": ("Looking at your photo…", "Fotoğrafa bakılıyor…", "Mirando tu foto…", "Analisando sua foto…", "Foto wird angesehen…", "Смотрим фото…", "Дивимося фото…"),
"picture.nothingFound": ("Nothing found. Try a clearer photo of one object.", "Bir şey bulunamadı. Tek bir nesnenin daha net fotoğrafını dene.", "No se encontró nada. Prueba una foto más clara de un objeto.", "Nada encontrado. Tente uma foto mais nítida de um objeto.", "Nichts gefunden. Versuch ein klareres Foto eines Gegenstands.", "Ничего не найдено. Попробуй чёткое фото одного предмета.", "Нічого не знайдено. Спробуй чітке фото одного предмета."),
"picture.inList": ("Open word card", "Kelime kartını aç", "Abrir tarjeta", "Abrir cartão", "Wortkarte öffnen", "Открыть карточку", "Відкрити картку"),
"picture.translate": ("Translate", "Çevir", "Traducir", "Traduzir", "Übersetzen", "Перевести", "Перекласти"),
"practice.review": ("Time to review", "Tekrar zamanı", "Hora de repasar", "Hora de revisar", "Zeit zum Wiederholen", "Время повторить", "Час повторити"),
"practice.reviewCount": ("%ld words are waiting", "%ld kelime seni bekliyor", "%ld palabras te esperan", "%ld palavras esperando", "%ld Wörter warten", "Ждут слов: %ld", "Чекають слів: %ld"),
"practice.reviewNone": ("Nothing due now. Words you practise come back here at the right time.", "Şimdilik tekrar yok. Çalıştığın kelimeler doğru zamanda buraya geri gelir.", "Nada pendiente. Las palabras que practicas vuelven aquí a su tiempo.", "Nada pendente. As palavras praticadas voltam aqui na hora certa.", "Gerade nichts fällig. Geübte Wörter kommen zur richtigen Zeit zurück.", "Пока нечего повторять. Слова вернутся сюда вовремя.", "Поки нічого повторювати. Слова повернуться сюди вчасно."),
"practice.noReview": ("No words to review right now. Come back later!", "Şu an tekrar edilecek kelime yok. Sonra tekrar gel!", "No hay palabras para repasar ahora. ¡Vuelve más tarde!", "Nenhuma palavra para revisar agora. Volte depois!", "Gerade nichts zu wiederholen. Komm später wieder!", "Сейчас нечего повторять. Загляни позже!", "Зараз нічого повторювати. Зазирни пізніше!"),
"settings.reminderAt": ("Time: %@", "Saat: %@", "Hora: %@", "Hora: %@", "Uhrzeit: %@", "Время: %@", "Час: %@"),
"settings.premium": ("Premium", "Premium", "Premium", "Premium", "Premium", "Premium", "Premium"),
"settings.premiumActive": ("Premium is active", "Premium aktif", "Premium activo", "Premium ativo", "Premium ist aktiv", "Premium активен", "Premium активний"),
"settings.manage": ("Manage subscription", "Aboneliği yönet", "Gestionar suscripción", "Gerenciar assinatura", "Abo verwalten", "Управлять подпиской", "Керувати підпискою"),
"settings.about": ("About", "Hakkında", "Información", "Sobre", "Info", "О приложении", "Про застосунок"),
"settings.support": ("Help and support", "Yardım ve destek", "Ayuda y soporte", "Ajuda e suporte", "Hilfe und Support", "Помощь и поддержка", "Допомога й підтримка"),
"settings.reset": ("Reset my progress", "İlerlememi sıfırla", "Restablecer mi progreso", "Redefinir meu progresso", "Fortschritt zurücksetzen", "Сбросить прогресс", "Скинути прогрес"),
"settings.resetConfirm": ("This deletes your saved words, mistakes and streaks.", "Bu işlem kaydettiğin kelimeleri, hatalarını ve serilerini siler.", "Esto borra tus palabras guardadas, errores y rachas.", "Isso apaga suas palavras salvas, erros e sequências.", "Das löscht gemerkte Wörter, Fehler und Serien.", "Будут удалены сохранённые слова, ошибки и серии.", "Буде видалено збережені слова, помилки та серії."),
"reminder.title": ("Word of the day", "Günün kelimesi", "Palabra del día", "Palavra do dia", "Wort des Tages", "Слово дня", "Слово дня"),
}

INFO = {
"NSMicrophoneUsageDescription": ("Empress Words listens when you say a word, so it can check your pronunciation.",
    "Empress Words, telaffuzunu kontrol etmek için bir kelimeyi söylediğinde seni dinler.",
    "Empress Words te escucha cuando dices una palabra para revisar tu pronunciación.",
    "O Empress Words ouve você dizer uma palavra para checar sua pronúncia.",
    "Empress Words hört zu, wenn du ein Wort sagst, um deine Aussprache zu prüfen.",
    "Empress Words слушает, как ты произносишь слово, чтобы проверить произношение.",
    "Empress Words слухає, як ти вимовляєш слово, щоб перевірити вимову."),
"NSCameraUsageDescription": ("Empress Words looks at your photo to show the English words for the things in it.",
    "Empress Words, fotoğraftaki şeylerin İngilizcesini göstermek için fotoğrafına bakar.",
    "Empress Words mira tu foto para mostrarte en inglés las cosas que aparecen.",
    "Empress Words analisa sua foto para mostrar em inglês as coisas que aparecem nela.",
    "Empress Words sieht sich dein Foto an, um die englischen Wörter dafür zu zeigen.",
    "Empress Words смотрит фото, чтобы показать английские слова для предметов на нём.",
    "Empress Words дивиться фото, щоб показати англійські слова для предметів на ньому."),
"NSSpeechRecognitionUsageDescription": ("Empress Words turns your spoken word into text to check your pronunciation.",
    "Empress Words, telaffuzunu kontrol etmek için söylediğin kelimeyi yazıya çevirir.",
    "Empress Words convierte tu palabra hablada en texto para revisar tu pronunciación.",
    "O Empress Words transforma a palavra falada em texto para checar sua pronúncia.",
    "Empress Words wandelt dein gesprochenes Wort in Text um, um die Aussprache zu prüfen.",
    "Empress Words переводит произнесённое слово в текст, чтобы проверить произношение.",
    "Empress Words перетворює вимовлене слово на текст, щоб перевірити вимову."),
}

def esc(s):
    return s.replace("\\", "\\\\").replace('"', '\\"')

def main(root):
    for table in (S, INFO):
        for key, values in table.items():
            if len(values) != len(LANGS):
                sys.exit(f"{key}: {len(values)} values, expected {len(LANGS)}")
            counts = {v.count("%ld") for v in values}, {v.count("%@") for v in values}
            if len(counts[0]) != 1 or len(counts[1]) != 1:
                sys.exit(f"{key}: placeholders differ between languages")
    for i, lang in enumerate(LANGS):
        folder = os.path.join(root, f"{lang}.lproj")
        os.makedirs(folder, exist_ok=True)
        with open(os.path.join(folder, "Localizable.strings"), "w", encoding="utf-8") as f:
            for key in sorted(S):
                f.write(f'"{key}" = "{esc(S[key][i])}";\n')
        with open(os.path.join(folder, "InfoPlist.strings"), "w", encoding="utf-8") as f:
            for key in sorted(INFO):
                f.write(f'"{key}" = "{esc(INFO[key][i])}";\n')
    print(f"{len(S)} keys x {len(LANGS)} languages")

if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "EmpressWords/Resources")
