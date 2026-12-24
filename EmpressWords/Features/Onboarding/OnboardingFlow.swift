import SwiftUI

/// First run: language, a 5-word placement test, the result, then the trial offer.
struct OnboardingFlow: View {
    enum Step { case language, welcome, test, result, counter, trial, paywall }

    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var store: SubscriptionStore
    @State private var step: Step = .language
    @State private var questions: [QuizQuestion] = []
    @State private var answers: [Bool] = []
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
                WelcomeStep { startTest() }
            case .test:
                PlacementTestView(questions: questions) { results in
                    answers = results
                    progress.level = Self.placement(correct: results.filter { $0 }.count)
                    step = .result
                }
            case .result:
                PlacementResultView(questions: questions, answers: answers) { step = .counter }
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

    private func startTest() {
        questions = QuizQuestion.placementTest(language: language.current)
        step = .test
    }

    private func finish() { progress.hasOnboarded = true }

    /// 0–1 right → A1, 2 → A2, 3 → B1, 4 → B2, 5 → C1.
    static func placement(correct: Int) -> WordLevel {
        switch correct {
        case ...1: return .a1
        case 2: return .a2
        case 3: return .b1
        case 4: return .b2
        default: return .c1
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

struct WelcomeStep: View {
    @EnvironmentObject private var language: LanguageStore
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            CrownMark(size: 64)
            Text(language.t("onb.welcome.title"))
                .font(.system(size: 34, weight: .bold, design: .serif))
                .foregroundStyle(Theme.cream).multilineTextAlignment(.center)
            Text(language.t("onb.welcome.body")).font(.title3).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            Spacer()
            Button(language.t("onb.welcome.start"), action: onNext).buttonStyle(PrimaryButtonStyle())
        }
        .padding(28)
    }
}

/// Five questions from A2 to C1, one at a time, with instant feedback.
struct PlacementTestView: View {
    @EnvironmentObject private var language: LanguageStore
    let questions: [QuizQuestion]
    let onDone: ([Bool]) -> Void

    @State private var index = 0
    @State private var picked: Int?
    @State private var results: [Bool] = []

    var body: some View {
        VStack(spacing: 20) {
            Text(language.t("onb.test.title")).font(.title.bold()).foregroundStyle(Theme.amber).padding(.top, 24)
            Text(language.t("onb.test.progress", index + 1, questions.count)).foregroundStyle(Theme.muted)
            ProgressView(value: Double(index + (picked == nil ? 0 : 1)), total: Double(max(1, questions.count)))
                .tint(Theme.amber)
            if questions.indices.contains(index) {
                QuestionView(question: questions[index], picked: $picked)
            }
            Spacer()
            if picked != nil {
                Button(language.t("common.continue")) { next() }.buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(24)
    }

    private func next() {
        guard let picked else { return }
        results.append(picked == questions[index].correctIndex)
        if index + 1 < questions.count {
            index += 1
            self.picked = nil
        } else {
            onDone(results)
        }
    }
}

struct PlacementResultView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    let questions: [QuizQuestion]
    let answers: [Bool]
    let onNext: () -> Void

    private var missed: [Word] {
        zip(questions, answers).filter { !$0.1 }.map(\.0.word)
    }

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Text(language.t("onb.result.score", answers.filter { $0 }.count, answers.count))
                .font(.system(size: 34, weight: .bold, design: .serif)).foregroundStyle(Theme.cream)
                .multilineTextAlignment(.center)
            Text(language.t("onb.result.level", progress.level.rawValue))
                .font(.title3.weight(.semibold)).foregroundStyle(Theme.amber)
            if missed.isEmpty {
                Text(language.t("onb.result.perfect")).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            } else {
                Text(language.t("onb.result.missed")).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                HStack {
                    ForEach(missed.prefix(3)) { word in
                        Text(word.w).font(.headline).foregroundStyle(Theme.amber)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(Theme.surfaceHigh, in: Capsule())
                    }
                }
            }
            Spacer()
            Button(language.t("common.continue"), action: onNext).buttonStyle(PrimaryButtonStyle())
        }
        .padding(28)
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
