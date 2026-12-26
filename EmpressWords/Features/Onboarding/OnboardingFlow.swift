import SwiftUI

/// First run: language, welcome, an adaptive placement test (or picking a level), the result, then the trial offer.
struct OnboardingFlow: View {
    enum Step { case language, welcome, test, choose, result, counter, trial, paywall }

    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var store: SubscriptionStore
    @State private var step: Step = .language
    @State private var finished: PlacementEngine?
    @State private var trialDays: Int?

    var body: some View {
        Group {
            switch step {
            case .language:
                LanguagePickView { chosen in
                    language.select(chosen)
                    // A returning learner who only changed language skips the rest.
                    step = progress.hasOnboarded ? .language : .welcome
                }
            case .welcome:
                WelcomeStep(onTest: { step = .test }, onChoose: { step = .choose })
            case .test:
                PlacementTestView(language: language.current) { engine in
                    finished = engine
                    progress.level = engine.result
                    step = .result
                }
            case .choose:
                ChooseLevelView { level in
                    progress.level = level
                    step = .counter
                }
            case .result:
                if let finished {
                    PlacementResultView(engine: finished) { step = .counter }
                }
            case .counter:
                WordCounterView {
                    Task {
                        trialDays = await store.trialDays()
                        step = trialDays == nil ? .paywall : .trial
                    }
                }
            case .trial:
                TrialIntroView(days: trialDays ?? 7) { step = .paywall }
            case .paywall:
                PaywallView(onClose: finish)
            }
        }
        .animation(.easeInOut, value: step)
    }

    private func finish() { progress.hasOnboarded = true }
}

/// The welcome page and placement test again, from Settings. Sets the level and closes.
struct PlacementRetakeFlow: View {
    enum Step { case welcome, test, choose, result }
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @State private var step: Step = .welcome
    @State private var finished: PlacementEngine?

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Theme.backgroundGradient.ignoresSafeArea()
            Group {
                switch step {
                case .welcome:
                    WelcomeStep(onTest: { step = .test }, onChoose: { step = .choose })
                case .test:
                    PlacementTestView(language: language.current) { engine in
                        finished = engine
                        progress.level = engine.result
                        step = .result
                    }
                case .choose:
                    ChooseLevelView { level in
                        progress.level = level
                        dismiss()
                    }
                case .result:
                    if let finished {
                        PlacementResultView(engine: finished) { dismiss() }
                    }
                }
            }
            .animation(.easeInOut, value: step)
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.headline.weight(.bold)).foregroundStyle(Theme.muted)
                    .frame(width: 40, height: 40).background(Theme.surfaceHigh, in: Circle())
            }
            .padding(.trailing, 20).padding(.top, 8)
            .accessibilityLabel(language.t("common.close"))
        }
    }
}

struct LanguagePickView: View {
    @EnvironmentObject private var language: LanguageStore
    let onPick: (NativeLanguage) -> Void

    private var ordered: [NativeLanguage] {
        let suggested = LanguageStore.suggested
        return [suggested] + NativeLanguage.allCases.filter { $0 != suggested }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                CrownMark(size: 44).padding(.top, 40)
                Text("Choose your language").font(.title2.bold()).foregroundStyle(Theme.cream)
                Text("Meanings and menus will be in this language.").font(.subheadline).foregroundStyle(Theme.muted)
                    .padding(.bottom, 8)
                ForEach(ordered) { item in
                    Button { onPick(item) } label: {
                        HStack {
                            Text(item.nativeName).font(.title3.weight(.semibold))
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .foregroundStyle(Theme.cream)
                        .padding(.horizontal, 20).frame(minHeight: 58)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.amber.opacity(0.25)))
                    }
                }
            }
            .padding(24)
        }
    }
}

/// Welcome to Empress English, with a friendly encouragement banner.
struct WelcomeStep: View {
    @EnvironmentObject private var language: LanguageStore
    let onTest: () -> Void
    let onChoose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Scrolls on small screens so no text is ever cut short.
            ScrollView {
                VStack(spacing: 18) {
                    CrownMark(size: 56).padding(.top, 36)
                    Text("EMPRESS ENGLISH")
                        .font(.system(size: 15, weight: .heavy)).tracking(4).foregroundStyle(Theme.amber)
                    Text(language.t("onb.welcome.title"))
                        .font(.system(size: 30, weight: .bold, design: .serif))
                        .foregroundStyle(Theme.cream).multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(language.t("onb.welcome.body")).font(.body).foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(alignment: .top, spacing: 12) {
                        Text("💛").font(.title2)
                        Text(language.t("onb.welcome.banner"))
                            .font(.headline).foregroundStyle(Theme.cream).multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(18)
                    .background(LinearGradient(colors: [Theme.magenta.opacity(0.45), Theme.surfaceHigh],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.amber.opacity(0.35)))
                }
                .padding(.horizontal, 28).padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: 10) {
                Button(language.t("onb.welcome.start"), action: onTest).buttonStyle(PrimaryButtonStyle())
                Button(language.t("onb.welcome.choose"), action: onChoose)
                    .font(.headline).foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 28).padding(.bottom, 20).padding(.top, 8)
        }
    }
}

/// Lets a learner skip the test and pick a starting level.
struct ChooseLevelView: View {
    @EnvironmentObject private var language: LanguageStore
    let onPick: (WordLevel) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Text(language.t("onb.choose.title")).font(.title2.bold()).foregroundStyle(Theme.cream)
                    .multilineTextAlignment(.center).padding(.top, 36).padding(.bottom, 8)
                ForEach(WordLevel.allCases) { level in
                    Button { onPick(level) } label: {
                        HStack(spacing: 14) {
                            Text(level.rawValue).font(.title3.weight(.heavy)).foregroundStyle(Theme.amber).frame(width: 44)
                            Text(language.t("level.\(level.rawValue.lowercased())")).font(.title3.weight(.semibold))
                                .foregroundStyle(Theme.cream)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
                        }
                        .padding(.horizontal, 20).frame(minHeight: 60)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.amber.opacity(0.25)))
                    }
                }
            }
            .padding(24)
        }
    }
}

/// Adaptive placement test: one word at a time, harder after a right answer, easier after a wrong one.
struct PlacementTestView: View {
    @EnvironmentObject private var language: LanguageStore
    let onDone: (PlacementEngine) -> Void

    @State private var engine: PlacementEngine
    @State private var question: QuizQuestion?
    @State private var picked: Int?

    init(language: NativeLanguage, onDone: @escaping (PlacementEngine) -> Void) {
        self.onDone = onDone
        _engine = State(initialValue: PlacementEngine(language: language))
    }

    var body: some View {
        VStack(spacing: 18) {
            Text(language.t("onb.test.title")).font(.title.bold()).foregroundStyle(Theme.amber).padding(.top, 24)
                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
                .fixedSize(horizontal: false, vertical: true)
            Text(language.t("onb.test.subtitle")).font(.subheadline).foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            ProgressView(value: Double(engine.answers.count + (picked == nil ? 0 : 1)),
                         total: Double(PlacementEngine.maxQuestions))
                .tint(Theme.amber)
            if let question {
                QuestionView(question: question, picked: $picked, revealsAnswer: false).id(question.id)
            }
            Spacer()
            if picked != nil {
                Button(language.t("common.continue")) { next() }.buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(24)
        .onAppear { if question == nil { question = engine.nextQuestion() } }
    }

    private func next() {
        guard let picked, let question else { return }
        engine.record(question, picked: picked)
        self.picked = nil
        if engine.isFinished {
            onDone(engine)
        } else if let next = engine.nextQuestion() {
            self.question = next
        } else {
            onDone(engine)
        }
    }
}

struct PlacementResultView: View {
    @EnvironmentObject private var language: LanguageStore
    let engine: PlacementEngine
    let onNext: () -> Void

    private var level: WordLevel { engine.result }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 18) {
                    CrownMark(size: 48).padding(.top, 36)
                    Text(language.t("onb.result.level", level.rawValue))
                        .font(.system(size: 34, weight: .bold, design: .serif)).foregroundStyle(Theme.cream)
                        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    Text(language.t("level.\(level.rawValue.lowercased())"))
                        .font(.title3.weight(.semibold)).foregroundStyle(Theme.amber)
                    VStack(spacing: 6) {
                        Text("~\(engine.estimatedWords(counts: PlacementEngine.levelCounts))")
                            .font(.system(size: 56, weight: .heavy, design: .rounded)).foregroundStyle(Theme.amber)
                            .monospacedDigit()
                        Text(language.t("onb.result.vocab")).font(.headline).foregroundStyle(Theme.muted)
                            .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity)
                    .cardStyle()
                    Text(language.t("onb.result.score", engine.correctCount, engine.answers.count))
                        .font(.subheadline).foregroundStyle(Theme.muted)
                    if !engine.reviews.isEmpty { review }
                }
                .padding(.horizontal, 24).padding(.bottom, 16)
            }
            Button(language.t("onb.result.journey", level.rawValue), action: onNext).buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 24).padding(.bottom, 20).padding(.top, 8)
        }
    }

    /// Every word of the test with the learner's answer and the right one.
    private var review: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(language.t("onb.result.review")).font(.headline).foregroundStyle(Theme.cream)
            ForEach(engine.reviews) { item in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: item.isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.title3).foregroundStyle(item.isCorrect ? Theme.good : Theme.bad)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(item.word.w).font(.headline).foregroundStyle(Theme.amber)
                            Text(item.word.lvl.rawValue).font(.caption2.weight(.heavy)).foregroundStyle(Theme.muted)
                        }
                        Text(item.answer).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.cream)
                        if !item.isCorrect {
                            Text(item.picked).font(.subheadline).strikethrough().foregroundStyle(Theme.bad)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
            }
        }
        .padding(.top, 6)
    }
}

/// Counts up to the number of words in the app.
struct WordCounterView: View {
    @EnvironmentObject private var language: LanguageStore
    let onNext: () -> Void
    @State private var shown = 0

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Text(language.t("onb.counter.title")).font(.system(size: 30, weight: .bold, design: .serif))
                .foregroundStyle(Theme.cream).multilineTextAlignment(.center)
            Text("\(shown)+").font(.system(size: 76, weight: .heavy, design: .rounded)).foregroundStyle(Theme.amber)
                .contentTransition(.numericText()).monospacedDigit()
            Text(language.t("onb.counter.words")).font(.title2.weight(.semibold)).foregroundStyle(Theme.amber)
            Text(language.t("onb.counter.body")).font(.title3).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            Spacer()
            Button(language.t("onb.counter.start"), action: onNext).buttonStyle(PrimaryButtonStyle())
        }
        .padding(28)
        .task {
            let target = WordBank.all.count / 50 * 50
            for value in stride(from: 0, through: target, by: max(1, target / 30)) {
                withAnimation(.easeOut(duration: 0.05)) { shown = value }
                try? await Task.sleep(for: .milliseconds(35))
            }
            withAnimation { shown = target }
        }
    }
}

struct TrialIntroView: View {
    @EnvironmentObject private var language: LanguageStore
    let days: Int
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Text(language.t("onb.trial.days", days)).font(.system(size: 52, weight: .heavy, design: .serif))
                .foregroundStyle(Theme.amber)
            Text(language.t("onb.trial.free")).font(.system(size: 60, weight: .heavy)).foregroundStyle(Theme.cream)
            Text(language.t("onb.trial.body")).font(.title3).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            Spacer()
            Button(language.t("common.continue"), action: onNext).buttonStyle(PrimaryButtonStyle())
        }
        .padding(28)
    }
}
