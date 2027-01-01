import SwiftUI
import WidgetKit

/// One big "continue" button on Home: the next lesson to do (one clear next step).
struct ContinueLessonButton: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var lessons: LessonStore
    @EnvironmentObject private var router: AppRouter

    private var next: Lesson? {
        Lesson.all.first { progress.isLevelOpen($0.level) && lessons.isOpen($0) && lessons.stars[$0.id] == nil }
    }

    var body: some View {
        if let next {
            Button { router.tab = .lessons } label: {
                HStack(spacing: 12) {
                    Text(next.emoji).font(.title)
                    Text(next.isReview ? next.title.text(in: language.current)
                         : language.t("home.continueLesson", next.number, next.title.text(in: language.current)))
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: "play.fill")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }
}

/// "Start: 2/5 ✓" checklist on Home. The first steps are already done, so finishing it feels close.
struct StarterChecklistCard: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var lessons: LessonStore
    @EnvironmentObject private var router: AppRouter
    @AppStorage("ee.starterHidden") private var hidden = false
    @AppStorage("ee.profileName") private var name = ""
    @AppStorage("ee.profileCharacter") private var characterID = ""
    @AppStorage("ee.widgetAdded") private var widgetAdded = false
    @State private var showProfile = false
    @State private var showGuide = false

    private struct Item: Identifiable {
        let id: String
        let done: Bool
        let title: String
    }

    private var items: [Item] {
        [
            Item(id: "language", done: true, title: language.t("starter.language")),
            Item(id: "level", done: true, title: language.t("starter.level", progress.levelName)),
            Item(id: "lesson", done: !lessons.stars.isEmpty, title: language.t("starter.lesson")),
            Item(id: "profile", done: !name.isEmpty && !characterID.isEmpty, title: language.t("starter.profile")),
            Item(id: "widget", done: widgetAdded, title: language.t("starter.widget")),
        ]
    }

    var body: some View {
        let list = items
        let doneCount = list.filter(\.done).count
        if !hidden && doneCount < list.count {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(language.t("starter.title", doneCount, list.count)).font(.headline).foregroundStyle(Theme.cream)
                    Spacer()
                    Button { withAnimation { hidden = true } } label: {
                        Image(systemName: "xmark").font(.subheadline.weight(.bold)).foregroundStyle(Theme.muted)
                            .frame(width: 30, height: 30)
                    }
                    .accessibilityLabel(language.t("common.close"))
                }
                ProgressView(value: Double(doneCount), total: Double(list.count)).tint(Theme.amber)
                ForEach(list) { item in
                    Button { open(item.id) } label: {
                        HStack(spacing: 10) {
                            Image(systemName: item.done ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(item.done ? Theme.good : Theme.amber)
                            Text(item.title).font(.subheadline.weight(.semibold))
                                .foregroundStyle(item.done ? Theme.muted : Theme.cream)
                                .strikethrough(item.done)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            if !item.done { Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted) }
                        }
                    }
                    .disabled(item.done)
                }
            }
            .cardStyle()
            .sheet(isPresented: $showProfile) { ProfileView() }
            .sheet(isPresented: $showGuide, onDismiss: checkWidget) { NavigationStack { WidgetsGuideView() } }
            .onAppear(perform: checkWidget)
        }
    }

    private func open(_ id: String) {
        switch id {
        case "lesson": router.tab = .lessons
        case "profile": showProfile = true
        case "widget": showGuide = true
        default: break
        }
    }

    /// Asks iOS whether one of our widgets is on the Home or Lock Screen.
    private func checkWidget() {
        WidgetCenter.shared.getCurrentConfigurations { result in
            if case .success(let widgets) = result, !widgets.isEmpty {
                DispatchQueue.main.async { widgetAdded = true }
            }
        }
    }
}

/// Falling confetti for the end of a lesson.
struct ConfettiView: View {
    private struct Piece {
        let x: CGFloat
        let delay: Double
        let color: Color
        let size: CGFloat
        let spin: Double
    }

    @State private var fall = false
    @State private var pieces: [Piece] = (0..<40).map { _ in
        Piece(x: .random(in: 0...1), delay: .random(in: 0...0.7),
              color: [Theme.amber, Theme.magenta, Theme.good, Theme.cream].randomElement() ?? Theme.amber,
              size: .random(in: 6...11), spin: .random(in: 180...900))
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(pieces.indices, id: \.self) { i in
                    let piece = pieces[i]
                    RoundedRectangle(cornerRadius: 2)
                        .fill(piece.color)
                        .frame(width: piece.size, height: piece.size * 1.6)
                        .rotationEffect(.degrees(fall ? piece.spin : 0))
                        .position(x: piece.x * geo.size.width, y: fall ? geo.size.height + 30 : -30)
                        .animation(.easeIn(duration: 2.4).delay(piece.delay), value: fall)
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear { fall = true }
    }
}

/// The free-trial offer, shown once after the learner has felt the value (first lesson or first words).
struct TrialOfferSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: SubscriptionStore
    @State private var days: Int?
    @State private var showPlans = false
    @State private var loaded = false

    static let shownKey = "ee.trialOffered"

    var body: some View {
        ZStack {
            Theme.backgroundGradient.ignoresSafeArea()
            if !loaded {
                ProgressView().tint(Theme.amber)
            } else if let days, !showPlans {
                TrialIntroView(days: days) { showPlans = true }
            } else {
                PaywallView(onClose: { dismiss() })
            }
        }
        .task {
            days = await store.trialDays()
            loaded = true
        }
    }
}
