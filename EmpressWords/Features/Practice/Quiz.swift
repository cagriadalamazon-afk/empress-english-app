import SwiftUI

/// One multiple-choice question about a word.
struct QuizQuestion: Identifiable, Hashable {
    enum Kind: Hashable {
        /// Show the English word, pick its meaning.
        case meaning
        /// Show the meaning, pick the English word.
        case word
        /// Hear the word, pick it.
        case listen
    }

    let id = UUID()
    let word: Word
    let kind: Kind
    let options: [String]
    let correctIndex: Int

    /// Builds a question with three wrong options from the same level, all different from the answer.
    static func make(for word: Word, kind: Kind, language: NativeLanguage,
                     pool: [Word] = WordBank.all, using rng: inout some RandomNumberGenerator) -> QuizQuestion {
        func label(_ w: Word) -> String { kind == .meaning ? w.meaning(in: language) : w.w }
        let answer = label(word)
        var sameLevel = pool.filter { $0.lvl == word.lvl && $0.id != word.id }
        if sameLevel.count < 3 { sameLevel = pool.filter { $0.id != word.id } }
        var wrong: [String] = []
        // Listening: wrong options sound like the answer (minimal pairs), so the ear does the work.
        if kind == .listen {
            for candidate in SoundAlike.closest(to: word, in: pool) {
                let text = candidate.w
                if text.lowercased() != answer.lowercased(), !wrong.contains(text) { wrong.append(text) }
                if wrong.count == 3 { break }
            }
        }
        for candidate in sameLevel.shuffled(using: &rng) where wrong.count < 3 {
            let text = label(candidate)
            if text.lowercased() != answer.lowercased(), !wrong.contains(text) { wrong.append(text) }
            if wrong.count == 3 { break }
        }
        var options = wrong + [answer]
        options.shuffle(using: &rng)
        return QuizQuestion(word: word, kind: kind, options: options,
                            correctIndex: options.firstIndex(of: answer) ?? 0)
    }

    /// Ten mixed questions from a list of words.
    static func round(from words: [Word], count: Int = 10, language: NativeLanguage) -> [QuizQuestion] {
        var rng = SystemRandomNumberGenerator()
        let kinds: [Kind] = [.meaning, .word, .listen]
        return Array(words.shuffled().prefix(count)).enumerated().map { index, word in
            make(for: word, kind: kinds[index % kinds.count], language: language, using: &rng)
        }
    }
}

/// Shows a question and its options; colours the answer once one is picked.
struct QuestionView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var voice: Voice
    let question: QuizQuestion
    @Binding var picked: Int?
    /// False in the placement test: a tap only selects (and can be changed), with no right/wrong shown.
    var revealsAnswer = true

    var body: some View {
        VStack(spacing: 18) {
            prompt
            VStack(spacing: 12) {
                ForEach(Array(question.options.enumerated()), id: \.offset) { index, option in
                    Button { if !revealsAnswer { picked = index } else if picked == nil { choose(index) } } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                Circle().stroke(Theme.amber.opacity(0.6), lineWidth: 1.5).frame(width: 34, height: 34)
                                if !revealsAnswer, picked == index {
                                    Circle().fill(Theme.amber).frame(width: 14, height: 14)
                                } else if !revealsAnswer {
                                    Text(["A", "B", "C", "D"][safe: index] ?? "").font(.headline).foregroundStyle(Theme.amber)
                                } else if picked != nil, index == question.correctIndex {
                                    Image(systemName: "checkmark").foregroundStyle(Theme.good)
                                } else if picked == index {
                                    Image(systemName: "xmark").foregroundStyle(Theme.bad)
                                } else {
                                    Text(["A", "B", "C", "D"][safe: index] ?? "").font(.headline).foregroundStyle(Theme.amber)
                                }
                            }
                            Text(option).font(.title3.weight(.semibold)).foregroundStyle(Theme.cream)
                                .multilineTextAlignment(.leading)
                            Spacer()
                        }
                        .padding(16)
                        .background(background(for: index), in: RoundedRectangle(cornerRadius: 20))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(border(for: index), lineWidth: 1.5))
                    }
                    .disabled(revealsAnswer && picked != nil)
                }
            }
            if revealsAnswer, let picked, picked != question.correctIndex {
                VStack(alignment: .leading, spacing: 6) {
                    Label(language.t("quiz.notQuite"), systemImage: "lightbulb.fill").font(.headline).foregroundStyle(Theme.bad)
                    Text("\(question.word.w) = \(question.word.meaning(in: language.current))").foregroundStyle(Theme.cream)
                    HighlightedExample(word: question.word, font: .subheadline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Theme.bad.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
            }
        }
        // Listening questions play the word by themselves; the speaker button only repeats it.
        .task(id: question.id) {
            guard question.kind == .listen else { return }
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            voice.say(question.word.w)
        }
    }

    @ViewBuilder private var prompt: some View {
        switch question.kind {
        case .meaning:
            VStack(spacing: 6) {
                Text("“\(question.word.w)”").font(.system(size: 36, weight: .bold, design: .serif)).foregroundStyle(Theme.amber)
                Text(language.t("quiz.whatMeans")).font(.title3).foregroundStyle(Theme.cream)
            }
        case .word:
            VStack(spacing: 6) {
                Text(question.word.meaning(in: language.current))
                    .font(.system(size: 30, weight: .bold, design: .serif)).foregroundStyle(Theme.amber)
                    .multilineTextAlignment(.center)
                Text(language.t("quiz.whichWord")).font(.title3).foregroundStyle(Theme.cream)
            }
        case .listen:
            VStack(spacing: 10) {
                Button { voice.say(question.word.w) } label: {
                    Image(systemName: "speaker.wave.3.fill").font(.system(size: 44)).foregroundStyle(Theme.amber)
                        .frame(width: 96, height: 96).background(Theme.surfaceHigh, in: Circle())
                }
                .accessibilityLabel(language.t("word.listen"))
                Text(language.t("quiz.whichHeard")).font(.title3).foregroundStyle(Theme.cream)
            }
        }
    }

    private func choose(_ index: Int) {
        picked = index
        Feedback.play(correct: index == question.correctIndex)
        guard question.kind != .listen else { return }
        let id = question.id
        Task { @MainActor in
            // Let the chime play first, then say the word.
            try? await Task.sleep(for: .milliseconds(450))
            if question.id == id { voice.say(question.word.w) }
        }
    }

    private func background(for index: Int) -> Color {
        guard let picked else { return Theme.surface }
        if !revealsAnswer { return index == picked ? Theme.amber.opacity(0.18) : Theme.surface }
        if index == question.correctIndex { return Theme.good.opacity(0.18) }
        if index == picked { return Theme.bad.opacity(0.18) }
        return Theme.surface
    }

    private func border(for index: Int) -> Color {
        guard let picked else { return Theme.amber.opacity(0.3) }
        if !revealsAnswer { return index == picked ? Theme.amber : Theme.amber.opacity(0.3) }
        if index == question.correctIndex { return Theme.good }
        if index == picked { return Theme.bad }
        return Theme.amber.opacity(0.15)
    }
}

/// A 10-question round. A stage is passed with 8 or more right answers.
struct QuizRunView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss
    let title: String
    let words: [Word]
    var stage: Stage?

    @State private var questions: [QuizQuestion] = []
    @State private var index = 0
    @State private var picked: Int?
    @State private var correct = 0
    @State private var finished = false

    static let passMark = 8

    var body: some View {
        VStack(spacing: 18) {
            if finished {
                resultView
            } else if questions.indices.contains(index) {
                ProgressView(value: Double(index), total: Double(questions.count)).tint(Theme.amber)
                Text(language.t("quiz.progress", index + 1, questions.count)).font(.subheadline).foregroundStyle(Theme.muted)
                ScrollView { QuestionView(question: questions[index], picked: $picked) }
                if picked != nil {
                    Button(language.t("common.continue")) { next() }.buttonStyle(PrimaryButtonStyle())
                }
            }
        }
        .padding(20)
        .screenBackground()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if questions.isEmpty { start() } }
    }

    private var resultView: some View {
        let passed = correct >= min(Self.passMark, questions.count)
        return VStack(spacing: 20) {
            Spacer()
            Image(systemName: passed ? "star.circle.fill" : "arrow.counterclockwise.circle.fill")
                .font(.system(size: 72)).foregroundStyle(passed ? Theme.amber : Theme.muted)
            Text(language.t("quiz.score", correct, questions.count))
                .font(.system(size: 34, weight: .bold, design: .serif)).foregroundStyle(Theme.cream)
            if stage != nil {
                Text(passed ? language.t("quiz.passed") : language.t("quiz.needMore", Self.passMark))
                    .multilineTextAlignment(.center).foregroundStyle(Theme.muted)
            }
            Spacer()
            Button(language.t("quiz.again")) { start() }.buttonStyle(SecondaryButtonStyle())
            Button(language.t("common.done")) { dismiss() }.buttonStyle(PrimaryButtonStyle())
        }
    }

    private func start() {
        questions = QuizQuestion.round(from: words, language: language.current)
        index = 0; picked = nil; correct = 0; finished = false
    }

    private func next() {
        guard let picked else { return }
        let question = questions[index]
        let ok = picked == question.correctIndex
        if ok { correct += 1 }
        progress.record(question.word, correct: ok)
        if index + 1 < questions.count {
            index += 1
            self.picked = nil
        } else {
            if let stage, correct >= min(Self.passMark, questions.count) { progress.passStage(stage) }
            finished = true
        }
    }
}

/// The level map: ten stages, a review of mistakes and saved words.
struct PracticeMapView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var store: SubscriptionStore
    @State private var showPaywall = false
    private let stages = Stage.all()

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                reviewCard
                MinimalPairsCard()
                HStack(spacing: 12) {
                    NavigationLink {
                        if progress.mistakeDeck.isEmpty {
                            EmptyDeckView(message: language.t("practice.noMistakes"))
                        } else {
                            QuizRunView(title: language.t("practice.mistakes"), words: progress.mistakeDeck)
                        }
                    } label: {
                        deckTile(icon: "arrow.uturn.backward.circle.fill", title: language.t("practice.mistakes"),
                                 count: progress.mistakes.count)
                    }
                    NavigationLink { SavedWordsView() } label: {
                        deckTile(icon: "bookmark.fill", title: language.t("practice.saved"), count: progress.savedWords.count)
                    }
                }
                ForEach(stages) { stage in stageRow(stage) }
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(language.t("tab.practice"))
        .navigationBarTitleDisplayMode(.inline)
        .appToolbar()
        .sheet(isPresented: $showPaywall) { PaywallView() }
    }

    /// Spaced repetition: words that are due again today.
    private var reviewCard: some View {
        let due = progress.reviewDeck()
        return NavigationLink {
            if due.isEmpty {
                EmptyDeckView(message: language.t("practice.noReview"))
            } else {
                QuizRunView(title: language.t("practice.review"), words: due)
            }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "clock.arrow.circlepath").font(.title).foregroundStyle(Theme.background)
                    .frame(width: 52, height: 52).background(Theme.amber, in: Circle())
                VStack(alignment: .leading, spacing: 4) {
                    Text(language.t("practice.review")).font(.headline).foregroundStyle(Theme.cream)
                    Text(due.isEmpty ? language.t("practice.reviewNone") : language.t("practice.reviewCount", due.count))
                        .font(.subheadline).foregroundStyle(due.isEmpty ? Theme.muted : Theme.amber)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
            }
            .cardStyle()
        }
    }

    private func deckTile(icon: String, title: String, count: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).font(.title2).foregroundStyle(Theme.amber)
            Text(title).font(.headline).foregroundStyle(Theme.cream).multilineTextAlignment(.leading)
            Text("\(count)").font(.subheadline).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    @ViewBuilder private func stageRow(_ stage: Stage) -> some View {
        let premiumLocked = stage.number > Stage.freeCount && !store.isPremium(progress)
        // A stage above the learner's level stays locked until the level-up test is passed.
        let unlocked = progress.isStageUnlocked(stage) && progress.isLevelOpen(stage.level)
        let passed = progress.passedStages.contains(stage.number)
        let row = HStack(spacing: 16) {
            ZStack {
                Circle().fill(passed ? Theme.amber : Theme.surfaceHigh).frame(width: 56, height: 56)
                if premiumLocked || !unlocked {
                    Image(systemName: "lock.fill").foregroundStyle(Theme.muted)
                } else if passed {
                    Image(systemName: "checkmark").font(.title3.bold()).foregroundStyle(Theme.background)
                } else {
                    Image(systemName: "mappin").font(.title3.bold()).foregroundStyle(Theme.amber)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(language.t("practice.stage", stage.number)).font(.title3.weight(.bold)).foregroundStyle(Theme.cream)
                Text("\(stage.level.rawValue) · \(language.t("practice.words", stage.words.count))")
                    .font(.subheadline).foregroundStyle(Theme.muted)
            }
            Spacer()
            if premiumLocked { Text("PRO").font(.caption.weight(.heavy)).foregroundStyle(Theme.amber) }
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 22))
        .opacity(unlocked || premiumLocked ? 1 : 0.6)

        if premiumLocked {
            Button { showPaywall = true } label: { row }
        } else if unlocked {
            NavigationLink { QuizRunView(title: language.t("practice.stage", stage.number), words: stage.words, stage: stage) } label: { row }
        } else {
            row
        }
    }
}

struct EmptyDeckView: View {
    let message: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles").font(.largeTitle).foregroundStyle(Theme.amber)
            Text(message).multilineTextAlignment(.center).foregroundStyle(Theme.cream)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .screenBackground()
    }
}

struct SavedWordsView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        Group {
            if progress.savedDeck.isEmpty {
                EmptyDeckView(message: language.t("practice.noSaved"))
            } else {
                List {
                    if progress.savedDeck.count >= 4 {
                        NavigationLink(language.t("practice.quizSaved")) {
                            QuizRunView(title: language.t("practice.saved"), words: progress.savedDeck)
                        }
                        .listRowBackground(Theme.surfaceHigh)
                    }
                    ForEach(progress.savedDeck) { word in
                        NavigationLink {
                            ScrollView { WordCardView(word: word).padding(20) }.screenBackground()
                        } label: {
                            VStack(alignment: .leading) {
                                Text(word.w).font(.headline).foregroundStyle(Theme.cream)
                                Text(word.meaning(in: language.current)).font(.subheadline).foregroundStyle(Theme.amber)
                            }
                        }
                        .listRowBackground(Theme.surface)
                    }
                    .onDelete { offsets in
                        let deck = progress.savedDeck
                        for word in offsets.map({ deck[$0] }) { progress.toggleSaved(word) }
                    }
                }
                .scrollContentBackground(.hidden)
                .screenBackground()
            }
        }
        .navigationTitle(language.t("practice.saved"))
    }
}

/// Finds words that sound like a given word, by comparing their IPA.
enum SoundAlike {
    /// IPA without slashes, stress marks, syllable dots or length marks.
    static func sounds(_ ipa: String) -> [Character] {
        Array(ipa.filter { !"/'ˈˌ.ːˑ ()".contains($0) })
    }

    /// Edit distance between two sound strings.
    static func distance(_ a: [Character], _ b: [Character]) -> Int {
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var previous = Array(0...b.count)
        var current = [Int](repeating: 0, count: b.count + 1)
        for i in 1...a.count {
            current[0] = i
            for j in 1...b.count {
                current[j] = min(previous[j] + 1, current[j - 1] + 1,
                                 previous[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1))
            }
            swap(&previous, &current)
        }
        return previous[b.count]
    }

    /// Up to `count` single words that sound closest to `word` but not the same.
    /// Homophones (same sounds) are left out, since no one could tell them apart by ear.
    static func closest(to word: Word, in pool: [Word], count: Int = 3) -> [Word] {
        let target = sounds(word.ipa)
        guard !target.isEmpty, !word.w.contains(" ") else { return [] }
        let limit = max(2, target.count / 2)
        var scored: [(word: Word, score: Double)] = []
        var seen: Set<String> = [word.w.lowercased()]
        for candidate in pool where !candidate.w.contains(" ") {
            let text = candidate.w.lowercased()
            guard !seen.contains(text) else { continue }
            let other = sounds(candidate.ipa)
            guard !other.isEmpty else { continue }
            let d = distance(target, other)
            guard d > 0, d <= limit else { continue }
            // Prefer words the learner may know: a small penalty for each level above the answer's.
            let above = max(0, candidate.lvl.rank - word.lvl.rank - 1)
            scored.append((candidate, Double(d) + 0.4 * Double(above) + Double(abs(other.count - target.count)) * 0.2))
            seen.insert(text)
        }
        return scored.sorted { $0.score < $1.score }.prefix(count).map(\.word)
    }
}
