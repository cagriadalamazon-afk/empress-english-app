import SwiftUI

/// How many words can you say right in a row? Say → listen → check.
struct SpeakView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var store: SubscriptionStore
    @EnvironmentObject private var voice: Voice

    @State private var playing = false
    @State private var word: Word?
    @State private var streak = 0
    @State private var lastResult: Bool?
    /// Level being practised; starts at the learner's level from Settings / the placement test.
    @State private var level: WordLevel?

    private func allowed(_ item: WordLevel) -> Bool { FreeTier.allows(item) || store.isPremium(progress) }

    /// The chosen level, or the nearest allowed one.
    private var currentLevel: WordLevel {
        let wanted = min(level ?? progress.level, progress.level)
        if allowed(wanted) { return wanted }
        return min(max(wanted, FreeTier.levels.lowerBound), FreeTier.levels.upperBound)
    }

    /// Only words of the current level, so practice matches the learner's level.
    private var pool: [Word] { WordBank.words(levels: currentLevel...currentLevel) }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack(spacing: 12) {
                    scoreTile(icon: "flame.fill", title: language.t("speak.current"), value: streak)
                    scoreTile(icon: "trophy.fill", title: language.t("speak.best"), value: progress.bestSpeakStreak)
                }
                levelPicker
                if playing, let word {
                    challenge(word)
                } else {
                    intro
                }
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(language.t("tab.speak"))
        .navigationBarTitleDisplayMode(.inline)
        .appToolbar()
        .onChange(of: progress.level) { _, newLevel in level = newLevel; nextWordIfPlaying() }
    }

    private var levelPicker: some View {
        HStack(spacing: 6) {
            ForEach(progress.openLevels) { item in
                Button {
                    level = item
                    nextWordIfPlaying()
                } label: {
                    HStack(spacing: 4) {
                        if !allowed(item) { Image(systemName: "lock.fill").font(.caption2) }
                        Text(item.rawValue).font(.subheadline.weight(.bold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 38)
                    .foregroundStyle(currentLevel == item ? Theme.background : Theme.cream)
                    .background(currentLevel == item ? Theme.amber : Theme.surfaceHigh, in: Capsule())
                }
                .disabled(!allowed(item))
            }
        }
    }

    private func nextWordIfPlaying() {
        guard playing else { return }
        word = pool.randomElement()
        lastResult = nil
    }

    private func scoreTile(icon: String, title: String, value: Int) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.title2).foregroundStyle(Theme.amber)
            VStack(alignment: .leading) {
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(Theme.muted)
                Text("\(value)").font(.system(size: 30, weight: .heavy, design: .rounded)).foregroundStyle(Theme.cream)
                    .contentTransition(.numericText())
            }
            Spacer()
        }
        .cardStyle()
    }

    private var intro: some View {
        VStack(spacing: 24) {
            Text(language.t("speak.title"))
                .font(.system(size: 32, weight: .bold, design: .serif)).foregroundStyle(Theme.cream)
                .multilineTextAlignment(.center)
            HStack(alignment: .top, spacing: 10) {
                step("mic.fill", language.t("speak.step1"), language.t("speak.step1.sub"))
                Image(systemName: "arrow.right").foregroundStyle(Theme.amber).padding(.top, 18)
                step("speaker.wave.2.fill", language.t("speak.step2"), language.t("speak.step2.sub"))
                Image(systemName: "arrow.right").foregroundStyle(Theme.amber).padding(.top, 18)
                step("checkmark.seal.fill", language.t("speak.step3"), language.t("speak.step3.sub"))
            }
            Button(language.t("speak.start")) { startRound() }.buttonStyle(PrimaryButtonStyle())
            if !store.isPremium(progress) {
                Text(language.t("speak.freeNote")).font(.footnote).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            }
        }
        .padding(.top, 20)
    }

    private func step(_ icon: String, _ title: String, _ sub: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 34)).foregroundStyle(Theme.magenta)
            Text(title).font(.headline).foregroundStyle(Theme.amber)
            Text(sub).font(.caption).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func challenge(_ word: Word) -> some View {
        VStack(spacing: 18) {
            VStack(spacing: 8) {
                Text(word.w).font(.system(size: 48, weight: .bold, design: .serif)).foregroundStyle(Theme.cream)
                    .minimumScaleFactor(0.5).lineLimit(1)
                Text("/\(word.ipa)/").font(.title3.monospaced()).foregroundStyle(Theme.muted)
                if language.current.hasMeanings {
                    Text(language.meaning(of: word)).font(.title3.weight(.semibold)).foregroundStyle(Theme.amber)
                }
                ListenButtons(text: word.w)
            }
            .frame(maxWidth: .infinity)
            .cardStyle()

            SayItPanel(word: word) { ok in handle(ok) }

            if lastResult == false {
                Button(language.t("speak.newRound")) { startRound() }.buttonStyle(SecondaryButtonStyle())
            }
        }
    }

    private func startRound() {
        streak = 0
        lastResult = nil
        word = pool.randomElement()
        playing = true
    }

    private func handle(_ ok: Bool) {
        lastResult = ok
        if let word { progress.record(word, correct: ok) }
        if ok {
            withAnimation { streak += 1 }
            progress.updateBestSpeak(streak)
            Task {
                try? await Task.sleep(for: .milliseconds(900))
                let current = word
                word = pool.filter { $0 != current }.randomElement()
                lastResult = nil
            }
        }
    }
}
