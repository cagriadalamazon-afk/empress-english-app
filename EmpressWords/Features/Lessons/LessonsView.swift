import SwiftUI

/// The Lessons tab: units of the learner's levels, in order.
struct LessonsView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var lessons: LessonStore

    private var levels: [WordLevel] {
        WordLevel.allCases.filter { progress.isLevelOpen($0) && !Lesson.lessons(at: $0).isEmpty }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(language.t("lessons.subtitle")).font(.subheadline).foregroundStyle(Theme.muted)
                ForEach(levels) { level in
                    let list = Lesson.lessons(at: level)
                    ForEach(Array(list.enumerated()), id: \.element.id) { i, lesson in
                        if i == 0 || list[i - 1].block != lesson.block {
                            header(lesson.block ?? level.rawValue, start: lesson.block == "A0")
                        }
                        row(lesson)
                    }
                }
                if levels.isEmpty {
                    Text(language.t("lessons.soon")).foregroundStyle(Theme.muted)
                }
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(language.t("tab.lessons"))
        .navigationBarTitleDisplayMode(.inline)
        .appToolbar()
    }

    private func header(_ name: String, start: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(name).font(.title2.weight(.heavy)).foregroundStyle(Theme.amber)
            if start {
                Text(language.t("lessons.start")).font(.headline).foregroundStyle(Theme.cream)
            }
        }
        .padding(.top, 6)
    }

    @ViewBuilder
    private func row(_ lesson: Lesson) -> some View {
        let open = lessons.isOpen(lesson)
        let stars = lessons.stars[lesson.id]
        let content = HStack(spacing: 14) {
            Text(lesson.emoji).font(.largeTitle)
                .frame(width: 58, height: 58)
                .background(Theme.surfaceHigh, in: RoundedRectangle(cornerRadius: 16))
            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.isReview ? language.t("lessons.review") : language.t("lessons.unit", lesson.number))
                    .font(.caption.weight(.heavy)).foregroundStyle(lesson.isReview ? Theme.amber : Theme.muted)
                Text(lesson.title.text(in: language.current)).font(.headline).foregroundStyle(Theme.cream)
                    .multilineTextAlignment(.leading)
                if let stars {
                    Text(String(repeating: "★", count: stars) + String(repeating: "☆", count: max(0, 3 - stars)))
                        .foregroundStyle(Theme.amber)
                }
            }
            Spacer()
            Image(systemName: open ? "chevron.right" : "lock.fill").foregroundStyle(Theme.muted)
        }
        .cardStyle()
        .opacity(open ? 1 : 0.55)

        if open {
            NavigationLink { LessonFlowView(lesson: lesson) } label: { content }
        } else {
            content
        }
    }
}

/// One lesson, step by step: words → dialogue → questions → rule → practice → your turn → my story → done.
struct LessonFlowView: View {
    enum Step: Int, CaseIterable { case words, dialogue, check, rule, tasks, roleplay, story, done }

    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var lessons: LessonStore
    @EnvironmentObject private var voice: Voice
    @Environment(\.dismiss) private var dismiss
    let lesson: Lesson

    @EnvironmentObject private var store: SubscriptionStore
    @State private var step: Step = .words
    /// Review tests skip straight to the practice tasks.
    private var steps: [Step] { lesson.isReview ? [.tasks, .done] : Step.allCases }
    @State private var mistakes = 0
    @State private var runID = 0
    @State private var startPoints = 0
    @State private var showTrialOffer = false
    @State private var newLevel: WordLevel?
    @State private var mistakeList: [LessonMistake] = []

    var body: some View {
        VStack(spacing: 0) {
            ProgressView(value: Double(steps.firstIndex(of: step) ?? 0), total: Double(max(steps.count - 1, 1)))
                .tint(Theme.amber).padding(.horizontal, 20).padding(.vertical, 10)
            Group {
                switch step {
                case .words: LessonWordsStep(lesson: lesson, next: next)
                case .dialogue: LessonDialogueStep(lesson: lesson, next: next)
                case .check: LessonCheckStep(lesson: lesson, next: next)
                case .rule: LessonRuleStep(lesson: lesson, next: next)
                case .tasks: LessonTasksStep(lesson: lesson) { wrong, list in
                    mistakes = wrong
                    mistakeList = list
                    next()
                }
                case .roleplay: LessonRoleplayStep(lesson: lesson, next: next)
                case .story: LessonStoryStep(lesson: lesson, next: next)
                case .done: doneView
                }
            }
            .id("\(runID)-\(step.rawValue)")
            .transition(.opacity)
        }
        .screenBackground()
        .navigationTitle(lesson.title.text(in: language.current))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            startPoints = progress.points(on: Date())
            if lesson.isReview, step == .words { step = .tasks }
        }
        .onDisappear { voice.stop() }
        .sheet(isPresented: $showTrialOffer) { TrialOfferSheet() }
    }

    private func next() {
        voice.stop()
        guard let i = steps.firstIndex(of: step), i + 1 < steps.count else { return }
        let following = steps[i + 1]
        if following == .done {
            lessons.finish(lesson, stars: stars)
            // Finishing every A0 Start lesson moves a complete beginner on to A1.
            if lesson.block == "A0", progress.isBeginner,
               Lesson.all.filter({ $0.block == "A0" }).allSatisfy({ lessons.stars[$0.id] != nil }) {
                progress.isBeginner = false
            }
            // Finishing every lesson of your level (A1, A2 …) moves you on to the next level's lessons.
            let levelLessons = Lesson.lessons(at: lesson.level).filter { $0.block == nil }
            if !progress.isBeginner, progress.level == lesson.level, !levelLessons.isEmpty,
               levelLessons.allSatisfy({ lessons.stars[$0.id] != nil }), let next = lesson.level.next {
                progress.level = next
                newLevel = next
            }
            for word in lesson.lessonWords { progress.record(word, correct: true) }
            progress.addPoints(15)
            celebrate()
        }
        withAnimation(.easeInOut(duration: 0.2)) { step = following }
    }

    private var stars: Int { mistakes == 0 ? 3 : (mistakes <= 2 ? 2 : 1) }

    /// The best moment of the lesson: sound, then the trial offer (first lesson) or a reminder permission (second).
    private func celebrate() {
        Feedback.play(correct: true)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(250))
            Feedback.play(correct: true)
            try? await Task.sleep(for: .seconds(2))
            let defaults = UserDefaults.standard
            if !store.isPremium(progress), !defaults.bool(forKey: TrialOfferSheet.shownKey) {
                defaults.set(true, forKey: TrialOfferSheet.shownKey)
                showTrialOffer = true
            } else if lessons.stars.count >= 2, !defaults.bool(forKey: "ee.askedNotifications") {
                defaults.set(true, forKey: "ee.askedNotifications")
                if await Reminders.requestPermission() {
                    progress.reminderOn = true
                }
            }
        }
    }

    private var doneView: some View {
        ScrollView {
            VStack(spacing: 18) {
                Text("🎉").font(.system(size: 72)).padding(.top, 30)
                Text(language.t("lesson.done.title")).font(.title.weight(.heavy)).foregroundStyle(Theme.cream)
                Text(String(repeating: "★", count: stars) + String(repeating: "☆", count: 3 - stars))
                    .font(.largeTitle).foregroundStyle(Theme.amber)
                HStack(spacing: 12) {
                    Text(language.t("lesson.done.points", max(0, progress.points(on: Date()) - startPoints)))
                        .font(.headline).foregroundStyle(Theme.background)
                        .padding(.horizontal, 14).padding(.vertical, 8).background(Theme.amber, in: Capsule())
                    Text(language.t("lesson.done.streak", progress.visibleDayStreak()))
                        .font(.headline).foregroundStyle(Theme.cream)
                        .padding(.horizontal, 14).padding(.vertical, 8).background(Theme.surfaceHigh, in: Capsule())
                }
                Text(language.t("lesson.done.mistakes", mistakes)).foregroundStyle(Theme.muted)
                if let newLevel {
                    Text(language.t("lesson.levelUp", newLevel.rawValue))
                        .font(.title3.weight(.heavy)).foregroundStyle(Theme.amber).multilineTextAlignment(.center)
                }
                if !mistakeList.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(language.t("lesson.mistakes.title")).font(.headline).foregroundStyle(Theme.amber)
                        ForEach(mistakeList) { item in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(alignment: .top) {
                                    Label(item.correctText, systemImage: "checkmark.circle.fill")
                                        .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.good)
                                    Spacer()
                                    if item.canListen { ListenButtons(text: item.correctText) }
                                }
                                if !item.given.isEmpty {
                                    Label(language.t("lesson.yourAnswer", item.given), systemImage: "xmark.circle")
                                        .font(.footnote).foregroundStyle(Theme.bad)
                                }
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()
                }
                if let story = lessons.stories[lesson.id] {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(language.t("lesson.myStory")).font(.headline).foregroundStyle(Theme.amber)
                        Text(story).foregroundStyle(Theme.cream)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()
                }
                Button(language.t("lesson.finish")) { dismiss() }.buttonStyle(PrimaryButtonStyle())
                if mistakes > 2 {
                    Button(language.t("lesson.again")) {
                        mistakes = 0
                        mistakeList = []
                        runID += 1
                        step = steps[0]
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
            }
            .padding(20)
        }
        .overlay { ConfettiView() }
    }
}

// MARK: - Step 0: words

private struct LessonWordsStep: View {
    @EnvironmentObject private var language: LanguageStore
    let lesson: Lesson
    let next: () -> Void

    var body: some View {
        StepScaffold(title: language.t("lesson.step.words"), button: language.t("lesson.next"), action: next) {
            ForEach(lesson.lessonWords) { word in
                HStack(spacing: 12) {
                    Text(word.e ?? "•").font(.title2).frame(width: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(word.w).font(.headline).foregroundStyle(Theme.cream)
                        if language.current.hasMeanings {
                            Text(word.meaning(in: language.current)).font(.subheadline).foregroundStyle(Theme.amber)
                        }
                    }
                    Spacer()
                    ListenButtons(text: word.w)
                }
                .padding(14)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
            }
        }
    }
}

// MARK: - Step 1: dialogue

private struct LessonDialogueStep: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var voice: Voice
    let lesson: Lesson
    let next: () -> Void

    var body: some View {
        StepScaffold(title: language.t("lesson.step.dialogue"), button: language.t("lesson.next"), action: next) {
            Button {
                voice.sayDialogue(lesson.dialogue.map { (text: $0.text, female: Lesson.isFemale($0.who)) })
            } label: {
                Label(language.t("lesson.playDialogue"), systemImage: "play.circle.fill")
            }
            .buttonStyle(SecondaryButtonStyle())
            ForEach(Array(lesson.dialogue.enumerated()), id: \.offset) { _, line in
                let female = Lesson.isFemale(line.who)
                HStack {
                    if !female { Spacer(minLength: 40) }
                    Button { voice.say(line.text, female: female) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(line.who).font(.caption.weight(.heavy))
                                .foregroundStyle(female ? Theme.magenta : Theme.amber)
                            Text(line.text).font(.body).foregroundStyle(Theme.cream).multilineTextAlignment(.leading)
                            if language.current.hasMeanings, let t = line.t {
                                Text(t.text(in: language.current)).font(.footnote).foregroundStyle(Theme.muted)
                                    .multilineTextAlignment(.leading)
                            }
                        }
                        .padding(12)
                        .background(female ? Theme.surfaceHigh : Theme.surface, in: RoundedRectangle(cornerRadius: 16))
                    }
                    if female { Spacer(minLength: 40) }
                }
            }
        }
        .task {
            try? await Task.sleep(for: .milliseconds(400))
            voice.sayDialogue(lesson.dialogue.map { (text: $0.text, female: Lesson.isFemale($0.who)) })
        }
    }
}

// MARK: - Step 2: questions about the dialogue

private struct LessonCheckStep: View {
    @EnvironmentObject private var language: LanguageStore
    let lesson: Lesson
    let next: () -> Void
    @State private var index = 0
    @State private var picked: Int?

    var body: some View {
        if lesson.check.isEmpty {
            Color.clear.onAppear(perform: next)
        } else {
            content(lesson.check[min(index, lesson.check.count - 1)])
        }
    }

    private func content(_ question: Lesson.Check) -> some View {
        StepScaffold(title: language.t("lesson.step.check"), button: picked == nil ? nil : language.t("lesson.next"),
                     action: advance) {
            Text(question.q.text(in: language.current)).font(.title3.weight(.bold)).foregroundStyle(Theme.cream)
            OptionButtons(options: question.options, answer: question.answer, picked: $picked)
        }
    }

    private func advance() {
        if index + 1 < lesson.check.count {
            index += 1
            picked = nil
        } else {
            next()
        }
    }
}

// MARK: - Step 3: rule

private struct LessonRuleStep: View {
    @EnvironmentObject private var language: LanguageStore
    let lesson: Lesson
    let next: () -> Void

    @State private var cardIndex = 0
    @State private var picked: Int?
    @State private var solved = false

    var body: some View {
        if let cards = lesson.cards, !cards.isEmpty {
            cardsView(cards)
        } else {
            singleRule
        }
    }

    // One small card at a time: rule, examples, a quick question that must be answered right.
    private func cardsView(_ cards: [Lesson.Card]) -> some View {
        let card = cards[min(cardIndex, cards.count - 1)]
        let canGo = card.quiz == nil || solved
        return StepScaffold(title: language.t("lesson.step.rule") + "  \(cardIndex + 1)/\(cards.count)",
                            button: canGo ? language.t("lesson.next") : nil) {
            if cardIndex + 1 < cards.count {
                withAnimation { cardIndex += 1 }
                picked = nil
                solved = false
            } else {
                next()
            }
        } content: {
            RichText(card.rule.text(in: language.current))
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()
            if let table = card.table, !table.isEmpty { RuleTable(rows: table) }
            ForEach(Array(card.examples.enumerated()), id: \.offset) { i, example in
                ExampleRow(text: example, translation: card.exampleTranslations.flatMap { $0.indices.contains(i) ? $0[i] : nil })
            }
            if let quiz = card.quiz, let options = quiz.options, let answer = quiz.answer {
                Text(language.t("lesson.quickCheck")).font(.headline).foregroundStyle(Theme.amber).padding(.top, 6)
                Text((quiz.prompt ?? "").replacingOccurrences(of: "___", with: picked.map { options[$0] } ?? "___"))
                    .font(.title3.weight(.bold)).foregroundStyle(Theme.cream)
                OptionButtons(options: options, answer: answer, picked: Binding(get: { picked }, set: { value in
                    picked = value
                    guard let value else { return }
                    let ok = value == answer
                    Feedback.play(correct: ok)
                    if ok {
                        solved = true
                    } else {
                        // Show the mistake for a moment, then let the learner try again.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { if !solved { picked = nil } }
                    }
                }))
                .id("\(cardIndex)-quiz")
            }
        }
    }

    private var singleRule: some View {
        StepScaffold(title: language.t("lesson.step.rule"), button: language.t("lesson.next"), action: next) {
            RichText(lesson.rule.text(in: language.current))
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()
            if !lesson.table.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(lesson.table.enumerated()), id: \.offset) { row, cells in
                        HStack(spacing: 8) {
                            ForEach(Array(cells.enumerated()), id: \.offset) { column, cell in
                                Text(cell)
                                    .font(column == 0 ? .subheadline.weight(.semibold) : .subheadline)
                                    .foregroundStyle(column == 0 ? Theme.muted : Theme.cream)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .padding(.vertical, 10).padding(.horizontal, 12)
                        .background(row % 2 == 0 ? Theme.surface : Theme.surfaceHigh)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            Text(language.t("lesson.examples")).font(.headline).foregroundStyle(Theme.amber)
            ForEach(Array(lesson.examples.enumerated()), id: \.offset) { i, example in
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(example).foregroundStyle(Theme.cream)
                        if language.current.hasMeanings, let list = lesson.exampleTranslations, list.indices.contains(i) {
                            Text(list[i].text(in: language.current)).font(.footnote).foregroundStyle(Theme.muted)
                        }
                    }
                    Spacer()
                    ListenButtons(text: example)
                }
                .padding(12)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }
}

private struct RuleTable: View {
    let rows: [[String]]
    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { row, cells in
                HStack(spacing: 8) {
                    ForEach(Array(cells.enumerated()), id: \.offset) { column, cell in
                        Text(cell)
                            .font(column == 0 ? .subheadline.weight(.semibold) : .subheadline)
                            .foregroundStyle(column == 0 ? Theme.muted : Theme.cream)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.vertical, 10).padding(.horizontal, 12)
                .background(row % 2 == 0 ? Theme.surface : Theme.surfaceHigh)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

private struct ExampleRow: View {
    @EnvironmentObject private var language: LanguageStore
    let text: String
    let translation: LocalizedText?
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(text).foregroundStyle(Theme.cream)
                if language.current.hasMeanings, let translation {
                    Text(translation.text(in: language.current)).font(.footnote).foregroundStyle(Theme.muted)
                }
            }
            Spacer()
            ListenButtons(text: text)
        }
        .padding(12)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Step 4: practice tasks

private struct LessonTasksStep: View {
    @EnvironmentObject private var language: LanguageStore
    let lesson: Lesson
    let finished: (Int, [LessonMistake]) -> Void

    @State private var queue: [Int] = []
    @State private var wrongList: [LessonMistake] = []
    @State private var position = 0
    @State private var mistakes = 0
    @State private var retried: Set<Int> = []
    @State private var result: Bool?

    var body: some View {
        let taskIndex = queue.indices.contains(position) ? queue[position] : 0
        let task = lesson.tasks.indices.contains(taskIndex) ? lesson.tasks[taskIndex] : nil
        StepScaffold(title: language.t("lesson.step.tasks") + "  \(min(position + 1, max(queue.count, 1)))/\(max(queue.count, 1))",
                     button: result == nil ? nil : language.t("lesson.next"), action: advance) {
            if let task {
                LessonTaskView(task: task) { ok, given in
                    guard result == nil else { return }
                    result = ok
                    Feedback.play(correct: ok)
                    if !ok {
                        mistakes += 1
                        wrongList.append(LessonMistake(task: task, given: given))
                        // A wrong task comes back once at the end.
                        if !retried.contains(taskIndex) {
                            retried.insert(taskIndex)
                            queue.append(taskIndex)
                        }
                    }
                }
                .id("\(position)-\(taskIndex)")
                if let result {
                    Label(result ? language.t("lesson.correct") : language.t("lesson.wrong"),
                          systemImage: result ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.headline).foregroundStyle(result ? Theme.good : Theme.bad)
                }
            }
        }
        .onAppear { if queue.isEmpty { queue = Array(lesson.tasks.indices) } }
    }

    private func advance() {
        result = nil
        if position + 1 < queue.count {
            position += 1
        } else {
            finished(mistakes, wrongList)
        }
    }
}

/// One exercise. Calls `done` once with the result.
private struct LessonTaskView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var voice: Voice
    let task: Lesson.Exercise
    /// Called once: right on the first try or not, and what the learner answered.
    let done: (Bool, String) -> Void
    @State private var buildTries = 0
    @State private var firstWrongBuild: String?

    @State private var picked: Int?
    @State private var built: [Int] = []
    @State private var tiles: [String] = []
    @State private var checked = false
    @State private var tappedWrong: Int?
    @State private var matchLeft: String?
    @State private var matched: Set<String> = []
    @State private var matchErrors = 0
    @State private var shuffledRight: [Word] = []
    @State private var flash: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            switch task.kind {
            case "choose": choose
            case "listen": listen
            case "build": build
            case "fix": fix
            case "match": match
            default: EmptyView()
            }
        }
    }

    // Pick the right word for the gap.
    private var choose: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(language.t("lesson.task.choose")).font(.subheadline).foregroundStyle(Theme.muted)
            Text(gapText).font(.title3.weight(.bold)).foregroundStyle(Theme.cream)
            OptionButtons(options: shuffledOptions.map { $0.text }, answer: shuffledOptions.firstIndex { $0.correct } ?? 0,
                          picked: Binding(get: { picked }, set: { value in
                              picked = value
                              if let value { done(shuffledOptions[value].correct, shuffledOptions[value].text) }
                          }))
        }
    }

    private var gapText: String {
        guard let prompt = task.prompt else { return "" }
        if let picked { return prompt.replacingOccurrences(of: "___", with: shuffledOptions[picked].text) }
        return prompt
    }

    // Hear a sentence, pick what you heard.
    private var listen: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(language.t("lesson.task.listen")).font(.subheadline).foregroundStyle(Theme.muted)
            HStack(spacing: 14) {
                Button { voice.say(task.sentence ?? "") } label: {
                    Image(systemName: "speaker.wave.3.fill").font(.title)
                        .frame(width: 70, height: 70).background(Theme.amber, in: Circle())
                        .foregroundStyle(Theme.background)
                }
                Button { voice.say(task.sentence ?? "", slow: true) } label: {
                    Image(systemName: "tortoise.fill").font(.title2).foregroundStyle(Theme.amber)
                }
            }
            .frame(maxWidth: .infinity)
            OptionButtons(options: shuffledOptions.map { $0.text }, answer: shuffledOptions.firstIndex { $0.correct } ?? 0,
                          picked: Binding(get: { picked }, set: { value in
                              picked = value
                              if let value { done(shuffledOptions[value].correct, shuffledOptions[value].text) }
                          }))
        }
        .task {
            try? await Task.sleep(for: .milliseconds(350))
            voice.say(task.sentence ?? "")
        }
    }

    // Tap the tiles in the right order.
    private var build: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(language.t("lesson.task.build")).font(.subheadline).foregroundStyle(Theme.muted)
            FlowRow(spacing: 8) {
                ForEach(built, id: \.self) { i in
                    tile(tiles[i], filled: true) { if !checked { built.removeAll { $0 == i } } }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
            .padding(10)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
            FlowRow(spacing: 8) {
                ForEach(tiles.indices, id: \.self) { i in
                    tile(tiles[i], filled: false) {
                        guard !checked, !built.contains(i) else { return }
                        built.append(i)
                        if built.count == tiles.count { checkBuilt() }
                    }
                    .opacity(built.contains(i) ? 0.25 : 1)
                }
            }
            if !checked, buildTries > 0 {
                Label(language.t("lesson.build.tryAgain"), systemImage: "arrow.counterclockwise.circle.fill")
                    .font(.headline).foregroundStyle(Theme.bad)
                if buildTries >= 2, let sentence = task.sentence {
                    Text(language.t("lesson.hint", sentence)).font(.subheadline).foregroundStyle(Theme.muted)
                }
            }
            if checked, let sentence = task.sentence {
                HStack {
                    Text(sentence).font(.headline).foregroundStyle(Theme.good)
                    Spacer()
                    ListenButtons(text: sentence)
                }
            }
        }
        .onAppear {
            if tiles.isEmpty {
                let parts = (task.sentence ?? "").split(separator: " ").map(String.init)
                var mixed = parts
                for _ in 0..<5 where mixed == parts && parts.count > 1 { mixed.shuffle() }
                tiles = mixed
            }
        }
    }

    /// A wrong order clears the row and the learner tries again; the task only ends when the sentence is right.
    private func checkBuilt() {
        let answer = built.map { tiles[$0] }.joined(separator: " ")
        if answer == task.sentence {
            checked = true
            voice.say(task.sentence ?? "")
            done(buildTries == 0, firstWrongBuild ?? answer)
        } else {
            if firstWrongBuild == nil { firstWrongBuild = answer }
            buildTries += 1
            Feedback.play(correct: false)
            // Leave the wrong order on screen for a moment, then clear it.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { withAnimation { built = [] } }
        }
    }

    // Tap the wrong word.
    private var fix: some View {
        let parts = (task.sentence ?? "").split(separator: " ").map(String.init)
        return VStack(alignment: .leading, spacing: 14) {
            Text(language.t("lesson.task.fix")).font(.subheadline).foregroundStyle(Theme.muted)
            FlowRow(spacing: 8) {
                ForEach(parts.indices, id: \.self) { i in
                    let isWrong = i == task.wrong
                    let shown = tappedWrong != nil && isWrong ? (task.fix ?? parts[i]) : parts[i]
                    Button {
                        guard tappedWrong == nil else { return }
                        tappedWrong = i
                        let ok = isWrong
                        if ok { voice.say(correctedSentence(parts)) }
                        done(ok, parts[i])
                    } label: {
                        Text(shown).font(.title3.weight(.semibold))
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .foregroundStyle(tappedWrong != nil && isWrong ? Theme.background : Theme.cream)
                            .background(tappedWrong != nil && isWrong ? Theme.good :
                                        (tappedWrong == i ? Theme.bad : Theme.surfaceHigh), in: Capsule())
                    }
                }
            }
            if tappedWrong != nil {
                Text(correctedSentence(parts)).font(.headline).foregroundStyle(Theme.good)
            }
        }
    }

    private func correctedSentence(_ parts: [String]) -> String {
        var fixed = parts
        if let wrong = task.wrong, fixed.indices.contains(wrong), let correct = task.fix { fixed[wrong] = correct }
        return fixed.joined(separator: " ")
    }

    // Match English words with their meanings.
    private var match: some View {
        let words = (task.words ?? []).compactMap { WordBank.word(id: $0) }
        return VStack(alignment: .leading, spacing: 14) {
            Text(language.t("lesson.task.match")).font(.subheadline).foregroundStyle(Theme.muted)
            HStack(alignment: .top, spacing: 10) {
                VStack(spacing: 10) {
                    ForEach(words) { word in
                        matchButton(word.w, id: word.id, selected: matchLeft == word.id) {
                            matchLeft = word.id
                            voice.say(word.w)
                        }
                    }
                }
                VStack(spacing: 10) {
                    ForEach(shuffledRight) { word in
                        matchButton(word.meaning(in: language.current), id: word.id, selected: false) {
                            guard let left = matchLeft else { return }
                            if left == word.id {
                                matched.insert(word.id)
                                matchLeft = nil
                                if matched.count == words.count { done(matchErrors <= 1, "") }
                            } else {
                                matchErrors += 1
                                flash = word.id
                                Feedback.play(correct: false)
                            }
                        }
                    }
                }
            }
        }
        .onAppear { if shuffledRight.isEmpty { shuffledRight = words.shuffled() } }
    }

    private func matchButton(_ text: String, id: String, selected: Bool, action: @escaping () -> Void) -> some View {
        let isDone = matched.contains(id)
        return Button(action: action) {
            Text(text).font(.subheadline.weight(.semibold)).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 50).padding(.horizontal, 6)
                .foregroundStyle(isDone ? Theme.background : Theme.cream)
                .background(isDone ? Theme.good : (selected ? Theme.magenta : (flash == id ? Theme.bad.opacity(0.6) : Theme.surfaceHigh)),
                            in: RoundedRectangle(cornerRadius: 14))
        }
        .disabled(isDone)
    }

    private func tile(_ text: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text).font(.title3.weight(.semibold))
                .padding(.horizontal, 12).padding(.vertical, 8)
                .foregroundStyle(filled ? Theme.background : Theme.cream)
                .background(filled ? Theme.amber : Theme.surfaceHigh, in: Capsule())
        }
    }

    /// Options in a stable random order (kept for the life of this task).
    @State private var order: [Int] = []
    private var shuffledOptions: [(text: String, correct: Bool)] {
        let options = task.options ?? []
        let indices = order.count == options.count ? order : Array(options.indices)
        return indices.map { (text: options[$0], correct: $0 == task.answer) }
    }

    init(task: Lesson.Exercise, done: @escaping (Bool, String) -> Void) {
        self.task = task
        self.done = done
        _order = State(initialValue: Array((task.options ?? []).indices).shuffled())
    }
}

// MARK: - Step 5: role-play (the learner speaks)

private struct LessonRoleplayStep: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var voice: Voice
    @StateObject private var recognizer = SpeechRecognizer()
    let lesson: Lesson
    let next: () -> Void

    @State private var index = 0
    @State private var result: Bool?
    @State private var awaiting = false

    var body: some View {
        if lesson.roleplay.isEmpty {
            Color.clear.onAppear(perform: next)
        } else {
            content(lesson.roleplay[min(index, lesson.roleplay.count - 1)])
        }
    }

    private func content(_ turn: Lesson.Turn) -> some View {
        let female = Lesson.isFemale(turn.who)
        return StepScaffold(title: language.t("lesson.step.roleplay"), button: result == true ? language.t("lesson.next") : nil,
                     action: advance) {
            Text(language.t("lesson.roleplay.intro", turn.who)).font(.subheadline).foregroundStyle(Theme.muted)
            Button { voice.say(turn.say, female: female) } label: {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "speaker.wave.2.fill").foregroundStyle(Theme.amber)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(turn.who).font(.caption.weight(.heavy)).foregroundStyle(female ? Theme.magenta : Theme.amber)
                        Text(turn.say).font(.title3.weight(.bold)).foregroundStyle(Theme.cream).multilineTextAlignment(.leading)
                    }
                    Spacer()
                }
                .padding(14)
                .background(Theme.surfaceHigh, in: RoundedRectangle(cornerRadius: 18))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(language.t("lesson.roleplay.hint")).font(.caption.weight(.heavy)).foregroundStyle(Theme.muted)
                Text(turn.hint).font(.headline).foregroundStyle(Theme.amber)
            }
            Button { Task { await toggle(turn) } } label: {
                HStack(spacing: 10) {
                    Image(systemName: recognizer.isRecording ? "waveform" : "mic.fill")
                        .symbolEffect(.variableColor.iterative, isActive: recognizer.isRecording)
                    Text(recognizer.isRecording ? language.t("say.listening") : language.t("lesson.roleplay.answer"))
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            if let problem = recognizer.problem {
                Text(problem == .permissionDenied ? language.t("say.permission") : language.t("say.unavailable"))
                    .font(.footnote).foregroundStyle(Theme.bad)
            } else if let result {
                Label(result ? language.t("lesson.correct") : language.t("say.tryAgain"),
                      systemImage: result ? "checkmark.circle.fill" : "arrow.counterclockwise.circle.fill")
                    .font(.headline).foregroundStyle(result ? Theme.good : Theme.bad)
                if !recognizer.transcript.isEmpty {
                    Text(language.t("say.heard", recognizer.transcript)).font(.footnote).foregroundStyle(Theme.muted)
                }
            }
            if result != true {
                Button(language.t("lesson.skip"), action: advance).font(.subheadline).foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
            }
        }
        .onChange(of: recognizer.isRecording) { _, recording in if !recording { evaluate(turn) } }
        .task(id: index) {
            try? await Task.sleep(for: .milliseconds(400))
            voice.say(turn.say, female: female)
        }
        .onDisappear { recognizer.stop() }
    }

    private func toggle(_ turn: Lesson.Turn) async {
        if recognizer.isRecording { recognizer.stop(); return }
        voice.stop()
        result = nil
        awaiting = true
        await recognizer.start(expecting: turn.hint, seconds: 6)
        if recognizer.problem != nil { awaiting = false }
    }

    private func evaluate(_ turn: Lesson.Turn) {
        guard awaiting else { return }
        Task {
            for _ in 0..<15 where !recognizer.hasFinalResult {
                try? await Task.sleep(for: .milliseconds(100))
            }
            guard awaiting, !recognizer.isRecording else { return }
            awaiting = false
            let heard = " " + PronunciationCheck.normalize(recognizer.transcript) + " "
            let ok = turn.keys.contains { key in
                let k = PronunciationCheck.normalize(key)
                return !k.isEmpty && heard.contains(" \(k) ")
            }
            result = ok
            Feedback.play(correct: ok)
        }
    }

    private func advance() {
        recognizer.stop()
        awaiting = false
        result = nil
        recognizer.reset()
        if index + 1 < lesson.roleplay.count {
            index += 1
        } else {
            next()
        }
    }
}

// MARK: - Step 6: my story

private struct LessonStoryStep: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var lessons: LessonStore
    @EnvironmentObject private var voice: Voice
    let lesson: Lesson
    let next: () -> Void
    @State private var answers: [String] = []

    var body: some View {
        StepScaffold(title: language.t("lesson.step.story"), button: language.t("lesson.story.save"), action: save) {
            Text(language.t("lesson.story.intro")).font(.subheadline).foregroundStyle(Theme.muted)
            ForEach(Array(lesson.story.enumerated()), id: \.offset) { i, frame in
                if frame.text.contains("___") {
                    let parts = frame.text.components(separatedBy: "___")
                    HStack(spacing: 6) {
                        Text(parts.first ?? "").foregroundStyle(Theme.cream)
                        TextField(frame.placeholder ?? "…", text: binding(i))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(.horizontal, 10).padding(.vertical, 8)
                            .background(Theme.surfaceHigh, in: RoundedRectangle(cornerRadius: 10))
                            .foregroundStyle(Theme.amber)
                        Text(parts.count > 1 ? parts[1] : "").foregroundStyle(Theme.cream)
                    }
                    .font(.headline)
                } else {
                    Text(frame.text).font(.headline).foregroundStyle(Theme.cream)
                }
            }
            if !storyText.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(language.t("lesson.myStory")).font(.headline).foregroundStyle(Theme.amber)
                        Spacer()
                        ListenButtons(text: storyText)
                    }
                    Text(storyText).foregroundStyle(Theme.cream)
                    Text(language.t("lesson.story.readAloud")).font(.footnote).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()
            }
        }
        .onAppear {
            if answers.count != lesson.story.count {
                let name = UserDefaults.standard.string(forKey: "ee.profileName") ?? ""
                answers = lesson.story.map { $0.text.contains("name is ___") ? name : "" }
            }
            if lesson.story.isEmpty { next() }
        }
    }

    private func binding(_ i: Int) -> Binding<String> {
        Binding(get: { answers.indices.contains(i) ? answers[i] : "" },
                set: { if answers.indices.contains(i) { answers[i] = $0 } })
    }

    /// The learner's own sentences; an empty gap uses the example word.
    private var storyText: String {
        lesson.story.enumerated().map { i, frame in
            let typed = answers.indices.contains(i) ? answers[i].trimmingCharacters(in: .whitespaces) : ""
            return frame.text.replacingOccurrences(of: "___", with: typed.isEmpty ? (frame.placeholder ?? "") : typed)
        }
        .joined(separator: " ")
    }

    private func save() {
        lessons.saveStory(storyText, for: lesson)
        next()
    }
}

// MARK: - Shared pieces

/// Title, scrolling content and one button pinned at the bottom.
private struct StepScaffold<Content: View>: View {
    let title: String
    let button: String?
    let action: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(title).font(.title2.weight(.heavy)).foregroundStyle(Theme.cream)
                content()
            }
            .padding(20)
        }
        .safeAreaInset(edge: .bottom) {
            if let button {
                Button(button, action: action)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 8)
                    .background(.ultraThinMaterial)
            }
        }
    }
}

/// Answer buttons that turn green / red after a pick.
private struct OptionButtons: View {
    let options: [String]
    let answer: Int
    @Binding var picked: Int?

    var body: some View {
        VStack(spacing: 10) {
            ForEach(options.indices, id: \.self) { i in
                Button {
                    guard picked == nil else { return }
                    picked = i
                } label: {
                    Text(options[i]).font(.headline).multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                        .padding(.horizontal, 16)
                        .foregroundStyle(color(i) == nil ? Theme.cream : Theme.background)
                        .background(color(i) ?? Theme.surfaceHigh, in: RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }

    private func color(_ i: Int) -> Color? {
        guard let picked else { return nil }
        if i == answer { return Theme.good }
        if i == picked { return Theme.bad }
        return nil
    }
}

/// Text with **bold** parts and line breaks.
private struct RichText: View {
    let source: String
    init(_ source: String) { self.source = source }

    var body: some View {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        let attributed = (try? AttributedString(markdown: source, options: options)) ?? AttributedString(source)
        Text(attributed).font(.body).foregroundStyle(Theme.cream).lineSpacing(5)
    }
}

/// Lays out small views left to right and wraps them onto new lines.
private struct FlowRow: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: proposal.width ?? maxX, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
