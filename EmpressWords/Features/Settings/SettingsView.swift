import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var store: SubscriptionStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var confirmReset = false
    @State private var showPaywall = false
    @State private var showPlacement = false

    var body: some View {
        NavigationStack {
            Form {
                Section(language.t("settings.language")) {
                    Picker(language.t("settings.language"), selection: Binding(
                        get: { language.current },
                        set: { language.select($0); Task { await rescheduleReminders() } })) {
                        ForEach(NativeLanguage.allCases) { Text($0.nativeName).tag($0) }
                    }
                    Picker(language.t("settings.level"), selection: $progress.level) {
                        ForEach(WordLevel.allCases.filter { $0 <= progress.reachedLevel }) { Text($0.rawValue).tag($0) }
                    }
                    Button { showPlacement = true } label: {
                        Label(language.t("settings.retakeTest"), systemImage: "sparkles")
                    }
                    NavigationLink { WidgetsGuideView() } label: {
                        Label(language.t("tab.widgets"), systemImage: "square.grid.2x2.fill")
                    }
                }
                Section(language.t("settings.reminder")) {
                    Toggle(language.t("settings.reminderOn"), isOn: Binding(
                        get: { progress.reminderOn },
                        set: { on in Task { await setReminder(on) } }))
                    if progress.reminderOn {
                        Stepper(language.t("settings.reminderAt", String(format: "%02d:00", progress.reminderHour)),
                                value: Binding(get: { progress.reminderHour },
                                               set: { progress.reminderHour = $0; Task { await rescheduleReminders() } }),
                                in: 6...23)
                    }
                }
                Section(language.t("settings.sounds")) {
                    Toggle(language.t("settings.soundsOn"), isOn: $progress.soundEffects)
                    Toggle(language.t("settings.autoPlay"), isOn: $progress.autoPlay)
                }
                Section(language.t("settings.premium")) {
                    if store.isPremium(progress) {
                        Label(language.t("settings.premiumActive"), systemImage: "crown.fill").foregroundStyle(Theme.amber)
                        Button(language.t("settings.manage")) { openURL(LegalLinks.manageSubscriptions) }
                    } else {
                        Button(language.t("paywall.unlock")) { showPaywall = true }
                    }
                    Button(language.t("paywall.restore")) { Task { await store.restore() } }
                }
                #if DEBUG || TESTER_TOOLS
                Section("Tester") {
                    Toggle("Unlock everything (tester)", isOn: $progress.testerUnlock)
                    Button("Show onboarding again") { progress.hasOnboarded = false; dismiss() }
                }
                #endif
                Section(language.t("settings.about")) {
                    Button(language.t("settings.support")) { openURL(LegalLinks.support) }
                    Button(language.t("paywall.privacy")) { openURL(LegalLinks.privacy) }
                    Button(language.t("paywall.termsLink")) { openURL(LegalLinks.terms) }
                    Button(language.t("settings.reset"), role: .destructive) { confirmReset = true }
                    Text("Empress English · \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")")
                        .font(.footnote).foregroundStyle(Theme.muted)
                    Text("Word levels: CEFR-J Vocabulary Profile 1.5 (Tono Laboratory, Tokyo University of Foreign Studies) and Octanove Vocabulary Profile C1/C2 1.0 (Octanove Labs, CC BY-SA 4.0).")
                        .font(.caption2).foregroundStyle(Theme.muted)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.backgroundGradient.ignoresSafeArea())
            .navigationTitle(language.t("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button(language.t("common.done")) { dismiss() } }
            }
            .confirmationDialog(language.t("settings.resetConfirm"), isPresented: $confirmReset, titleVisibility: .visible) {
                Button(language.t("settings.reset"), role: .destructive) { progress.resetProgress() }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .fullScreenCover(isPresented: $showPlacement) { PlacementRetakeFlow() }
        }
    }

    private func setReminder(_ on: Bool) async {
        if on {
            guard await Reminders.requestPermission() else { progress.reminderOn = false; return }
            progress.reminderOn = true
            await rescheduleReminders()
        } else {
            progress.reminderOn = false
            await Reminders.cancelAll()
        }
    }

    private func rescheduleReminders() async {
        guard progress.reminderOn else { return }
        await Reminders.schedule(hour: progress.reminderHour, levels: progress.level...progress.level,
                                 language: language.current, title: language.t("reminder.title"))
    }
}
