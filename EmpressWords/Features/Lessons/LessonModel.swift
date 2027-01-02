import Foundation

/// Text in every app language, keyed by NativeLanguage raw value ("en", "tr", …).
typealias LocalizedText = [String: String]

extension Dictionary where Key == String, Value == String {
    func text(in language: NativeLanguage) -> String {
        self[language.rawValue] ?? self["en"] ?? ""
    }
}

/// One mini lesson (unit) built from lessons.json.
struct Lesson: Codable, Identifiable, Hashable {
    struct Line: Codable, Hashable {
        let who: String
        let text: String
        /// Translation of the line into the app languages.
        var t: LocalizedText? = nil
    }
    struct Check: Codable, Hashable { let q: LocalizedText; let options: [String]; let answer: Int }
    struct Turn: Codable, Hashable { let who: String; let say: String; let hint: String; let keys: [String] }
    struct Card: Codable, Hashable {
        let rule: LocalizedText
        var table: [[String]]? = nil
        let examples: [String]
        var exampleTranslations: [LocalizedText]? = nil
        /// A gap sentence ("___") with options; the right option is `answer`.
        var quiz: Exercise? = nil
    }
    struct Frame: Codable, Hashable { let text: String; var placeholder: String? = nil }
    struct Exercise: Codable, Hashable {
        let kind: String
        var prompt: String? = nil
        var options: [String]? = nil
        var answer: Int? = nil
        var sentence: String? = nil
        var wrong: Int? = nil
        var fix: String? = nil
        var words: [String]? = nil
    }

    let id: String
    let level: WordLevel
    let number: Int
    let emoji: String
    /// "A0" for the Start lessons of complete beginners; nil for the level itself.
    var block: String? = nil
    /// A review test: practice tasks only, over the units before it.
    var review: Bool? = nil
    var isReview: Bool { review == true }
    let title: LocalizedText
    let words: [String]
    let dialogue: [Line]
    let check: [Check]
    let rule: LocalizedText
    /// Small rule cards shown one by one: one idea, a few examples and a quick question each.
    var cards: [Card]? = nil
    let table: [[String]]
    let examples: [String]
    /// Translations of `examples`, in the same order.
    var exampleTranslations: [LocalizedText]? = nil
    let tasks: [Exercise]
    let roleplay: [Turn]
    let story: [Frame]

    var lessonWords: [Word] { words.compactMap { WordBank.word(id: $0) } }

    static let all: [Lesson] = {
        guard let url = Bundle.main.url(forResource: "lessons", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let lessons = try? JSONDecoder().decode([Lesson].self, from: data) else { return [] }
        // Keep the order of lessons.json inside a level (review tests sit between units).
        return lessons.enumerated().sorted { ($0.element.level, $0.offset) < ($1.element.level, $1.offset) }.map(\.element)
    }()

    static func lessons(at level: WordLevel) -> [Lesson] { all.filter { $0.level == level } }

    /// Women in the dialogues speak with a female voice, men with a male one.
    static func isFemale(_ speaker: String) -> Bool { ["Anna", "Kate", "Emma"].contains(speaker) }
}

/// Stars per finished lesson and the learner's saved "My story" texts.
@MainActor
final class LessonStore: ObservableObject {
    @Published private(set) var stars: [String: Int] {
        didSet { UserDefaults.standard.set(stars, forKey: Self.starsKey) }
    }
    @Published private(set) var stories: [String: String] {
        didSet { UserDefaults.standard.set(stories, forKey: Self.storiesKey) }
    }
    private static let starsKey = "ee.lessonStars"
    private static let storiesKey = "ee.lessonStories"

    init() {
        stars = UserDefaults.standard.dictionary(forKey: Self.starsKey) as? [String: Int] ?? [:]
        stories = UserDefaults.standard.dictionary(forKey: Self.storiesKey) as? [String: String] ?? [:]
    }

    func finish(_ lesson: Lesson, stars count: Int) {
        stars[lesson.id] = max(stars[lesson.id] ?? 0, count)
    }

    func saveStory(_ text: String, for lesson: Lesson) { stories[lesson.id] = text }

    /// The first lesson of a level is always open; the next opens after the one before it.
    func isOpen(_ lesson: Lesson) -> Bool {
        let list = Lesson.lessons(at: lesson.level)
        guard let index = list.firstIndex(of: lesson), index > 0 else { return true }
        return stars[list[index - 1].id] != nil
    }
}


/// A task the learner got wrong, shown again at the end of the lesson.
struct LessonMistake: Identifiable {
    let id = UUID()
    let task: Lesson.Exercise
    let given: String

    /// The right answer as a full sentence.
    var correctText: String {
        switch task.kind {
        case "choose":
            let options = task.options ?? []
            let right = task.answer.flatMap { options.indices.contains($0) ? options[$0] : nil } ?? ""
            return (task.prompt ?? "").replacingOccurrences(of: "___", with: right)
        case "listen", "build":
            return task.sentence ?? ""
        case "fix":
            var parts = (task.sentence ?? "").split(separator: " ").map(String.init)
            if let wrong = task.wrong, parts.indices.contains(wrong), let fix = task.fix { parts[wrong] = fix }
            return parts.joined(separator: " ")
        case "match":
            return (task.words ?? []).compactMap { WordBank.word(id: $0)?.w }.joined(separator: " · ")
        default:
            return ""
        }
    }

    var canListen: Bool { task.kind != "match" }
}
