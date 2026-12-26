import SwiftUI

/// Premium access: a real subscription, or the TestFlight-only tester switch.
extension SubscriptionStore {
    func isPremium(_ progress: ProgressStore) -> Bool {
        #if DEBUG || TESTER_TOOLS
        if progress.testerUnlock { return true }
        #endif
        return hasActiveSubscription
    }
}

/// Levels anyone can use without a subscription.
enum FreeTier {
    static let levels: ClosedRange<WordLevel> = .a1 ... .a2
    static func allows(_ level: WordLevel) -> Bool { levels.contains(level) }
}

/// Header shared by the main tabs: title, PRO button and settings.
struct AppToolbar: ViewModifier {
    var showSearch = false
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var store: SubscriptionStore
    @State private var showSettings = false
    @State private var showPaywall = false
    @State private var showDictionary = false

    func body(content: Content) -> some View {
        content
            .toolbarBackground(Theme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 8) {
                        CrownMark(size: 18)
                        Text("Empress Words").font(.system(.headline, design: .serif)).foregroundStyle(Theme.cream)
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    let streak = progress.visibleDayStreak()
                    Label("\(streak)", systemImage: "flame.fill")
                        .labelStyle(.titleAndIcon)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(streak > 0 ? Theme.amber : Theme.muted)
                        .accessibilityLabel(language.t("streak.days", streak))
                    if !store.isPremium(progress) {
                        Button { showPaywall = true } label: {
                            Text("PRO").font(.caption.weight(.heavy)).padding(.horizontal, 10).padding(.vertical, 5)
                                .overlay(Capsule().stroke(Theme.amber, lineWidth: 1.5))
                        }
                    }
                    if showSearch {
                        Button { showDictionary = true } label: { Image(systemName: "magnifyingglass") }
                            .accessibilityLabel(language.t("dict.title"))
                    }
                    Button { showSettings = true } label: { Image(systemName: "gearshape.fill") }
                        .accessibilityLabel(language.t("settings.title"))
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .fullScreenCover(isPresented: $showDictionary) { DictionaryView() }
    }
}

extension View {
    func appToolbar(search: Bool = false) -> some View { modifier(AppToolbar(showSearch: search)) }

    func screenBackground() -> some View {
        background(Theme.backgroundGradient.ignoresSafeArea())
    }
}

/// The example sentence with the word in amber.
struct HighlightedExample: View {
    let word: Word
    var font: Font = .body

    var body: some View {
        Text(Self.attributed(word))
            .font(font)
            .foregroundStyle(Theme.cream)
    }

    static func attributed(_ word: Word) -> AttributedString {
        var text = AttributedString(word.ex)
        let lower = word.ex.lowercased()
        let target = word.w.lowercased()
        let candidates = [target, String(target.prefix(max(3, target.count - 2))), String(target.prefix(4))]
        for candidate in candidates where !candidate.isEmpty {
            guard let range = lower.range(of: candidate) else { continue }
            // Extend to the end of the word so "applied" is highlighted whole.
            var end = range.upperBound
            while end < lower.endIndex, lower[end].isLetter { end = lower.index(after: end) }
            let start = lower.distance(from: lower.startIndex, to: range.lowerBound)
            let length = lower.distance(from: range.lowerBound, to: end)
            let attrStart = text.index(text.startIndex, offsetByCharacters: start)
            let attrEnd = text.index(attrStart, offsetByCharacters: length)
            text[attrStart..<attrEnd].foregroundColor = Theme.amber
            text[attrStart..<attrEnd].font = .body.weight(.semibold)
            break
        }
        return text
    }
}

/// Speaker buttons for normal and slow speed.
struct ListenButtons: View {
    @EnvironmentObject private var voice: Voice
    @EnvironmentObject private var language: LanguageStore
    let text: String

    var body: some View {
        HStack(spacing: 10) {
            Button { voice.say(text) } label: { Image(systemName: "speaker.wave.2.fill") }
                .accessibilityLabel(language.t("word.listen"))
            Button { voice.say(text, slow: true) } label: { Image(systemName: "tortoise.fill") }
                .accessibilityLabel(language.t("word.listenSlow"))
        }
        .font(.title3)
        .foregroundStyle(Theme.amber)
    }
}

/// The main word card.
struct WordCardView: View {
    @EnvironmentObject private var language: LanguageStore
    let word: Word

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(word.lvl.rawValue).font(.caption.weight(.heavy)).padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Theme.magenta.opacity(0.85), in: Capsule())
                Text(WordBank.posLabel(word.pos)).font(.caption.weight(.semibold)).foregroundStyle(Theme.muted)
                Spacer()
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(word.w)
                    .font(.system(size: 44, weight: .bold, design: .serif))
                    .foregroundStyle(Theme.cream)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                HStack(spacing: 12) {
                    Text("/\(word.ipa)/").font(.title3.monospaced()).foregroundStyle(Theme.muted)
                    ListenButtons(text: word.w)
                }
            }
            if language.current.hasMeanings {
                Text(language.meaning(of: word))
                    .font(.system(size: 28, weight: .semibold, design: .serif))
                    .foregroundStyle(Theme.amber)
            }
            Divider().overlay(Theme.amber.opacity(0.3))
            VStack(alignment: .leading, spacing: 6) {
                Label(language.t("word.definition"), systemImage: "text.book.closed")
                    .font(.caption.weight(.bold)).foregroundStyle(Theme.muted)
                Text(word.definition(in: language.current)).foregroundStyle(Theme.cream)
                if language.current.hasMeanings {
                    Text(word.def).font(.footnote).foregroundStyle(Theme.muted)
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label(language.t("word.example"), systemImage: "quote.bubble")
                        .font(.caption.weight(.bold)).foregroundStyle(Theme.muted)
                    Spacer()
                    ListenButtons(text: word.ex).font(.body)
                }
                HighlightedExample(word: word)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

/// "Say it" microphone panel: listens once and says whether the word was right.
struct SayItPanel: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var voice: Voice
    @StateObject private var recognizer = SpeechRecognizer()
    let word: Word
    var onResult: (Bool) -> Void = { _ in }

    @State private var result: Bool?
    /// True between a tap on the microphone and the result, so a reset never counts as an answer.
    @State private var awaitingResult = false

    var body: some View {
        VStack(spacing: 12) {
            Button {
                Task { await toggle() }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: recognizer.isRecording ? "waveform" : "mic.fill")
                        .symbolEffect(.variableColor.iterative, isActive: recognizer.isRecording)
                    Text(recognizer.isRecording ? language.t("say.listening") : language.t("say.button"))
                }
            }
            .buttonStyle(PrimaryButtonStyle())

            if let problem = recognizer.problem {
                Text(problem == .permissionDenied ? language.t("say.permission") : language.t("say.unavailable"))
                    .font(.footnote).foregroundStyle(Theme.bad).multilineTextAlignment(.center)
            } else if let result {
                HStack(spacing: 8) {
                    Image(systemName: result ? "checkmark.circle.fill" : "arrow.counterclockwise.circle.fill")
                    Text(result ? language.t("say.correct") : language.t("say.tryAgain"))
                }
                .font(.headline)
                .foregroundStyle(result ? Theme.good : Theme.bad)
                if !result, !recognizer.transcript.isEmpty {
                    Text(language.t("say.heard", recognizer.transcript)).font(.footnote).foregroundStyle(Theme.muted)
                }
            }
        }
        .onChange(of: recognizer.isRecording) { _, recording in
            if !recording { evaluate() }
        }
        .onChange(of: word.id) { _, _ in
            awaitingResult = false
            recognizer.reset()
            result = nil
        }
        .onDisappear { recognizer.stop() }
    }

    private func toggle() async {
        if recognizer.isRecording { recognizer.stop(); return }
        voice.stop()
        result = nil
        awaitingResult = true
        await recognizer.start(expecting: word.w)
        if recognizer.problem != nil { awaitingResult = false }
    }

    private func evaluate() {
        guard awaitingResult, recognizer.problem == nil else { return }
        let target = word
        // A final transcript can arrive a moment after the microphone stops.
        Task {
            // Wait for the final result (it carries the confidence), at most about 1.5 seconds.
            for _ in 0..<15 where !recognizer.hasFinalResult {
                try? await Task.sleep(for: .milliseconds(100))
            }
            guard awaitingResult, !recognizer.isRecording, target.id == word.id else { return }
            awaitingResult = false
            let ok = PronunciationCheck.matches(target: word.w, heard: recognizer.transcript,
                                                confidence: recognizer.hasFinalResult ? recognizer.confidence : nil)
            result = ok
            Feedback.play(correct: ok)
            if ok {
                progress.recordSpoken(word)
            } else {
                // Let the "wrong" tone finish, then say the word slowly.
                try? await Task.sleep(for: .milliseconds(550))
                if target.id == word.id, !recognizer.isRecording { voice.say(word.w, slow: true) }
            }
            onResult(ok)
        }
    }
}

/// Shown in place of locked content.
struct LockedCard: View {
    @EnvironmentObject private var language: LanguageStore
    @State private var showPaywall = false
    let message: String

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "lock.fill").font(.largeTitle).foregroundStyle(Theme.amber)
            Text(message).multilineTextAlignment(.center).foregroundStyle(Theme.cream)
            Button(language.t("paywall.unlock")) { showPaywall = true }.buttonStyle(PrimaryButtonStyle())
        }
        .cardStyle()
        .sheet(isPresented: $showPaywall) { PaywallView() }
    }
}

/// Main section picker: Topics · Everyday English · Adjectives · Phrasal verbs.
struct SectionChips: View {
    @EnvironmentObject private var language: LanguageStore
    @Binding var selection: WordSection

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(WordSection.allCases) { section in
                    Button { selection = section } label: {
                        HStack(spacing: 6) {
                            Text(section.emoji)
                            Text(language.t(section.key)).font(.subheadline.weight(.bold))
                        }
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .foregroundStyle(selection == section ? Theme.background : Theme.cream)
                        .background(selection == section ? Theme.magenta : Theme.surfaceHigh, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 1)
        }
    }
}

/// Horizontal subsection filter: "All" plus every category of the section with enough words in the levels.
struct CategoryChips: View {
    @EnvironmentObject private var language: LanguageStore
    let levels: ClosedRange<WordLevel>
    var section: WordSection = .topics
    @Binding var selection: WordCategory?

    /// A single level shows only the topics offered at that level, and only once they hold 25+ words.
    /// "All levels" shows every topic.
    private var singleLevel: WordLevel? { levels.lowerBound == levels.upperBound ? levels.lowerBound : nil }
    private var minimum: Int { singleLevel == nil ? 1 : 25 }

    private var words: [Word] { WordBank.words(levels: levels, section: section, category: nil) }

    private var available: [WordCategory] {
        let words = words
        let minimum = minimum
        return WordCategory.allCases.filter { category in
            category.section == section
                && (singleLevel.map { category.offeredLevels.contains($0) } ?? true)
                && words.filter { $0.category == category }.count >= minimum
        }
    }

    private func count(_ category: WordCategory) -> Int { words.filter { $0.category == category }.count }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(title: language.t("cat.all"), emoji: "✨", count: words.count,
                     selected: selection == nil) { selection = nil }
                ForEach(available) { category in
                    chip(title: language.t(category.key), emoji: category.emoji, count: count(category),
                         selected: selection == category) { selection = category }
                }
            }
            .padding(.horizontal, 1)
        }
        .onChange(of: levels) { _, _ in resetIfMissing() }
        .onChange(of: section) { _, _ in resetIfMissing() }
    }

    private func resetIfMissing() {
        if let selection, !available.contains(selection) { self.selection = nil }
    }

    private func chip(title: String, emoji: String, count: Int, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(emoji)
                Text(title).font(.subheadline.weight(.semibold))
                Text("\(count)").font(.caption.weight(.bold)).opacity(0.7)
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .foregroundStyle(selected ? Theme.background : Theme.cream)
            .background(selected ? Theme.amber : Theme.surfaceHigh, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// Shown when a section has no words at the chosen level.
struct EmptyLevelNote: View {
    @EnvironmentObject private var language: LanguageStore
    var body: some View {
        VStack(spacing: 10) {
            Text("🔍").font(.system(size: 48))
            Text(language.t("section.emptyLevel")).multilineTextAlignment(.center).foregroundStyle(Theme.cream)
        }
        .frame(maxWidth: .infinity).cardStyle()
    }
}
