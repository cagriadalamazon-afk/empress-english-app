import StoreKit

/// Premium subscription via StoreKit 2. Product IDs must match App Store Connect.
@MainActor
final class SubscriptionStore: ObservableObject {
    static let yearlyID = "com.cagriadal.empressenglish.premium.yearly"
    static let weeklyID = "com.cagriadal.empressenglish.premium.weekly"
    static let productIDs = [yearlyID, weeklyID]

    @Published private(set) var products: [Product] = []
    @Published private(set) var hasActiveSubscription = false
    @Published private(set) var isBusy = false
    @Published var lastError: String?
    /// True for TestFlight (sandbox) and Xcode builds, never for App Store downloads.
    @Published private(set) var isTestBuild = false

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refreshEntitlements()
            }
        }
    }

    deinit { updatesTask?.cancel() }

    var yearly: Product? { products.first { $0.id == Self.yearlyID } }
    var weekly: Product? { products.first { $0.id == Self.weeklyID } }

    func load() async {
        await detectTestBuild()
        do {
            products = try await Product.products(for: Self.productIDs)
        } catch {
            lastError = error.localizedDescription
        }
        await refreshEntitlements()
    }

    private func detectTestBuild() async {
        #if DEBUG
        isTestBuild = true
        #else
        if let result = try? await AppTransaction.shared {
            let environment: AppStore.Environment
            switch result {
            case .verified(let transaction): environment = transaction.environment
            case .unverified(let transaction, _): environment = transaction.environment
            }
            isTestBuild = environment == .sandbox || environment == .xcode
        }
        #endif
    }

    /// Returns true when the purchase went through.
    @discardableResult
    func purchase(_ product: Product) async -> Bool {
        isBusy = true
        defer { isBusy = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                if case .verified(let transaction) = verification { await transaction.finish() }
                await refreshEntitlements()
                return hasActiveSubscription
            case .userCancelled, .pending:
                return false
            @unknown default:
                return false
            }
        } catch {
            lastError = error.localizedDescription
            return false
        }
    }

    func restore() async {
        isBusy = true
        defer { isBusy = false }
        do { try await AppStore.sync() } catch { lastError = error.localizedDescription }
        await refreshEntitlements()
    }

    func refreshEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               Self.productIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                active = true
            }
        }
        hasActiveSubscription = active
    }

    /// Free-trial length in days for the yearly plan, if the learner can still use it.
    func trialDays() async -> Int? {
        guard let product = yearly, let subscription = product.subscription,
              let offer = subscription.introductoryOffer, offer.paymentMode == .freeTrial,
              await subscription.isEligibleForIntroOffer else { return nil }
        switch offer.period.unit {
        case .day: return offer.period.value
        case .week: return offer.period.value * 7
        case .month: return offer.period.value * 30
        case .year: return offer.period.value * 365
        @unknown default: return nil
        }
    }
}
