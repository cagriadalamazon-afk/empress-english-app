import AppIntents
import SwiftUI
import WidgetKit

// MARK: Configuration (long-press the widget → Edit Widget)

enum WidgetLanguage: String, AppEnum, CaseIterable {
    case auto, tr, es, pt, de, ru, uk, en

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Language"
    static var caseDisplayRepresentations: [WidgetLanguage: DisplayRepresentation] = [
        .auto: "Phone language", .tr: "Türkçe", .es: "Español", .pt: "Português", .de: "Deutsch",
        .ru: "Русский", .uk: "Українська", .en: "English only"
    ]

    var resolved: NativeLanguage {
        if let language = NativeLanguage(rawValue: rawValue) { return language }
        // The widget has no translations of its own, so Locale.current is always English here.
        return NativeLanguage.deviceGuess
    }
}

enum WidgetLevel: String, AppEnum, CaseIterable {
    case a1, a2, b1, b2, c1, c2, all

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Level"
    static var caseDisplayRepresentations: [WidgetLevel: DisplayRepresentation] = [
        .a1: "A1 · Beginner", .a2: "A2 · Elementary", .b1: "B1 · Intermediate",
        .b2: "B2 · Upper intermediate", .c1: "C1 · Advanced", .c2: "C2 · Proficient", .all: "All levels"
    ]

    var range: ClosedRange<WordLevel> {
        switch self {
        case .a1: return .a1 ... .a1
        case .a2: return .a2 ... .a2
        case .b1: return .b1 ... .b1
        case .b2: return .b2 ... .b2
        case .c1: return .c1 ... .c1
        case .c2: return .c2 ... .c2
        case .all: return .a1 ... .c2
        }
    }
}

struct WordWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Word widget"
    static var description = IntentDescription("Choose the meaning language and the word level.")

    @Parameter(title: "Language", default: .auto)
    var language: WidgetLanguage

    @Parameter(title: "Level", default: .a2)
    var level: WidgetLevel
}

// MARK: Timeline

struct WordEntry: TimelineEntry {
    let date: Date
    let word: Word
    let language: NativeLanguage
}

struct WordProvider: AppIntentTimelineProvider {
    static let sample = Word(id: "a2-practice", w: "practice", ipa: "ˈpræk.tɪs", pos: "n", lvl: .a2,
                             def: "Doing something many times to get better.",
                             ex: "Speaking needs a lot of practice.",
                             m: ["tr": "pratik", "es": "práctica", "pt": "prática", "de": "Übung",
                                 "ru": "практика", "uk": "практика"],
                             d: ["tr": "Daha iyi olmak için bir şeyi defalarca yapmak."])

    func placeholder(in context: Context) -> WordEntry {
        WordEntry(date: Date(), word: Self.sample, language: WidgetLanguage.auto.resolved)
    }

    func snapshot(for configuration: WordWidgetIntent, in context: Context) async -> WordEntry {
        entry(at: Date(), configuration)
    }

    func timeline(for configuration: WordWidgetIntent, in context: Context) async -> Timeline<WordEntry> {
        // One word per hour, starting at the top of the current hour, for the next 12 hours.
        let calendar = Calendar.current
        let now = Date()
        let start = calendar.dateInterval(of: .hour, for: now)?.start ?? now
        let entries = (0..<12).compactMap { offset -> WordEntry? in
            guard let date = calendar.date(byAdding: .hour, value: offset, to: start) else { return nil }
            return entry(at: date, configuration)
        }
        return Timeline(entries: entries, policy: .atEnd)
    }

    private func entry(at date: Date, _ configuration: WordWidgetIntent) -> WordEntry {
        let word = WordBank.rotatingWord(at: date, levels: configuration.level.range) ?? Self.sample
        return WordEntry(date: date, word: word, language: configuration.language.resolved)
    }
}

// MARK: Views

private enum WidgetColors {
    static let top = Color(red: 0.24, green: 0.12, blue: 0.37)
    static let bottom = Color(red: 0.10, green: 0.04, blue: 0.18)
    static let amber = Color(red: 0.96, green: 0.70, blue: 0.26)
    static let cream = Color(red: 0.99, green: 0.96, blue: 0.91)
    static let muted = Color(red: 0.78, green: 0.72, blue: 0.86)
}

struct WordWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WordEntry

    private var meaning: String { entry.word.meaning(in: entry.language) }
    private var definition: String { entry.word.definition(in: entry.language) }

    var body: some View {
        content
            .widgetURL(URL(string: "empresswords://word/\(entry.word.id)"))
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryInline:
            Text("\(entry.word.w) · \(meaning)")
                .containerBackground(for: .widget) { Color.clear }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.word.w).font(.headline).widgetAccentable().lineLimit(1).minimumScaleFactor(0.7)
                Text(meaning).font(.caption).lineLimit(1).minimumScaleFactor(0.7)
                Text("/\(entry.word.ipa)/").font(.caption2).foregroundStyle(.secondary).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .containerBackground(for: .widget) { Color.clear }
        case .systemMedium:
            HStack(alignment: .top, spacing: 14) {
                header(large: true)
                Spacer(minLength: 0)
            }
            .containerBackground(for: .widget) { background }
        default:
            header(large: false)
                .containerBackground(for: .widget) { background }
        }
    }

    private var background: some View {
        LinearGradient(colors: [WidgetColors.top, WidgetColors.bottom], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private func header(large: Bool) -> some View {
        VStack(alignment: .leading, spacing: large ? 4 : 3) {
            HStack(spacing: 4) {
                Image(systemName: "crown.fill").foregroundStyle(WidgetColors.amber)
                Text(entry.word.lvl.rawValue).fontWeight(.heavy).foregroundStyle(WidgetColors.muted)
            }
            .font(.caption2)
            Spacer(minLength: 0)
            Text(entry.word.w)
                .font(.system(size: large ? 30 : 24, weight: .bold, design: .serif))
                .foregroundStyle(WidgetColors.cream).lineLimit(1).minimumScaleFactor(0.5)
            if large {
                Text("/\(entry.word.ipa)/").font(.caption).foregroundStyle(WidgetColors.muted).lineLimit(1)
            }
            if entry.language.hasMeanings {
                Text(meaning).font(large ? .headline : .subheadline).fontWeight(.semibold)
                    .foregroundStyle(WidgetColors.amber).lineLimit(1).minimumScaleFactor(0.6)
            }
            Text(definition).font(.caption)
                .foregroundStyle(entry.language.hasMeanings ? WidgetColors.cream.opacity(0.85) : WidgetColors.amber)
                .lineLimit(large ? 2 : 3).minimumScaleFactor(0.8)
            if large {
                Text(entry.word.ex).font(.caption2).italic().foregroundStyle(WidgetColors.muted).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

struct WordWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "EmpressWordWidget", intent: WordWidgetIntent.self, provider: WordProvider()) { entry in
            WordWidgetView(entry: entry)
        }
        .configurationDisplayName("Empress Words")
        .description("A new English word every hour, with its meaning in your language.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

@main
struct EmpressWidgetBundle: WidgetBundle {
    var body: some Widget {
        WordWidget()
        QuizWidget()
    }
}
