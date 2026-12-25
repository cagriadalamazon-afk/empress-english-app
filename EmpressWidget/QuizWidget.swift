import AppIntents
import SwiftUI
import WidgetKit

// MARK: State (the widget's own storage; the app does not need to read it)

enum QuizWidgetState {
    private static let defaults = UserDefaults.standard
    private static let offsetKey = "quiz.offset", answerKey = "quiz.answer", answerSlotKey = "quiz.answerSlot"
    private static let rightKey = "quiz.right", totalKey = "quiz.total"

    /// Moves to a new question when the user taps "next"; the hour also brings a new one.
    static var offset: Int {
        get { defaults.integer(forKey: offsetKey) }
        set { defaults.set(newValue, forKey: offsetKey) }
    }
    static var right: Int { defaults.integer(forKey: rightKey) }
    static var total: Int { defaults.integer(forKey: totalKey) }

    /// The picked option for the question in `slot`, if it was answered.
    static func answer(for slot: Int) -> Int? {
        guard defaults.object(forKey: answerSlotKey) as? Int == slot else { return nil }
        return defaults.object(forKey: answerKey) as? Int
    }

    static func save(answer: Int, slot: Int, correct: Bool) {
        guard answer(for: slot) == nil else { return }
        defaults.set(slot, forKey: answerSlotKey)
        defaults.set(answer, forKey: answerKey)
        defaults.set(total + 1, forKey: totalKey)
        if correct { defaults.set(right + 1, forKey: rightKey) }
    }
}

// MARK: Intents run by the widget's buttons

struct AnswerQuizIntent: AppIntent {
    static var title: LocalizedStringResource = "Answer"
    static var isDiscoverable = false

    @Parameter(title: "Slot") var slot: Int
    @Parameter(title: "Choice") var choice: Int
    @Parameter(title: "Correct") var correct: Bool

    init() {}
    init(slot: Int, choice: Int, correct: Bool) {
        self.slot = slot; self.choice = choice; self.correct = correct
    }

    func perform() async throws -> some IntentResult {
        QuizWidgetState.save(answer: choice, slot: slot, correct: correct)
        return .result()
    }
}

struct NextQuizIntent: AppIntent {
    static var title: LocalizedStringResource = "Next question"
    static var isDiscoverable = false

    func perform() async throws -> some IntentResult {
        QuizWidgetState.offset += 1
        return .result()
    }
}

// MARK: Question

struct WidgetQuestion {
    let slot: Int
    let word: Word
    let options: [String]
    let correctIndex: Int

    /// Same question for the whole hour (and until "next" is tapped); three options from the same level.
    static func make(at date: Date, levels: ClosedRange<WordLevel>, language: NativeLanguage) -> WidgetQuestion? {
        let pool = WordBank.words(levels: levels)
        guard pool.count >= 3 else { return nil }
        let slot = Int(date.timeIntervalSince1970) / 3600 * 1000 + QuizWidgetState.offset
        var rng = SeededGenerator(seed: UInt64(truncatingIfNeeded: slot &* 2_654_435_761))
        let word = pool[Int(rng.next() % UInt64(pool.count))]
        let answer = word.meaning(in: language)
        var wrong: [String] = []
        for candidate in pool.filter({ $0.lvl == word.lvl && $0.id != word.id }).shuffled(using: &rng) {
            let text = candidate.meaning(in: language)
            if text.lowercased() != answer.lowercased(), !wrong.contains(text) { wrong.append(text) }
            if wrong.count == 2 { break }
        }
        var options = wrong + [answer]
        options.shuffle(using: &rng)
        return WidgetQuestion(slot: slot, word: word, options: options, correctIndex: options.firstIndex(of: answer) ?? 0)
    }
}

/// Small deterministic generator so the widget shows the same options every time it redraws.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

// MARK: Timeline

struct QuizEntry: TimelineEntry {
    let date: Date
    let question: WidgetQuestion?
    let answer: Int?
    let language: NativeLanguage
}

struct QuizProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> QuizEntry {
        let language = WidgetLanguage.auto.resolved
        return QuizEntry(date: Date(), question: WidgetQuestion.make(at: Date(), levels: .a2 ... .a2, language: language),
                         answer: nil, language: language)
    }

    func snapshot(for configuration: WordWidgetIntent, in context: Context) async -> QuizEntry {
        entry(at: Date(), configuration)
    }

    func timeline(for configuration: WordWidgetIntent, in context: Context) async -> Timeline<QuizEntry> {
        let now = Date()
        let nextHour = Calendar.current.dateInterval(of: .hour, for: now)?.end ?? now.addingTimeInterval(3600)
        return Timeline(entries: [entry(at: now, configuration)], policy: .after(nextHour))
    }

    private func entry(at date: Date, _ configuration: WordWidgetIntent) -> QuizEntry {
        let language = configuration.language.resolved
        let question = WidgetQuestion.make(at: date, levels: configuration.level.range, language: language)
        return QuizEntry(date: date, question: question,
                         answer: question.flatMap { QuizWidgetState.answer(for: $0.slot) }, language: language)
    }
}

// MARK: View

struct QuizWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: QuizEntry

    private static let green = Color(red: 0.36, green: 0.80, blue: 0.52)
    private static let red = Color(red: 0.95, green: 0.42, blue: 0.42)

    var body: some View {
        Group {
            if let question = entry.question {
                content(question)
            } else {
                Text("Empress Words")
            }
        }
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Color(red: 0.24, green: 0.12, blue: 0.37), Color(red: 0.10, green: 0.04, blue: 0.18)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    private func content(_ question: WidgetQuestion) -> some View {
        let small = family == .systemSmall
        return VStack(alignment: .leading, spacing: small ? 4 : 6) {
            HStack(spacing: 4) {
                Text(question.word.e ?? "👑").font(small ? .caption : .subheadline)
                Text(question.word.w)
                    .font(.system(size: small ? 18 : 22, weight: .bold, design: .serif))
                    .foregroundStyle(Color(red: 0.99, green: 0.96, blue: 0.91))
                    .lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                if entry.answer != nil {
                    Button(intent: NextQuizIntent()) {
                        Image(systemName: "arrow.right.circle.fill").font(small ? .body : .title3)
                            .foregroundStyle(Color(red: 0.96, green: 0.70, blue: 0.26))
                    }
                    .buttonStyle(.plain)
                }
            }
            ForEach(Array(question.options.enumerated()), id: \.offset) { index, option in
                Button(intent: AnswerQuizIntent(slot: question.slot, choice: index, correct: index == question.correctIndex)) {
                    Text(option)
                        .font(small ? .caption2.weight(.semibold) : .caption.weight(.semibold))
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, small ? 4 : 6).padding(.horizontal, 8)
                        .foregroundStyle(.white)
                        .background(color(for: index, question), in: RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .disabled(entry.answer != nil)
            }
        }
    }

    private func color(for index: Int, _ question: WidgetQuestion) -> Color {
        guard let answer = entry.answer else { return .white.opacity(0.12) }
        if index == question.correctIndex { return Self.green.opacity(0.85) }
        if index == answer { return Self.red.opacity(0.85) }
        return .white.opacity(0.08)
    }
}

struct QuizWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "EmpressQuizWidget", intent: WordWidgetIntent.self, provider: QuizProvider()) { entry in
            QuizWidgetView(entry: entry)
        }
        .configurationDisplayName("Empress Quiz")
        .description("Answer a word question right on your Home Screen.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
