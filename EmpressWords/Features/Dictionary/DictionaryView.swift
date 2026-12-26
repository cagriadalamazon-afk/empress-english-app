import SwiftUI
#if canImport(Translation)
import Translation
#endif

/// Dictionary: search the app's own words in English or the learner's language,
/// and translate any other word with Apple's on-device translator.
struct DictionaryView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var voice: Voice

    @State private var query = ""
    @FocusState private var fieldFocused: Bool
    /// true: learner's language → English; false: English → learner's language.
    @State private var fromNative = true
    @State private var directionTouched = false
    @State private var request: TranslationRequest?
    @State private var result: TranslationResult?
    @State private var translating = false
    @State private var showSystemSheet = false

    private var native: NativeLanguage { language.current }
    private var trimmed: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var matches: [Word] { WordBank.search(trimmed, language: native) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    searchField
                    if trimmed.isEmpty {
                        recentSection
                        myWordsSection
                    } else {
                        if !matches.isEmpty { matchesSection }
                        translateSection
                    }
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .screenBackground()
            .navigationTitle(language.t("dict.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Theme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(language.t("common.close")) { dismiss() }
                }
            }
            .navigationDestination(for: Word.self) { DictionaryWordView(word: $0) }
            .modifier(InlineTranslator(request: request) { finished, text in
                guard finished == request else { return }
                translating = false
                result = TranslationResult(source: finished.text, text: text, fromNative: finished.fromNative)
            })
            .modifier(SystemTranslationSheet(isPresented: $showSystemSheet, text: trimmed))
        }
        .tint(Theme.amber)
        .onAppear { fieldFocused = true }
        .onChange(of: query) { _, _ in
            result = nil
            translating = false
            if !directionTouched { fromNative = guessFromNative(trimmed) }
        }
    }

    // MARK: Search field

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted)
            TextField(language.t("dict.placeholder"), text: $query)
                .focused($fieldFocused)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .onSubmit(submit)
                .foregroundStyle(Theme.cream)
            if !query.isEmpty {
                Button { query = ""; directionTouched = false; fieldFocused = true } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.muted)
                }
                .accessibilityLabel(language.t("dict.clear"))
            }
        }
        .font(.title3)
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.amber.opacity(fieldFocused ? 0.8 : 0.25), lineWidth: 1.5))
    }

    // MARK: Empty state

    @ViewBuilder private var recentSection: some View {
        if !progress.recentSearches.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    sectionTitle(language.t("dict.recent"), icon: "clock")
                    Spacer()
                    Button(language.t("dict.clear")) { progress.clearRecentSearches() }
                        .font(.subheadline.weight(.semibold))
                }
                FlowChips(items: progress.recentSearches) { query = $0; submit() }
            }
        } else {
            VStack(spacing: 10) {
                Image(systemName: "character.book.closed.fill").font(.system(size: 44)).foregroundStyle(Theme.amber)
                Text(language.t("dict.hint")).multilineTextAlignment(.center).foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 30)
        }
    }

    @ViewBuilder private var myWordsSection: some View {
        let saved = progress.savedDeck
        let lookups = progress.savedLookupPairs
        if !saved.isEmpty || !lookups.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                sectionTitle(language.t("dict.myWords"), icon: "bookmark.fill")
                ForEach(Array(lookups.enumerated()), id: \.offset) { _, pair in
                    LookupRow(from: pair.from, to: pair.to)
                }
                ForEach(saved.prefix(30)) { word in
                    NavigationLink(value: word) { MatchRow(word: word) }
                }
            }
        }
    }

    // MARK: Results

    private var matchesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(language.t("dict.inApp"), icon: "crown.fill")
            ForEach(matches) { word in
                NavigationLink(value: word) { MatchRow(word: word) }
                    .simultaneousGesture(TapGesture().onEnded { progress.addRecentSearch(trimmed) })
            }
        }
    }

    private var translateSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle(language.t("dict.anyWord"), icon: "globe")
            if matches.isEmpty {
                Text(language.t("dict.notFound")).font(.subheadline).foregroundStyle(Theme.muted)
            }
            if native.hasMeanings { directionToggle }
            if let result {
                resultCard(result)
            } else if translating {
                HStack(spacing: 10) {
                    ProgressView().tint(Theme.amber)
                    Text(language.t("dict.translating")).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading).cardStyle()
            } else {
                Button(action: translate) {
                    Label(language.t("dict.translate"), systemImage: "character.bubble.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .foregroundStyle(Theme.background)
                        .background(Theme.buttonGradient, in: Capsule())
                }
                if !TranslationSupport.available {
                    Text(language.t("dict.needsUpdate")).font(.footnote).foregroundStyle(Theme.muted)
                }
            }
        }
    }

    private var directionToggle: some View {
        let nativeName = native.nativeName
        return Button {
            fromNative.toggle(); directionTouched = true; result = nil
        } label: {
            HStack(spacing: 8) {
                Text(fromNative ? nativeName : "English")
                Image(systemName: "arrow.left.arrow.right")
                Text(fromNative ? "English" : nativeName)
            }
            .font(.subheadline.weight(.bold))
            .padding(.horizontal, 14).padding(.vertical, 8)
            .foregroundStyle(Theme.cream)
            .background(Theme.surfaceHigh, in: Capsule())
        }
        .accessibilityLabel(language.t("dict.swap"))
    }

    private func resultCard(_ result: TranslationResult) -> some View {
        let english = result.fromNative ? result.text : result.source
        return VStack(alignment: .leading, spacing: 12) {
            Text(result.source).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.muted)
            if let text = result.text, !text.isEmpty {
                Text(text)
                    .font(.system(size: 30, weight: .bold, design: .serif))
                    .foregroundStyle(Theme.amber)
                    .textSelection(.enabled)
                HStack(spacing: 16) {
                    if let english, !english.isEmpty { ListenButtons(text: english) }
                    Spacer()
                    let saved = progress.isLookupSaved(from: result.source, to: text)
                    Button { progress.toggleLookup(from: result.source, to: text) } label: {
                        Label(saved ? language.t("home.saved") : language.t("home.save"),
                              systemImage: saved ? "bookmark.fill" : "bookmark")
                            .font(.subheadline.weight(.semibold))
                    }
                }
                Text(language.t("dict.appleNote")).font(.caption).foregroundStyle(Theme.muted)
            } else {
                Text(language.t("dict.failed")).foregroundStyle(Theme.cream)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func sectionTitle(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.subheadline.weight(.heavy))
            .textCase(.uppercase)
            .foregroundStyle(Theme.muted)
    }

    // MARK: Actions

    private func submit() {
        guard !trimmed.isEmpty else { return }
        progress.addRecentSearch(trimmed)
        fieldFocused = false
        if matches.isEmpty { translate() }
    }

    private func translate() {
        guard !trimmed.isEmpty else { return }
        progress.addRecentSearch(trimmed)
        fieldFocused = false
        if TranslationSupport.inline {
            let from = fromNative || !native.hasMeanings
            let source = native.hasMeanings ? (from ? native.rawValue : "en") : nil
            let target = native.hasMeanings ? (from ? "en" : native.rawValue) : "en"
            translating = true
            result = nil
            request = TranslationRequest(text: trimmed, source: source, target: target, fromNative: from)
        } else if TranslationSupport.available {
            showSystemSheet = true
        }
    }

    /// Cyrillic, or letters only the learner's language uses → their language; a known English word → English.
    private func guessFromNative(_ text: String) -> Bool {
        guard native.hasMeanings, !text.isEmpty else { return true }
        let lower = text.lowercased()
        if lower.unicodeScalars.contains(where: { (0x0400...0x04FF).contains($0.value) }) { return true }
        let special: String
        switch native {
        case .tr: special = "çğıöşüâî"
        case .de: special = "äöüß"
        case .es: special = "ñáéíóúü¿¡"
        case .pt: special = "ãõáéíóúâêôàç"
        default: special = ""
        }
        if lower.contains(where: { special.contains($0) }) { return true }
        if WordBank.all.contains(where: { WordBank.normalize($0.w) == WordBank.normalize(text) }) { return false }
        if native == .ru || native == .uk { return false }
        return true
    }
}

// MARK: - Pieces

struct TranslationRequest: Equatable {
    let id = UUID()
    let text: String
    let source: String?
    let target: String
    let fromNative: Bool
}

struct TranslationResult {
    let source: String
    let text: String?
    let fromNative: Bool
}

enum TranslationSupport {
    /// In-app translation (TranslationSession) needs iOS 18.
    static var inline: Bool {
        if #available(iOS 18.0, *) { return true }
        return false
    }
    /// Apple's translation sheet needs iOS 17.4.
    static var available: Bool {
        if #available(iOS 17.4, *) { return true }
        return false
    }
}

/// Runs a TranslationSession on iOS 18+; does nothing on older systems.
private struct InlineTranslator: ViewModifier {
    let request: TranslationRequest?
    let onResult: (TranslationRequest, String?) -> Void

    func body(content: Content) -> some View {
        #if canImport(Translation)
        if #available(iOS 18.0, *) {
            content.modifier(SessionTranslator(request: request, onResult: onResult))
        } else {
            content
        }
        #else
        content
        #endif
    }
}

#if canImport(Translation)
@available(iOS 18.0, *)
private struct SessionTranslator: ViewModifier {
    let request: TranslationRequest?
    let onResult: (TranslationRequest, String?) -> Void
    @State private var configuration: TranslationSession.Configuration?

    func body(content: Content) -> some View {
        content
            .translationTask(configuration) { session in
                guard let request else { return }
                do {
                    let response = try await session.translate(request.text)
                    await MainActor.run { onResult(request, response.targetText) }
                } catch {
                    await MainActor.run { onResult(request, nil) }
                }
            }
            .onChange(of: request) { _, new in
                guard let new else { return }
                let next = TranslationSession.Configuration(
                    source: new.source.map { Locale.Language(identifier: $0) },
                    target: Locale.Language(identifier: new.target))
                if configuration == next { configuration?.invalidate() } else { configuration = next }
            }
    }
}
#endif

/// Apple's translation sheet (iOS 17.4–17.x fallback).
private struct SystemTranslationSheet: ViewModifier {
    @Binding var isPresented: Bool
    let text: String

    func body(content: Content) -> some View {
        #if canImport(Translation)
        if #available(iOS 17.4, *) {
            content.translationPresentation(isPresented: $isPresented, text: text)
        } else {
            content
        }
        #else
        content
        #endif
    }
}

/// One app word in a list: English, meaning, level.
private struct MatchRow: View {
    @EnvironmentObject private var language: LanguageStore
    let word: Word

    var body: some View {
        HStack(spacing: 12) {
            Text(word.e ?? "📘").font(.title2)
            VStack(alignment: .leading, spacing: 2) {
                Text(word.w).font(.headline).foregroundStyle(Theme.cream)
                Text(word.meaning(in: language.current)).font(.subheadline).foregroundStyle(Theme.amber).lineLimit(1)
            }
            Spacer()
            Text(word.lvl.rawValue).font(.caption.weight(.heavy)).padding(.horizontal, 8).padding(.vertical, 4)
                .background(Theme.magenta.opacity(0.85), in: Capsule()).foregroundStyle(Theme.cream)
            Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(Theme.muted)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
    }
}

/// A saved translation.
private struct LookupRow: View {
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var voice: Voice
    let from: String
    let to: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "globe").font(.title3).foregroundStyle(Theme.amber)
            VStack(alignment: .leading, spacing: 2) {
                Text(from).font(.headline).foregroundStyle(Theme.cream)
                Text(to).font(.subheadline).foregroundStyle(Theme.amber).lineLimit(2)
            }
            Spacer()
            Button { progress.toggleLookup(from: from, to: to) } label: { Image(systemName: "bookmark.fill") }
                .foregroundStyle(Theme.amber)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
    }
}

/// Tappable chips that wrap onto new lines.
private struct FlowChips: View {
    let items: [String]
    let onTap: (String) -> Void

    var body: some View {
        WrapLayout(spacing: 8) {
            ForEach(items, id: \.self) { item in
                Button { onTap(item) } label: {
                    Text(item).font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .foregroundStyle(Theme.cream)
                        .background(Theme.surfaceHigh, in: Capsule())
                }
            }
        }
    }
}

private struct WrapLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: min(maxX, width), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// Full word card for a dictionary result, with save and "Say it".
struct DictionaryWordView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    let word: Word

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack {
                    Spacer()
                    Button { progress.toggleSaved(word) } label: {
                        Label(progress.isSaved(word) ? language.t("home.saved") : language.t("home.save"),
                              systemImage: progress.isSaved(word) ? "bookmark.fill" : "bookmark")
                    }
                    .font(.subheadline.weight(.semibold))
                }
                WordCardView(word: word)
                SayItPanel(word: word)
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(word.w)
        .navigationBarTitleDisplayMode(.inline)
    }
}
