import Foundation

/// The learner's own language. Words are always English; meanings are shown in this language.
enum NativeLanguage: String, CaseIterable, Identifiable, Codable, Sendable {
    case tr, es, pt, de, ru, uk, en

    var id: String { rawValue }

    /// Shown in the picker in the language itself.
    var nativeName: String {
        switch self {
        case .tr: return "Türkçe"
        case .es: return "Español"
        case .pt: return "Português"
        case .de: return "Deutsch"
        case .ru: return "Русский"
        case .uk: return "Українська"
        case .en: return "English"
        }
    }

    var locale: Locale { Locale(identifier: rawValue) }
    var hasMeanings: Bool { self != .en }
}

extension NativeLanguage {
    /// Best guess at the learner's language from the device: the first supported (non-English)
    /// preferred language, then the region, then English.
    static var deviceGuess: NativeLanguage {
        let preferred = Locale.preferredLanguages.compactMap { identifier -> NativeLanguage? in
            let code = Locale(identifier: identifier).language.languageCode?.identifier ?? ""
            guard let language = NativeLanguage(rawValue: code), language.hasMeanings else { return nil }
            return language
        }
        let fromRegion = regionLanguage
        // A phone set up in Türkiye with Turkish anywhere in its language list → Turkish,
        // even if another learned language (e.g. Russian) is listed first.
        if let fromRegion, preferred.contains(fromRegion) { return fromRegion }
        if let first = preferred.first { return first }
        return fromRegion ?? .en
    }

    private static var regionLanguage: NativeLanguage? {
        switch Locale.current.region?.identifier ?? "" {
        case "TR", "CY": return .tr
        case "ES", "MX", "AR", "CO", "CL", "PE", "VE", "EC", "GT", "CU", "BO", "DO", "HN", "PY", "SV", "NI", "CR", "PA", "UY": return .es
        case "BR", "PT", "AO", "MZ": return .pt
        case "DE", "AT", "CH", "LI": return .de
        case "RU", "BY", "KZ", "KG": return .ru
        case "UA": return .uk
        default: return nil
        }
    }
}


/// CEFR level of a word.
enum WordLevel: String, CaseIterable, Identifiable, Codable, Comparable, Sendable {
    case a1 = "A1", a2 = "A2", b1 = "B1", b2 = "B2", c1 = "C1", c2 = "C2"

    var id: String { rawValue }
    var rank: Int { Self.allCases.firstIndex(of: self) ?? 0 }
    static func < (lhs: WordLevel, rhs: WordLevel) -> Bool { lhs.rank < rhs.rank }
}

struct Word: Codable, Identifiable, Hashable, Sendable {
    let id: String
    /// The English word or short phrase.
    let w: String
    let ipa: String
    /// Part of speech: n, v, adj, adv, phr, prep, conj.
    let pos: String
    let lvl: WordLevel
    /// Simple English definition.
    let def: String
    /// English example sentence that contains the word.
    let ex: String
    /// Meaning in each native language, keyed by NativeLanguage raw value.
    let m: [String: String]
    /// Simple definition in each native language, keyed by NativeLanguage raw value.
    var d: [String: String]? = nil
    /// Emoji picture for the picture cards.
    var e: String? = nil
    /// Topic category id (see WordCategory).
    var c: String? = nil
    /// Exact picture for the Pictures tab, only when an emoji really shows the word.
    var p: String? = nil

    var category: WordCategory { c.flatMap(WordCategory.init(rawValue:)) ?? (lvl <= .a2 ? .everyday : .ideas) }

    var text: String { w }

    /// Meaning in the learner's language, or the English definition for English-only learners.
    func meaning(in language: NativeLanguage) -> String {
        guard language.hasMeanings, let value = m[language.rawValue], !value.isEmpty else { return def }
        return value
    }

    /// Definition in the learner's language, or the English definition.
    func definition(in language: NativeLanguage) -> String {
        guard language.hasMeanings, let value = d?[language.rawValue], !value.isEmpty else { return def }
        return value
    }
}

/// All words, loaded once from the bundled words_*.json files (one file per level).
enum WordBank {
    static let all: [Word] = load(bundle: .main)

    static func load(bundle: Bundle) -> [Word] {
        var words: [Word] = []
        for level in WordLevel.allCases {
            let name = "words_\(level.rawValue.lowercased())"
            guard let url = bundle.url(forResource: name, withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let decoded = try? JSONDecoder().decode([Word].self, from: data) else { continue }
            words.append(contentsOf: decoded)
        }
        return words
    }

    static func words(levels: ClosedRange<WordLevel>, from source: [Word] = all) -> [Word] {
        source.filter { levels.contains($0.lvl) }
    }

    static func word(id: String) -> Word? { all.first { $0.id == id } }

    /// A word that changes every `hours` hours and is the same on every device for that slot.
    /// The widget and the app use the same rule, so the widget word matches "Word of the hour".
    static func rotatingWord(at date: Date, levels: ClosedRange<WordLevel>, hours: Int = 1,
                             from source: [Word] = all) -> Word? {
        let pool = words(levels: levels, from: source)
        guard !pool.isEmpty else { return nil }
        let slot = Int(date.timeIntervalSince1970) / (3600 * max(1, hours))
        // Fixed multiplier spreads neighbouring slots across the list instead of walking it in order.
        let index = (slot &* 7919) % pool.count
        return pool[(index + pool.count) % pool.count]
    }

    /// Part of speech labels are shown in English in every language.
    static func posLabel(_ pos: String) -> String {
        switch pos {
        case "n": return "noun"
        case "v": return "verb"
        case "adj": return "adjective"
        case "adv": return "adverb"
        case "phr": return "phrase"
        case "pv": return "phrasal verb"
        case "prep": return "preposition"
        case "conj": return "conjunction"
        case "pron": return "pronoun"
        default: return pos
        }
    }
}

/// Topics the words are grouped into.
enum WordCategory: String, CaseIterable, Identifiable, Sendable {
    case family, routine, home, furniture, food, clothes, shopping, weather, animals, hobbies, sports, feelings,
         transport, travel, city, jobs, work, school, health, body, numbers, calendar, colours, time, people, nature,
         communication, thinking, goals, problems, describing, everyday, ideas
    // Everyday English (life-skills situations)
    case personal, doctor, schoolNurse, pharmacy, emergency, apartment, bills, trafficSafety,
         license, publicTransport, bank, townServices, atSchool, support, onlineSafety, college
    // Business English
    case bizMeetings, bizEmails, bizPresentations, bizMarketing, bizSales, bizManagement, bizFinance, bizNegotiation
    // Professional English (specialist vocabulary)
    case medical, legal, tech, engineering, hospitality, aviation, trucking
    // "More words": small groups (under 25 words at a level) collected per section
    case moreTopics, moreEveryday, moreBusiness, moreProfessional

    var section: WordSection {
        switch self {
        case .personal, .doctor, .schoolNurse, .pharmacy, .emergency, .apartment, .bills, .trafficSafety,
             .license, .publicTransport, .bank, .townServices, .atSchool, .support, .onlineSafety, .college,
             .moreEveryday:
            return .everyday
        case .bizMeetings, .bizEmails, .bizPresentations, .bizMarketing, .bizSales, .bizManagement, .bizFinance,
             .bizNegotiation, .moreBusiness:
            return .business
        case .medical, .legal, .tech, .engineering, .hospitality, .aviation, .trucking, .moreProfessional:
            return .professional
        default:
            return .topics
        }
    }

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .family: "👨‍👩‍👧"
        case .numbers: "🔢"
        case .calendar: "📅"
        case .colours: "🎨"
        case .body: "🧍"
        case .furniture: "🛋️"
        case .clothes: "👕"
        case .jobs: "🧑‍🔧"
        case .sports: "⚽"
        case .animals: "🐾"
        case .routine: "🌅"
        case .hobbies: "🎸"
        case .transport: "🚌"
        case .personal: "🪪"
        case .doctor: "🩺"
        case .schoolNurse: "🩹"
        case .pharmacy: "💊"
        case .emergency: "🚨"
        case .apartment: "🔧"
        case .bills: "🧾"
        case .trafficSafety: "🚦"
        case .license: "🚗"
        case .publicTransport: "🚇"
        case .bank: "🏦"
        case .townServices: "🏛️"
        case .atSchool: "🏫"
        case .support: "🤝"
        case .onlineSafety: "🔒"
        case .college: "🎓"
        case .home: "🏠"
        case .food: "🍽️"
        case .shopping: "🛍️"
        case .weather: "🌦️"
        case .health: "🩺"
        case .travel: "✈️"
        case .city: "🏙️"
        case .work: "💼"
        case .school: "🎓"
        case .feelings: "😊"
        case .time: "⏰"
        case .people: "🧑"
        case .nature: "🌳"
        case .everyday: "🔁"
        case .ideas: "💡"
        case .communication: "💬"
        case .thinking: "🤔"
        case .goals: "🎯"
        case .problems: "🧩"
        case .describing: "🔍"
        case .bizMeetings: "📅"
        case .bizEmails: "📧"
        case .bizPresentations: "📊"
        case .bizMarketing: "📣"
        case .bizSales: "🤝"
        case .bizManagement: "👔"
        case .bizFinance: "💹"
        case .bizNegotiation: "⚖️"
        case .medical: "🩻"
        case .legal: "⚖️"
        case .tech: "💻"
        case .engineering: "⚙️"
        case .hospitality: "🛎️"
        case .aviation: "✈️"
        case .trucking: "🚚"
        case .moreTopics, .moreEveryday, .moreBusiness, .moreProfessional: "➕"
        }
    }

    /// Localized name key (cat.family, …).
    var key: String { isMoreWords ? "cat.more" : "cat.\(rawValue)" }

    /// The "More words" topic of a section (words from groups too small to be a topic at that level).
    var isMoreWords: Bool { [.moreTopics, .moreEveryday, .moreBusiness, .moreProfessional].contains(self) }
}

/// The four main parts of the word list.
enum WordSection: String, CaseIterable, Identifiable, Sendable {
    case topics, everyday, business, professional

    var id: String { rawValue }
    var emoji: String {
        switch self {
        case .topics: "🗂️"
        case .everyday: "🏙️"
        case .business: "💼"
        case .professional: "🧑‍⚕️"
        }
    }
    var key: String { "section.\(rawValue)" }

    /// Whether this section is split into subsections (category chips).
    var hasCategories: Bool { true }

    func contains(_ word: Word) -> Bool {
        switch self {
        case .topics: word.category.section == .topics
        case .everyday: word.category.section == .everyday
        case .business: word.category.section == .business
        case .professional: word.category.section == .professional
        }
    }
}

extension WordBank {
    /// Fewest words a level needs in a section before its level button is shown.
    static let minimumPerLevel = 25

    /// Levels that have enough words in a section to be offered.
    static func levels(with section: WordSection) -> [WordLevel] {
        WordLevel.allCases.filter { words(level: $0, section: section, category: nil).count >= minimumPerLevel }
    }

    /// Levels to offer for a topic: the levels it has words for, or the section's levels when no topic is chosen.
    static func levels(with section: WordSection, category: WordCategory?) -> [WordLevel] {
        guard let category else { return levels(with: section) }
        return WordLevel.allCases.filter { category.offeredLevels.contains($0) }
    }

    /// The offered level nearest to `level` (the lower one on a tie), or nil if none.
    static func nearest(to level: WordLevel, in offered: [WordLevel]) -> WordLevel? {
        offered.min { abs($0.rank - level.rank) < abs($1.rank - level.rank) }
    }

    /// Words of one level in a section, optionally narrowed to one subsection.
    static func words(level: WordLevel, section: WordSection, category: WordCategory?) -> [Word] {
        words(levels: level...level, section: section, category: category)
    }

    /// Words of a range of levels in a section, optionally narrowed to one subsection.
    static func words(levels: ClosedRange<WordLevel>, section: WordSection, category: WordCategory?) -> [Word] {
        words(levels: levels).filter { word in
            section.contains(word) && (category == nil || word.category == category)
        }
    }
}

// MARK: Dictionary search

extension WordBank {
    /// Folds case and accents so "Кошелек" finds "кошелёк" and "cafe" finds "café".
    static func normalize(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Words whose English form or meaning in `language` matches the query, best matches first.
    static func search(_ query: String, language: NativeLanguage, limit: Int = 30) -> [Word] {
        let q = normalize(query)
        guard !q.isEmpty else { return [] }
        var scored: [(score: Int, word: Word)] = []
        for word in all {
            var score = Int.max
            let english = normalize(word.w)
            if english == q { score = 0 }
            else if english.hasPrefix(q) { score = 20 }
            else if q.count >= 3, english.contains(q) { score = 50 }
            if language.hasMeanings, let raw = word.m[language.rawValue], !raw.isEmpty {
                let meaning = normalize(raw)
                let parts = meaning
                    .components(separatedBy: CharacterSet(charactersIn: ",;/()"))
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                if parts.contains(q) { score = min(score, 10) }
                else if parts.contains(where: { $0.hasPrefix(q) }) { score = min(score, 30) }
                else if q.count >= 3, meaning.contains(q) { score = min(score, 60) }
            }
            if score < Int.max { scored.append((score + min(word.w.count, 9), word)) }
        }
        return scored.sorted { $0.score < $1.score }.prefix(limit).map(\.word)
    }
}

extension WordBank {
    /// Fewest pictures a level needs before the Pictures tab offers it.
    static let minimumPictures = 10

    /// Words with an exact picture, in the given levels.
    static func pictureWords(levels: ClosedRange<WordLevel>) -> [Word] {
        words(levels: levels).filter { $0.p != nil }
    }

    /// Levels with enough exact pictures.
    static var pictureLevels: [WordLevel] {
        WordLevel.allCases.filter { pictureWords(levels: $0...$0).count >= minimumPictures }
    }
}

extension WordLevel {
    /// The level after this one, or nil at C2.
    var next: WordLevel? {
        let all = WordLevel.allCases
        let i = rank + 1
        return i < all.count ? all[i] : nil
    }
}
