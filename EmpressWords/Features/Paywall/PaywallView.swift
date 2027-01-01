import StoreKit
import SwiftUI

enum LegalLinks {
    static let privacy = URL(string: "https://empressenglish.com/app-privacy")!
    static let support = URL(string: "https://empressenglish.com/app-support")!
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let manageSubscriptions = URL(string: "https://apps.apple.com/account/subscriptions")!
}

/// Paywall with a trial timeline (today free → reminder → first payment) and two plans.
struct PaywallView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var store: SubscriptionStore
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    /// Set during onboarding; otherwise the sheet is dismissed.
    var onClose: (() -> Void)?

    @State private var selected = SubscriptionStore.yearlyID
    @State private var trialDays: Int?

    private var product: Product? { store.products.first { $0.id == selected } }
    private var trialApplies: Bool { selected == SubscriptionStore.yearlyID && trialDays != nil }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Theme.backgroundGradient.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 22) {
                    VStack(spacing: 6) {
                        CrownMark(size: 40)
                        Text(language.t("paywall.title"))
                            .font(.system(size: 32, weight: .heavy)).foregroundStyle(Theme.cream)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 36)
                    features
                    if trialApplies, let days = trialDays { timeline(days: days) }
                    plans
                    purchaseButton
                    footer
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 30)
            }
            Button { close() } label: {
                Image(systemName: "xmark").font(.title3.weight(.semibold)).foregroundStyle(Theme.muted)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel(language.t("common.close"))
            .padding(.leading, 8)
        }
        .task {
            if store.products.isEmpty { await store.load() }
            trialDays = await store.trialDays()
        }
        .onChange(of: store.isPremium(progress)) { _, premium in if premium { close() } }
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: 14) {
            feature("square.stack.3d.up.fill", language.t("paywall.f1", WordBank.all.count))
            feature("mic.fill", language.t("paywall.f2"))
            feature("map.fill", language.t("paywall.f3"))
            feature("bookmark.fill", language.t("paywall.f4"))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func feature(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).foregroundStyle(Theme.background).frame(width: 40, height: 40)
                .background(Theme.buttonGradient, in: RoundedRectangle(cornerRadius: 12))
            Text(text).font(.headline).foregroundStyle(Theme.cream)
        }
    }

    private func timeline(days: Int) -> some View {
        let billing = Calendar.current.date(byAdding: .day, value: days, to: Date()) ?? Date()
        let date = billing.formatted(.dateTime.day().month(.abbreviated).year().locale(language.current.locale))
        return VStack(alignment: .leading, spacing: 0) {
            timelineRow(icon: "lock.open.fill", title: language.t("paywall.today"),
                        sub: language.t("paywall.todaySub", days), last: false)
            timelineRow(icon: "bell.fill", title: language.t("paywall.reminder"),
                        sub: language.t("paywall.reminderSub"), last: false)
            timelineRow(icon: "star.fill", title: language.t("paywall.billing"), sub: date, last: true)
        }
        .cardStyle()
    }

    private func timelineRow(icon: String, title: String, sub: String, last: Bool) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                Image(systemName: icon).font(.subheadline).foregroundStyle(Theme.amber)
                    .frame(width: 36, height: 36).background(Theme.surfaceHigh, in: Circle())
                if !last { Rectangle().fill(Theme.amber.opacity(0.4)).frame(width: 2, height: 26) }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).foregroundStyle(Theme.cream)
                Text(sub).font(.subheadline).foregroundStyle(Theme.muted)
            }
            Spacer()
        }
    }

    @ViewBuilder private var plans: some View {
        if store.products.isEmpty {
            VStack(spacing: 10) {
                ProgressView()
                Text(language.t("paywall.loading")).font(.footnote).foregroundStyle(Theme.muted)
                Button(language.t("paywall.retry")) { Task { await store.load() } }
            }
        } else {
            VStack(spacing: 12) {
                if let yearly = store.yearly {
                    planCard(yearly, title: language.t("paywall.yearly"),
                             detail: language.t("paywall.perWeek", (yearly.price / 52).formatted(yearly.priceFormatStyle)),
                             badge: language.t("paywall.best"), extra: weeksFree(yearly))
                }
                if let weekly = store.weekly {
                    planCard(weekly, title: language.t("paywall.weekly"), detail: language.t("paywall.weeklySub"), badge: nil, extra: nil)
                }
            }
        }
    }

    /// Real saving of the yearly plan against 52 weekly payments, said as free weeks ("= 30 weeks free").
    private func weeksFree(_ yearly: Product) -> String? {
        guard let weekly = store.weekly, weekly.price > 0 else { return nil }
        let free = NSDecimalNumber(decimal: (weekly.price * 52 - yearly.price) / weekly.price).intValue
        return free >= 2 ? language.t("paywall.weeksFree", free) : nil
    }

    private func planCard(_ product: Product, title: String, detail: String, badge: String?, extra: String?) -> some View {
        let isSelected = selected == product.id
        return Button { selected = product.id } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    if let badge {
                        Text(badge).font(.caption.weight(.heavy)).foregroundStyle(Theme.background)
                            .padding(.horizontal, 10).padding(.vertical, 4).background(Theme.amber, in: Capsule())
                    }
                    Text(title).font(.title3.weight(.bold)).foregroundStyle(Theme.cream)
                    if let extra {
                        Text(extra).font(.subheadline.weight(.heavy)).foregroundStyle(Theme.good)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text(product.displayPrice).font(.title2.weight(.heavy)).foregroundStyle(Theme.cream)
                    Text(detail).font(.caption.weight(.semibold)).foregroundStyle(Theme.amber)
                }
            }
            .padding(18)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(isSelected ? Theme.amber : Theme.amber.opacity(0.2),
                                                               lineWidth: isSelected ? 2.5 : 1))
        }
    }

    private var purchaseButton: some View {
        VStack(spacing: 10) {
            Button {
                guard let product else { return }
                Task { await buy(product) }
            } label: {
                if store.isBusy { ProgressView() } else {
                    Text(trialApplies ? language.t("paywall.startTrial") : language.t("paywall.continue"))
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(product == nil || store.isBusy)

            if let product {
                Text(priceTerms(product)).font(.footnote).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            }
            if let error = store.lastError {
                Text(error).font(.footnote).foregroundStyle(Theme.bad).multilineTextAlignment(.center)
            }
        }
    }

    private func priceTerms(_ product: Product) -> String {
        let period = product.id == SubscriptionStore.yearlyID ? language.t("paywall.perYearShort") : language.t("paywall.perWeekShort")
        if trialApplies, let days = trialDays {
            return language.t("paywall.termsTrial", days, product.displayPrice, period)
        }
        return language.t("paywall.terms", product.displayPrice, period)
    }

    private var footer: some View {
        HStack(spacing: 18) {
            Button(language.t("paywall.privacy")) { openURL(LegalLinks.privacy) }
            Button(language.t("paywall.termsLink")) { openURL(LegalLinks.terms) }
            Button(language.t("paywall.restore")) { Task { await store.restore() } }
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(Theme.muted)
    }

    private func buy(_ product: Product) async {
        let usedTrial = trialApplies
        let days = trialDays
        if await store.purchase(product), usedTrial, let days {
            if await Reminders.requestPermission() {
                await Reminders.scheduleTrialReminder(trialDays: days, title: "Empress Words",
                                                      body: language.t("paywall.trialEnding"))
            }
        }
    }

    private func close() {
        if let onClose { onClose() } else { dismiss() }
    }
}
