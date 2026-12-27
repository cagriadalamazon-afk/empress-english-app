import SwiftUI

@main
struct EmpressWordsApp: App {
    @StateObject private var language = LanguageStore()
    @StateObject private var progress = ProgressStore()
    @StateObject private var store = SubscriptionStore()
    @StateObject private var voice = Voice()
    @StateObject private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(language)
                .environmentObject(progress)
                .environmentObject(store)
                .environmentObject(voice)
                .environmentObject(router)
                .preferredColorScheme(.dark)
                .tint(Theme.amber)
                .task { await store.load() }
                .onOpenURL { router.open($0) }
        }
    }
}

/// Tab selection and deep links from the widget (empresswords://word/<id>).
@MainActor
final class AppRouter: ObservableObject {
    enum Tab: Hashable { case home, speak, practice, picture, widgets }
    @Published var tab: Tab = .home
    @Published var focusWordID: String?

    func open(_ url: URL) {
        guard url.scheme == "empresswords" else { return }
        if url.host == "word", let id = url.pathComponents.dropFirst().first {
            focusWordID = id
            tab = .home
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        ZStack {
            Theme.backgroundGradient.ignoresSafeArea()
            if language.language == nil || !progress.hasOnboarded {
                OnboardingFlow()
            } else {
                MainTabView()
            }
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        TabView(selection: $router.tab) {
            NavigationStack { HomeView() }
                .tabItem { Label(language.t("tab.home"), systemImage: "house.fill") }
                .tag(AppRouter.Tab.home)
            NavigationStack { SpeakView() }
                .tabItem { Label(language.t("tab.speak"), systemImage: "mic.fill") }
                .tag(AppRouter.Tab.speak)
            NavigationStack { PracticeMapView() }
                .tabItem { Label(language.t("tab.practice"), systemImage: "book.fill") }
                .tag(AppRouter.Tab.practice)
            NavigationStack { PictureView() }
                .tabItem { Label(language.t("tab.picture"), systemImage: "camera.fill") }
                .tag(AppRouter.Tab.picture)
            NavigationStack { WidgetsGuideView() }
                .tabItem { Label(language.t("tab.widgets"), systemImage: "square.grid.2x2.fill") }
                .tag(AppRouter.Tab.widgets)
        }
        .task {
            progress.markActiveToday()
            // Keep a week of daily-word reminders queued ahead.
            if progress.reminderOn {
                await Reminders.schedule(hour: progress.reminderHour, levels: progress.level...progress.level,
                                         language: language.current, title: language.t("reminder.title"))
            }
        }
    }
}
