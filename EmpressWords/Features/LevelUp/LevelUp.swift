import SwiftUI

/// Progress through the learner's level, with the way to the level-up test.
struct LevelProgressCard: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var router: AppRouter
    @State private var showTest = false

    private var level: WordLevel { progress.level }
    private var total: Int { WordBank.words(levels: level...level).count }
    private var learned: Int { progress.learnedCount(at: level) }
    private var ready: Bool { progress.isReadyForLevelUp(from: level) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(language.t("levelup.progress", progress.levelName))
                    .font(.headline).foregroundStyle(Theme.cream)
                Spacer()
                Text(language.t("levelup.learned", learned, total))
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.amber).monospacedDigit()
            }
            ProgressView(value: Double(learned), total: Double(max(total, 1))).tint(Theme.amber)
            if progress.isBeginner {
                // A0: the Start lessons come first, then A1.
                Button { router.tab = .lessons } label: {
                    Text(language.t("levelup.beginner")).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.amber)
                        .multilineTextAlignment(.leading)
                }
            } else if let next = level.next {
                if ready {
                    Button(language.t("levelup.ready", next.rawValue)) { showTest = true }
                        .buttonStyle(PrimaryButtonStyle())
                } else {
                    Button { showTest = true } label: {
                        Text(language.t("levelup.early", next.rawValue))
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.amber)
                            .multilineTextAlignment(.leading)
                    }
                }
            } else {
                Text(language.t("levelup.top")).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.amber)
            }
        }
        .cardStyle()
        .fullScreenCover(isPresented: $showTest) { LevelUpTestView(level: level) }
    }
}

/// 20 words of one level, answers shown only at the end. 16 right moves the learner up.
struct LevelUpTestView: View {
    static let questionCount = 20
    static let passMark = 16

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore

    let level: WordLevel
    @State private var questions: [QuizQuestion] = []
    @State private var index = 0
    @State private var picked: Int?
    @State private var reviews: [PlacementEngine.Review] = []
    @State private var finished = false

    private var correct: Int { reviews.filter(\.isCorrect).count }
    private var passed: Bool { correct >= Self.passMark }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Theme.backgroundGradient.ignoresSafeArea()
            if finished { result } else { test }
            if !finished {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.headline.weight(.bold)).foregroundStyle(Theme.muted)
                        .frame(width: 40, height: 40).background(Theme.surfaceHigh, in: Circle())
                }
                .padding(.trailing, 20).padding(.top, 8)
                .accessibilityLabel(language.t("common.close"))
            }
        }
        .onAppear {
            if questions.isEmpty {
                questions = QuizQuestion.round(from: WordBank.words(levels: level...level),
                                               count: Self.questionCount, language: language.current)
            }
        }
    }

    private var test: some View {
        VStack(spacing: 16) {
            Text(language.t("levelup.title", level.rawValue, level.next?.rawValue ?? level.rawValue))
                .font(.title2.bold()).foregroundStyle(Theme.amber).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true).padding(.top, 52)
            Text(language.t("levelup.subtitle", questions.count, Self.passMark))
                .font(.subheadline).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            ProgressView(value: Double(index + (picked == nil ? 0 : 1)), total: Double(max(questions.count, 1)))
                .tint(Theme.amber)
            if let question = questions[safe: index] {
                QuestionView(question: question, picked: $picked, revealsAnswer: false).id(question.id)
            }
            Spacer()
            if picked != nil {
                Button(language.t("common.continue")) { next() }.buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(24)
    }

    private func next() {
        guard let picked, let question = questions[safe: index] else { return }
        reviews.append(PlacementEngine.Review(word: question.word,
                                              picked: question.options[safe: picked] ?? "",
                                              answer: question.options[safe: question.correctIndex] ?? ""))
        progress.record(question.word, correct: picked == question.correctIndex)
        self.picked = nil
        if index + 1 < questions.count {
            index += 1
        } else {
            if passed { progress.levelUp(from: level) }
            finished = true
        }
    }

    private var result: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 16) {
                    Text(passed ? "🎉" : "💪").font(.system(size: 64)).padding(.top, 40)
                    Text(passed ? language.t("levelup.pass.title", level.next?.rawValue ?? level.rawValue)
                                : language.t("levelup.fail.title"))
                        .font(.system(size: 30, weight: .bold, design: .serif)).foregroundStyle(Theme.cream)
                        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    Text(passed ? language.t("levelup.pass.body")
                                : language.t("levelup.fail.body", correct, reviews.count, Self.passMark))
                        .font(.headline).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    AnswerReviewList(items: reviews)
                }
                .padding(.horizontal, 24).padding(.bottom, 16)
            }
            Button(language.t("common.done")) { dismiss() }.buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 24).padding(.bottom, 20).padding(.top, 8)
        }
    }
}

/// Each answered word with its meaning; a wrong pick is shown struck through.
struct AnswerReviewList: View {
    @EnvironmentObject private var language: LanguageStore
    let items: [PlacementEngine.Review]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(language.t("onb.result.review")).font(.headline).foregroundStyle(Theme.cream)
            ForEach(items) { item in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: item.isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.title3).foregroundStyle(item.isCorrect ? Theme.good : Theme.bad)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(item.word.w).font(.headline).foregroundStyle(Theme.amber)
                            Text(item.word.lvl.rawValue).font(.caption2.weight(.heavy)).foregroundStyle(Theme.muted)
                        }
                        Text(item.word.meaning(in: language.current))
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.cream)
                        if !item.isCorrect, !item.picked.isEmpty {
                            Text(item.picked).font(.subheadline).strikethrough().foregroundStyle(Theme.bad)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 6)
    }
}
