import XCTest
@testable import EmpressWords

final class WordContentTests: XCTestCase {
    func testEveryWordHasNativeDefinitions() {
        for word in WordBank.words(levels: .a1 ... .c2) {
            for language in NativeLanguage.allCases where language.hasMeanings {
                XCTAssertNotEqual(word.definition(in: language), word.def, "\(word.id) has no \(language.rawValue) definition")
            }
            XCTAssertEqual(word.definition(in: .en), word.def)
        }
    }

    func testAllLevelsLoad() {
        XCTAssertGreaterThanOrEqual(WordBank.all.count, 300)
        for level in WordLevel.allCases {
            XCTAssertGreaterThanOrEqual(WordBank.words(levels: level...level).count, 60, "\(level)")
        }
    }

    func testEveryWordHasEveryMeaning() {
        for word in WordBank.all {
            for language in NativeLanguage.allCases where language.hasMeanings {
                XCTAssertFalse((word.m[language.rawValue] ?? "").isEmpty, "\(word.id) \(language)")
            }
            XCTAssertEqual(word.meaning(in: .en), word.def)
        }
    }

    func testRotatingWordIsStableWithinAnHourAndChanges() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let a = WordBank.rotatingWord(at: start, levels: .a2 ... .a2)
        let b = WordBank.rotatingWord(at: start.addingTimeInterval(1_200), levels: .a2 ... .a2)
        XCTAssertEqual(a, b)
        XCTAssertEqual(a?.lvl, .a2)
        let words = Set((0..<24).compactMap { WordBank.rotatingWord(at: start.addingTimeInterval(Double($0) * 3600), levels: .a2 ... .a2) })
        XCTAssertGreaterThan(words.count, 12)
    }

    func testStages() {
        let stages = Stage.all()
        XCTAssertEqual(stages.count, (WordBank.all.count + Stage.size - 1) / Stage.size)
        XCTAssertTrue(stages.dropLast().allSatisfy { $0.words.count == Stage.size })
        XCTAssertEqual(stages.first?.level, .a1)
        XCTAssertEqual(stages.last?.level, .c2)
    }
}

final class QuizTests: XCTestCase {
    func testQuestionsHaveFourDistinctOptionsWithTheAnswer() {
        var rng = SystemRandomNumberGenerator()
        for word in WordBank.all {
            for language in NativeLanguage.allCases {
                for kind in [QuizQuestion.Kind.meaning, .word] {
                    let q = QuizQuestion.make(for: word, kind: kind, language: language, using: &rng)
                    XCTAssertEqual(q.options.count, 4, word.id)
                    XCTAssertEqual(Set(q.options.map { $0.lowercased() }).count, 4, "\(word.id) \(language)")
                    let answer = kind == .meaning ? word.meaning(in: language) : word.w
                    XCTAssertEqual(q.options[q.correctIndex], answer)
                }
            }
        }
    }

    func testPicturesTabOnlyShowsExactPictures() {
        XCTAssertTrue(WordBank.pictureLevels.contains(.a1))
        for level in WordBank.pictureLevels {
            let words = WordBank.pictureWords(levels: level...level)
            XCTAssertGreaterThanOrEqual(words.count, WordBank.minimumPictures)
            XCTAssertTrue(words.allSatisfy { !($0.p ?? "").isEmpty })
        }
    }

    func testNextLevelAndLevelUpTestSize() {
        XCTAssertEqual(WordLevel.a1.next, .a2)
        XCTAssertEqual(WordLevel.c1.next, .c2)
        XCTAssertNil(WordLevel.c2.next)
        for level in WordLevel.allCases {
            XCTAssertGreaterThanOrEqual(WordBank.words(levels: level...level).count, LevelUpTestView.questionCount)
        }
        XCTAssertLessThan(LevelUpTestView.passMark, LevelUpTestView.questionCount)
    }

    func testTopicLevelButtonsAlwaysHaveWords() {
        for category in WordCategory.allCases {
            for level in WordBank.levels(with: category.section, category: category) {
                let count = WordBank.words(level: level, section: category.section, category: category).count
                XCTAssertGreaterThanOrEqual(count, category.isMoreWords ? 1 : WordBank.minimumPerLevel, "\(category) \(level)")
            }
        }
        XCTAssertEqual(WordBank.nearest(to: .b2, in: [.a1, .a2]), .a2)
        XCTAssertEqual(WordBank.nearest(to: .a1, in: [.b1, .b2]), .b1)
        XCTAssertNil(WordBank.nearest(to: .b1, in: []))
    }

    func testPlacementTestAndLevels() {
        // Always right: climbs from B1 to C2 and places at C2.
        var top = PlacementEngine(language: .tr)
        var seen = Set<String>()
        while !top.isFinished, let q = top.nextQuestion() {
            XCTAssertFalse(seen.contains(q.word.id)); seen.insert(q.word.id)
            XCTAssertEqual(q.options.count, 4)
            top.record(correct: true)
        }
        XCTAssertEqual(top.answers.first?.level, .b1)
        XCTAssertEqual(top.result, .c2)
        XCTAssertEqual(top.answers.count, PlacementEngine.maxQuestions)

        // Always wrong: goes down to A1.
        var bottom = PlacementEngine(language: .es)
        while !bottom.isFinished, bottom.nextQuestion() != nil { bottom.record(correct: false) }
        XCTAssertEqual(bottom.result, .a1)

        // Knows B1 but not B2: settles at B1 and stops early.
        var mid = PlacementEngine(language: .de)
        while !mid.isFinished, let q = mid.nextQuestion() { mid.record(correct: q.word.lvl <= .b1) }
        XCTAssertEqual(mid.result, .b1)
        XCTAssertLessThan(mid.answers.count, PlacementEngine.maxQuestions)

        let counts = PlacementEngine.levelCounts
        XCTAssertGreaterThan(top.estimatedWords(counts: counts), mid.estimatedWords(counts: counts))
        XCTAssertGreaterThan(mid.estimatedWords(counts: counts), bottom.estimatedWords(counts: counts))
    }
}

final class PronunciationTests: XCTestCase {
    func testMatches() {
        XCTAssertTrue(PronunciationCheck.matches(target: "apple", heard: "Apple"))
        XCTAssertTrue(PronunciationCheck.matches(target: "apple", heard: "an apple"))
        XCTAssertTrue(PronunciationCheck.matches(target: "café", heard: "cafe"))
        XCTAssertFalse(PronunciationCheck.matches(target: "apple", heard: "table"))
        XCTAssertFalse(PronunciationCheck.matches(target: "apple", heard: ""))
        // Near-misses on short words fail.
        XCTAssertFalse(PronunciationCheck.matches(target: "bread", heard: "bred"))
        XCTAssertFalse(PronunciationCheck.matches(target: "ship", heard: "sheep"))
        XCTAssertFalse(PronunciationCheck.matches(target: "apple", heard: "apples"))
        // Long words tolerate one letter of recognizer spelling.
        XCTAssertTrue(PronunciationCheck.matches(target: "ubiquitous", heard: "ubiquitus"))
        XCTAssertFalse(PronunciationCheck.matches(target: "ubiquitous", heard: "ubiquity"))
        // Phrases must match word for word.
        XCTAssertTrue(PronunciationCheck.matches(target: "hammer down", heard: "put the hammer down"))
        XCTAssertFalse(PronunciationCheck.matches(target: "hammer down", heard: "hammered down"))
        // Unclear audio fails even when the text matches.
        XCTAssertFalse(PronunciationCheck.matches(target: "apple", heard: "apple", confidence: 0.3))
        XCTAssertTrue(PronunciationCheck.matches(target: "apple", heard: "apple", confidence: 0.9))
    }
}

@MainActor
final class ProgressTests: XCTestCase {
    private func makeStore() -> ProgressStore {
        let defaults = UserDefaults(suiteName: "test.\(UUID().uuidString)")!
        return ProgressStore(defaults: defaults)
    }

    func testLevelsOpenOnlyUpToLearnerLevel() {
        let store = makeStore()
        XCTAssertEqual(store.openLevels, [.a1])
        XCTAssertFalse(store.isLevelOpen(.a2))
        store.levelUp(from: .a1)
        XCTAssertEqual(store.level, .a2)
        XCTAssertEqual(store.reachedLevel, .a2)
        XCTAssertTrue(store.isLevelOpen(.a2))
        store.level = .a1   // going back down keeps the earned level
        XCTAssertEqual(store.reachedLevel, .a2)
        XCTAssertFalse(store.isLevelOpen(.b1))
    }

    func testDayStreak() {
        let store = makeStore()
        let calendar = Calendar(identifier: .gregorian)
        let day1 = Date(timeIntervalSince1970: 1_800_000_000)
        store.markActiveToday(now: day1, calendar: calendar)
        store.markActiveToday(now: day1.addingTimeInterval(3600), calendar: calendar)
        XCTAssertEqual(store.dayStreak, 1)
        store.markActiveToday(now: day1.addingTimeInterval(86_400), calendar: calendar)
        XCTAssertEqual(store.dayStreak, 2)
        XCTAssertEqual(store.visibleDayStreak(now: day1.addingTimeInterval(86_400 * 4), calendar: calendar), 0)
        store.markActiveToday(now: day1.addingTimeInterval(86_400 * 4), calendar: calendar)
        XCTAssertEqual(store.dayStreak, 1)
    }

    func testMistakesClearOnRightAnswer() {
        let store = makeStore()
        let word = WordBank.all[0]
        store.record(word, correct: false)
        XCTAssertEqual(store.mistakes, [word.id])
        store.record(word, correct: true)
        XCTAssertTrue(store.mistakes.isEmpty)
        XCTAssertTrue(store.knownWords.contains(word.id))
    }

    func testStageUnlocking() {
        let store = makeStore()
        let stages = Stage.all()
        XCTAssertTrue(store.isStageUnlocked(stages[0]))
        XCTAssertFalse(store.isStageUnlocked(stages[1]))
        store.passStage(stages[0])
        XCTAssertTrue(store.isStageUnlocked(stages[1]))
    }
}

@MainActor
final class LocalizationTests: XCTestCase {
    func testEveryLanguageHasEveryKey() throws {
        let english = try keys(for: "en")
        XCTAssertGreaterThan(english.count, 100)
        for language in NativeLanguage.allCases {
            XCTAssertEqual(try keys(for: language.rawValue), english, language.rawValue)
        }
    }

    func testLanguageStoreFormats() {
        let store = LanguageStore(defaults: UserDefaults(suiteName: "test.\(UUID().uuidString)")!)
        store.select(.tr)
        XCTAssertEqual(store.t("practice.stage", 3), "Seviye 3")
        store.select(.en)
        XCTAssertEqual(store.t("quiz.score", 8, 10), "8 / 10 correct")
    }

    private func keys(for language: String) throws -> Set<String> {
        let path = try XCTUnwrap(Bundle.main.path(forResource: "Localizable", ofType: "strings", inDirectory: nil,
                                                  forLocalization: language))
        let dict = try XCTUnwrap(NSDictionary(contentsOfFile: path) as? [String: String])
        return Set(dict.keys)
    }
}
