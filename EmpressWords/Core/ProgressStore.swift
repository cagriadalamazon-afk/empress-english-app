import Foundation

/// A practice stage: 30 words in CEFR order. Stages 1–2 are free.
struct Stage: Identifiable, Hashable {
    let number: Int
    let words: [Word]
    var id: Int { number }
    static let size = 30
    static let freeCount = 2

    static func all(from words: [Word] = WordBank.all) -> [Stage] {
        let sorted = words.sorted { $0.lvl < $1.lvl }
        return stride(from: 0, to: sorted.count, by: size).enumerated().map { index, start in
            Stage(number: index + 1, words: Array(sorted[start..<min(start + size, sorted.count)]))
        }
    }

    var level: WordLevel { words.first?.lvl ?? .a1 }
}

/// Learner progress, saved on the device only.
@MainActor
final class ProgressStore: ObservableObject {
    private enum Key {
        static let onboarded = "ee.onboarded", level = "ee.level", saved = "ee.saved", mistakes = "ee.mistakes"
        static let passed = "ee.passedStages", known = "ee.known", dayStreak = "ee.dayStreak"
        static let lastDay = "ee.lastActiveDay", bestSpeak = "ee.bestSpeak", reminderOn = "ee.reminderOn"
        static let reminderHour = "ee.reminderHour", slowVoice = "ee.slowVoice", testerUnlock = "ee.testerUnlock"
        static let spoken = "ee.spoken"
    }

    @Published var hasOnboarded: Bool { didSet { defaults.set(hasOnboarded, forKey: Key.onboarded) } }
    /// A complete beginner (A0): starts with the A0 "Start" lessons, then moves on to A1.
    @Published var isBeginner: Bool { didSet { defaults.set(isBeginner, forKey: "ee.beginner") } }
    /// The level shown to the learner: A0 for a complete beginner.
    var levelName: String { isBeginner ? "A0" : level.rawValue }
    /// Starting level from the placement test; the Home deck starts here.
    @Published var level: WordLevel {
        didSet {
            defaults.set(level.rawValue, forKey: Key.level)
            if level > reachedLevel { reachedLevel = level }
        }
    }
    /// Highest level the learner has earned (placement test, level-up test or first choice).
    /// Settings can move back down to any level up to this one, but never above it.
    @Published private(set) var reachedLevel: WordLevel { didSet { defaults.set(reachedLevel.rawValue, forKey: "ee.reachedLevel") } }

    /// Words of a level open only when the learner's level has reached it.
    func isLevelOpen(_ item: WordLevel) -> Bool { item <= level }
    /// Levels the learner can study now.
    var openLevels: [WordLevel] { WordLevel.allCases.filter { $0 <= level } }
    @Published private(set) var savedWords: [String] { didSet { defaults.set(savedWords, forKey: Key.saved) } }
    @Published private(set) var mistakes: [String] { didSet { defaults.set(mistakes, forKey: Key.mistakes) } }
    @Published private(set) var passedStages: Set<Int> { didSet { defaults.set(Array(passedStages), forKey: Key.passed) } }
    @Published private(set) var knownWords: Set<String> { didSet { defaults.set(Array(knownWords), forKey: Key.known) } }
    @Published private(set) var spokenWords: Set<String> { didSet { defaults.set(Array(spokenWords), forKey: Key.spoken) } }
    @Published private(set) var dayStreak: Int { didSet { defaults.set(dayStreak, forKey: Key.dayStreak) } }
    @Published private(set) var bestDayStreak: Int { didSet { defaults.set(bestDayStreak, forKey: "ee.bestDayStreak") } }
    /// Points earned per day ("yyyy-MM-dd"): answers, spoken words and finished lessons.
    @Published private(set) var activity: [String: Int] { didSet { defaults.set(activity, forKey: "ee.activity") } }
    /// The week ("yyyy-ww") in which the weekly streak freeze was last used.
    @Published private(set) var freezeWeek: String { didSet { defaults.set(freezeWeek, forKey: "ee.freezeWeek") } }
    /// One missed day a week does not break the streak.
    var freezeAvailable: Bool { freezeWeek != Self.weekKey(Date()) }
    var isActiveToday: Bool { lastActiveDay == Self.dayKey(Date()) }
    /// Points for a full day (the daily goal ring).
    static let dailyGoal = 20
    @Published private(set) var bestSpeakStreak: Int { didSet { defaults.set(bestSpeakStreak, forKey: Key.bestSpeak) } }
    @Published var reminderOn: Bool { didSet { defaults.set(reminderOn, forKey: Key.reminderOn) } }
    @Published var reminderHour: Int { didSet { defaults.set(reminderHour, forKey: Key.reminderHour) } }
    @Published var slowVoice: Bool { didSet { defaults.set(slowVoice, forKey: Key.slowVoice) } }
    /// Chime on right/wrong answers (read by Feedback).
    @Published var soundEffects: Bool { didSet { defaults.set(soundEffects, forKey: Feedback.soundsKey) } }
    /// Read the word aloud when a new card appears on Home.
    @Published var autoPlay: Bool { didSet { defaults.set(autoPlay, forKey: "ee.autoPlay") } }
    /// TestFlight-only switch that unlocks everything without a purchase.
    @Published var testerUnlock: Bool { didSet { defaults.set(testerUnlock, forKey: Key.testerUnlock) } }

    /// Spaced repetition: word id → box (0…5) and the time it is due again.
    @Published private(set) var reviewBox: [String: Int] { didSet { defaults.set(reviewBox, forKey: "ee.reviewBox") } }
    @Published private(set) var reviewDue: [String: Double] { didSet { defaults.set(reviewDue, forKey: "ee.reviewDue") } }
    /// Dictionary: recent searches (newest first) and saved translations ("from\u{1F}to").
    @Published private(set) var recentSearches: [String] { didSet { defaults.set(recentSearches, forKey: "ee.recentSearches") } }
    @Published private(set) var savedLookups: [String] { didSet { defaults.set(savedLookups, forKey: "ee.savedLookups") } }

    private var lastActiveDay: String? { didSet { defaults.set(lastActiveDay, forKey: Key.lastDay) } }
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        hasOnboarded = defaults.bool(forKey: Key.onboarded)
        isBeginner = defaults.bool(forKey: "ee.beginner")
        let storedLevel = WordLevel(rawValue: defaults.string(forKey: Key.level) ?? "") ?? .a1
        reachedLevel = max(storedLevel, WordLevel(rawValue: defaults.string(forKey: "ee.reachedLevel") ?? "") ?? .a1)
        level = storedLevel
        savedWords = defaults.stringArray(forKey: Key.saved) ?? []
        mistakes = defaults.stringArray(forKey: Key.mistakes) ?? []
        passedStages = Set((defaults.array(forKey: Key.passed) as? [Int]) ?? [])
        knownWords = Set(defaults.stringArray(forKey: Key.known) ?? [])
        spokenWords = Set(defaults.stringArray(forKey: Key.spoken) ?? [])
        dayStreak = defaults.integer(forKey: Key.dayStreak)
        bestDayStreak = defaults.integer(forKey: "ee.bestDayStreak")
        activity = defaults.dictionary(forKey: "ee.activity") as? [String: Int] ?? [:]
        freezeWeek = defaults.string(forKey: "ee.freezeWeek") ?? ""
        bestSpeakStreak = defaults.integer(forKey: Key.bestSpeak)
        reminderOn = defaults.object(forKey: Key.reminderOn) as? Bool ?? false
        reminderHour = defaults.object(forKey: Key.reminderHour) as? Int ?? 20
        slowVoice = defaults.bool(forKey: Key.slowVoice)
        soundEffects = defaults.object(forKey: Feedback.soundsKey) as? Bool ?? true
        autoPlay = defaults.object(forKey: "ee.autoPlay") as? Bool ?? true
        reviewBox = defaults.dictionary(forKey: "ee.reviewBox") as? [String: Int] ?? [:]
        reviewDue = defaults.dictionary(forKey: "ee.reviewDue") as? [String: Double] ?? [:]
        recentSearches = defaults.stringArray(forKey: "ee.recentSearches") ?? []
        savedLookups = defaults.stringArray(forKey: "ee.savedLookups") ?? []
        #if DEBUG || TESTER_TOOLS
        // TestFlight builds start with everything unlocked; Settings → Tester can turn it off to test the paywall.
        testerUnlock = defaults.object(forKey: Key.testerUnlock) as? Bool ?? true
        #else
        testerUnlock = false
        #endif
        lastActiveDay = defaults.string(forKey: Key.lastDay)
    }

    // MARK: Deck

    func isSaved(_ word: Word) -> Bool { savedWords.contains(word.id) }

    func toggleSaved(_ word: Word) {
        if let index = savedWords.firstIndex(of: word.id) { savedWords.remove(at: index) }
        else { savedWords.insert(word.id, at: 0) }
    }

    // MARK: Dictionary

    func addRecentSearch(_ text: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        recentSearches.removeAll { $0.caseInsensitiveCompare(clean) == .orderedSame }
        recentSearches.insert(clean, at: 0)
        if recentSearches.count > 12 { recentSearches.removeLast(recentSearches.count - 12) }
    }

    func clearRecentSearches() { recentSearches = [] }

    static func lookupKey(_ from: String, _ to: String) -> String { "\(from)\u{1F}\(to)" }

    func isLookupSaved(from: String, to: String) -> Bool { savedLookups.contains(Self.lookupKey(from, to)) }

    func toggleLookup(from: String, to: String) {
        let key = Self.lookupKey(from, to)
        if let index = savedLookups.firstIndex(of: key) { savedLookups.remove(at: index) }
        else { savedLookups.insert(key, at: 0) }
    }

    /// Saved translations as (looked-up text, translation) pairs.
    var savedLookupPairs: [(from: String, to: String)] {
        savedLookups.compactMap { key in
            let parts = key.components(separatedBy: "\u{1F}")
            return parts.count == 2 ? (parts[0], parts[1]) : nil
        }
    }

    var savedDeck: [Word] { savedWords.compactMap(WordBank.word(id:)) }
    var mistakeDeck: [Word] { mistakes.compactMap(WordBank.word(id:)) }

    /// Days until the next review for each box after a right answer.
    static let reviewIntervals: [Double] = [1, 3, 7, 14, 30, 60]

    /// Words whose review time has come, most overdue first.
    func reviewDeck(now: Date = Date()) -> [Word] {
        let time = now.timeIntervalSince1970
        return reviewDue.filter { $0.value <= time }
            .sorted { $0.value < $1.value }
            .compactMap { WordBank.word(id: $0.key) }
    }

    /// Moves a word up a box after a right answer, back to the start after a wrong one.
    func scheduleReview(_ word: Word, correct: Bool, now: Date = Date()) {
        let box = correct ? min((reviewBox[word.id] ?? -1) + 1, Self.reviewIntervals.count - 1) : 0
        reviewBox[word.id] = box
        // A wrong answer comes back in ten minutes; a right one after the box's interval.
        let delay = correct ? Self.reviewIntervals[box] * 86_400 : 600
        reviewDue[word.id] = now.timeIntervalSince1970 + delay
    }

    // MARK: Results

    /// Records a quiz or speaking result. A right answer clears the word from Mistakes.
    func record(_ word: Word, correct: Bool) {
        addPoints(correct ? 2 : 1)
        scheduleReview(word, correct: correct)
        if correct {
            knownWords.insert(word.id)
            mistakes.removeAll { $0 == word.id }
        } else if !mistakes.contains(word.id) {
            mistakes.insert(word.id, at: 0)
        }
    }

    func recordSpoken(_ word: Word) {
        spokenWords.insert(word.id)
        addPoints(2)
    }

    func passStage(_ stage: Stage) { passedStages.insert(stage.number) }

    // MARK: Level up

    /// Share of a level's words a learner needs before the level-up test is suggested.
    static let levelUpShare = 0.8

    /// Words of a level answered right at least once.
    func learnedCount(at level: WordLevel) -> Int {
        WordBank.words(levels: level...level).filter { knownWords.contains($0.id) }.count
    }

    func isReadyForLevelUp(from level: WordLevel) -> Bool {
        let total = WordBank.words(levels: level...level).count
        return total > 0 && Double(learnedCount(at: level)) >= Double(total) * Self.levelUpShare
    }

    /// Moves the learner to the next level after a passed level-up test.
    func levelUp(from passed: WordLevel) {
        guard let next = passed.next, level <= passed else { return }
        level = next
    }

    func isStageUnlocked(_ stage: Stage) -> Bool {
        stage.number == 1 || passedStages.contains(stage.number - 1) || passedStages.contains(stage.number)
    }

    func updateBestSpeak(_ streak: Int) {
        if streak > bestSpeakStreak { bestSpeakStreak = streak }
    }

    // MARK: Daily streak

    static func weekKey(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return String(format: "%04d-%02d", c.yearForWeekOfYear ?? 0, c.weekOfYear ?? 0)
    }

    static func dayKey(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    func markActiveToday(now: Date = Date(), calendar: Calendar = .current) {
        let today = Self.dayKey(now, calendar: calendar)
        guard lastActiveDay != today else { return }
        let yesterday = calendar.date(byAdding: .day, value: -1, to: now).map { Self.dayKey($0, calendar: calendar) }
        let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: now).map { Self.dayKey($0, calendar: calendar) }
        if lastActiveDay == yesterday {
            dayStreak += 1
        } else if lastActiveDay != nil, lastActiveDay == twoDaysAgo, freezeWeek != Self.weekKey(now, calendar: calendar) {
            // One missed day: the weekly streak freeze keeps the streak alive.
            freezeWeek = Self.weekKey(now, calendar: calendar)
            dayStreak += 1
        } else {
            dayStreak = 1
        }
        if dayStreak > bestDayStreak { bestDayStreak = dayStreak }
        lastActiveDay = today
    }

    /// Adds activity points for today (and counts today for the streak).
    func addPoints(_ points: Int, now: Date = Date()) {
        activity[Self.dayKey(now), default: 0] += points
        markActiveToday(now: now)
    }

    func points(on date: Date) -> Int { activity[Self.dayKey(date)] ?? 0 }

    /// The streak shown today: it resets to 0 if the learner missed yesterday.
    func visibleDayStreak(now: Date = Date(), calendar: Calendar = .current) -> Int {
        let today = Self.dayKey(now, calendar: calendar)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: now).map { Self.dayKey($0, calendar: calendar) }
        let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: now).map { Self.dayKey($0, calendar: calendar) }
        if lastActiveDay == today || lastActiveDay == yesterday { return dayStreak }
        if lastActiveDay != nil, lastActiveDay == twoDaysAgo, freezeWeek != Self.weekKey(now, calendar: calendar) { return dayStreak }
        return 0
    }

    func resetProgress() {
        savedWords = []; mistakes = []; passedStages = []; knownWords = []; spokenWords = []
        dayStreak = 0; bestSpeakStreak = 0; lastActiveDay = nil; bestDayStreak = 0; activity = [:]
        reviewBox = [:]; reviewDue = [:]
        recentSearches = []; savedLookups = []
    }
}
