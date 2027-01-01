import SwiftUI

/// Word cards for one level, starting with the same "word of the hour" the widget shows.
struct HomeView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var store: SubscriptionStore
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var voice: Voice
    @State private var showTrialOffer = false

    @State private var level: WordLevel = .a1
    /// "All levels": every level at once (Everyday English starts this way).
    @State private var allLevels = false
    private var levels: ClosedRange<WordLevel> { allLevels ? WordLevel.a1 ... progress.level : level...level }
    @State private var section: WordSection = .topics
    @State private var category: WordCategory?
    @State private var index = 0
    @State private var didSetUp = false
    @GestureState private var dragX: CGFloat = 0

    private var deck: [Word] { WordBank.words(levels: levels, section: section, category: category) }
    private func isLocked(_ word: Word) -> Bool { !FreeTier.allows(word.lvl) && !store.isPremium(progress) }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                ContinueLessonButton()
                StarterChecklistCard()
                LevelProgressCard()
                TopicSelector(section: $section, category: $category, levels: levels, count: deck.count)
                    .onChange(of: section) { _, _ in
                        if category?.section != section { category = nil }
                        allLevels = section != .topics || category != nil
                        // Only levels with enough words are offered; move to the first one if needed.
                        let offered = WordBank.levels(with: section).filter { progress.isLevelOpen($0) }
                        if !offered.contains(level), let first = offered.first { level = first }
                        index = hourIndex ?? 0
                    }
                    .onChange(of: category) { _, _ in
                        // Keep the topic: move to the nearest level it has words for.
                        let offered = WordBank.levels(with: section, category: category).filter { progress.isLevelOpen($0) }
                        if !allLevels, !offered.contains(level) {
                            if let near = WordBank.nearest(to: level, in: offered) { level = near } else { allLevels = true }
                        }
                        index = hourIndex ?? 0
                    }
                levelPicker
                if let word = deck[safe: index] {
                    HStack {
                        Text(index == hourIndex ? language.t("home.wordOfHour") : language.t("home.card", index + 1, deck.count))
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.muted)
                        Spacer()
                        Button { progress.toggleSaved(word) } label: {
                            Label(progress.isSaved(word) ? language.t("home.saved") : language.t("home.save"),
                                  systemImage: progress.isSaved(word) ? "bookmark.fill" : "bookmark")
                        }
                        .font(.subheadline.weight(.semibold))
                    }
                    WordCardView(word: word)
                        .offset(x: dragX)
                        .gesture(swipe)
                        .task(id: word.id) { await autoPlay(word) }
                    if isLocked(word) {
                        LockedCard(message: language.t("home.locked", word.lvl.rawValue))
                    }
                } else {
                    EmptyLevelNote()
                }
            }
            .padding(20)
        }
        // Back / Say it / Next stay pinned above the tab bar, however long the card is.
        .safeAreaInset(edge: .bottom) {
            if let word = deck[safe: index], !isLocked(word) {
                HStack(spacing: 14) {
                    arrow("chevron.left") { move(-1) }
                    SayItPanel(word: word) { ok in
                        if ok { advance(after: word) }
                    }
                    arrow("chevron.right") { move(1) }
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 6)
                .background(.ultraThinMaterial)
            }
        }
        .sheet(isPresented: $showTrialOffer) { TrialOfferSheet() }
        .onAppear {
            // Offer the trial once, after the learner has learned some words (value first).
            if progress.knownWords.count >= 15, !store.isPremium(progress),
               !UserDefaults.standard.bool(forKey: TrialOfferSheet.shownKey) {
                UserDefaults.standard.set(true, forKey: TrialOfferSheet.shownKey)
                showTrialOffer = true
            }
        }
        .screenBackground()
        .navigationTitle(language.t("tab.home"))
        .navigationBarTitleDisplayMode(.inline)
        .appToolbar(search: true)
        .onAppear(perform: setUp)
        // After a level-up test (or a change in Settings), show the new level.
        .onChange(of: progress.level) { _, newLevel in
            allLevels = false
            let offered = WordBank.levels(with: section, category: category).filter { progress.isLevelOpen($0) }
            level = offered.contains(newLevel) ? newLevel : (WordBank.nearest(to: newLevel, in: offered) ?? newLevel)
            index = hourIndex ?? 0
        }
        .onChange(of: router.focusWordID) { _, _ in focusFromWidget() }
    }

    private var hourIndex: Int? {
        guard let word = WordBank.rotatingWord(at: Date(), levels: levels) else { return nil }
        return deck.firstIndex(of: word)
    }

    private var levelPicker: some View {
        HStack(spacing: 6) {
            Button {
                allLevels = true
                index = hourIndex ?? 0
            } label: {
                Text(language.t("cat.all")).font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, minHeight: 38)
                    .foregroundStyle(allLevels ? Theme.background : Theme.cream)
                    .background(allLevels ? Theme.amber : Theme.surfaceHigh, in: Capsule())
            }
            ForEach(WordBank.levels(with: section, category: category).filter { progress.isLevelOpen($0) }) { item in
                Button {
                    allLevels = false
                    level = item
                    index = hourIndex ?? 0
                } label: {
                    HStack(spacing: 4) {
                        if !FreeTier.allows(item) && !store.isPremium(progress) {
                            Image(systemName: "lock.fill").font(.caption2)
                        }
                        Text(item.rawValue).font(.subheadline.weight(.bold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 38)
                    .foregroundStyle(!allLevels && level == item ? Theme.background : Theme.cream)
                    .background(!allLevels && level == item ? Theme.amber : Theme.surfaceHigh, in: Capsule())
                }
            }
        }
    }

    private func arrow(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.title2.weight(.bold)).foregroundStyle(Theme.amber)
                .frame(width: 44, height: 58)
        }
        .accessibilityLabel(icon == "chevron.left" ? language.t("home.previous") : language.t("home.next"))
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 30)
            .updating($dragX) { value, state, _ in state = value.translation.width / 3 }
            .onEnded { value in
                if value.translation.width < -60 { move(1) } else if value.translation.width > 60 { move(-1) }
            }
    }

    private func move(_ step: Int) {
        guard !deck.isEmpty else { return }
        withAnimation(.easeInOut(duration: 0.2)) { index = (index + step + deck.count) % deck.count }
    }

    /// Reads each new card's word aloud once (Settings → Sounds → "Read words aloud").
    private func autoPlay(_ word: Word) async {
        guard progress.autoPlay else { return }
        try? await Task.sleep(for: .milliseconds(450))
        guard !Task.isCancelled, deck[safe: index]?.id == word.id else { return }
        voice.say(word.w)
    }

    /// After a correct answer, show the next word automatically (unless the user already moved).
    private func advance(after word: Word) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1300))
            guard deck[safe: index]?.id == word.id else { return }
            move(1)
        }
    }

    private func setUp() {
        guard !didSetUp else { return }
        didSetUp = true
        level = progress.level
        index = hourIndex ?? 0
        focusFromWidget()
    }

    private func focusFromWidget() {
        guard let id = router.focusWordID, let word = WordBank.word(id: id) else { return }
        router.focusWordID = nil
        section = word.category.section
        category = nil
        allLevels = false
        level = word.lvl
        // After the section/level change handlers have run, point at the word.
        DispatchQueue.main.async { index = deck.firstIndex(of: word) ?? 0 }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
