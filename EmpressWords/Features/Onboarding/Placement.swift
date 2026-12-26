import Foundation

/// Adaptive placement test: starts at B1, goes one level up after a right answer
/// and one level down after a wrong one, and settles on a level from A1 to C2.
struct PlacementEngine {
    static let maxQuestions = 12
    static let minQuestions = 8
    static let start: WordLevel = .b1

    struct Answer: Hashable { let level: WordLevel; let correct: Bool }
    /// One answered word, for the review shown after the test.
    struct Review: Identifiable, Hashable {
        let id = UUID()
        let word: Word
        let picked: String
        let answer: String
        var isCorrect: Bool { picked == answer }
    }
    private(set) var reviews: [Review] = []

    let language: NativeLanguage
    private(set) var current: WordLevel = PlacementEngine.start
    private(set) var answers: [Answer] = []
    private var used = Set<String>()

    init(language: NativeLanguage) { self.language = language }

    /// A "what does it mean?" question at the current level, never repeating a word.
    mutating func nextQuestion(pool: [Word] = WordBank.all) -> QuizQuestion? {
        var rng = SystemRandomNumberGenerator()
        let level = current
        guard let word = pool.filter({ $0.lvl == level && !used.contains($0.id) && !$0.w.contains(" ") }).randomElement(using: &rng)
                ?? pool.filter({ $0.lvl == level && !used.contains($0.id) }).randomElement(using: &rng)
        else { return nil }
        used.insert(word.id)
        return QuizQuestion.make(for: word, kind: .meaning, language: language, pool: pool, using: &rng)
    }

    /// Records a picked option of a question (the test uses this).
    mutating func record(_ question: QuizQuestion, picked: Int) {
        reviews.append(Review(word: question.word, picked: question.options[safe: picked] ?? "",
                              answer: question.options[safe: question.correctIndex] ?? ""))
        record(correct: picked == question.correctIndex)
    }

    mutating func record(correct: Bool) {
        answers.append(Answer(level: current, correct: correct))
        let all = WordLevel.allCases
        let rank = current.rank + (correct ? 1 : -1)
        current = all[min(max(rank, 0), all.count - 1)]
    }

    /// Times the test changed direction (up then down, or down then up).
    var reversals: Int {
        let moves = answers.map(\.correct)
        return zip(moves, moves.dropFirst()).filter { $0 != $1 }.count
    }

    var isFinished: Bool {
        answers.count >= Self.maxQuestions || (answers.count >= Self.minQuestions && reversals >= 4)
    }

    var correctCount: Int { answers.filter(\.correct).count }

    private func stats(_ level: WordLevel) -> (asked: Int, right: Int) {
        let at = answers.filter { $0.level == level }
        return (at.count, at.filter(\.correct).count)
    }

    /// The highest level answered at least twice with 60 % or more right; A1 if none.
    var result: WordLevel {
        let passed = WordLevel.allCases.filter { level in
            let s = stats(level)
            return s.asked >= 2 && Double(s.right) / Double(s.asked) >= 0.6
        }
        if let best = passed.max() { return best }
        // Too few answers at one level: take the lowest of the last four levels asked.
        return answers.suffix(4).map(\.level).min() ?? .a1
    }

    /// Rough number of the app's words the learner already knows, rounded to 50.
    func estimatedWords(counts: [WordLevel: Int]) -> Int {
        let placed = result
        let total = WordLevel.allCases.reduce(0.0) { sum, level in
            let s = stats(level)
            let p: Double
            if s.asked > 0 {
                p = (Double(s.right) + 0.5) / (Double(s.asked) + 1)
            } else if level < placed {
                p = 0.9
            } else if level == placed {
                p = 0.7
            } else {
                p = level.rank == placed.rank + 1 ? 0.1 : 0.03
            }
            return sum + p * Double(counts[level] ?? 0)
        }
        return max(50, Int((total / 50).rounded()) * 50)
    }

    static var levelCounts: [WordLevel: Int] {
        Dictionary(grouping: WordBank.all, by: \.lvl).mapValues(\.count)
    }
}
