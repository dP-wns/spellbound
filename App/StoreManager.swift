import StoreKit
import SwiftUI
import UserNotifications

/// Subscriptions with StoreKit 2. Products must exist in App Store Connect (same IDs) to load.
@MainActor
final class StoreManager: ObservableObject {
    static let yearly = "com.example.spellbound.pro.yearly"         // $39.99/yr, 3-day free trial
    static let monthly = "com.example.spellbound.pro.monthly"       // $7.99 / ₩12,000 per month, no trial
    static let weekly = "com.example.spellbound.pro.weekly"         // $6.99/week (kept for price tests, not shown)
    static let yearlyOffer = "com.example.spellbound.pro.yearly.offer" // $23.99/yr, exit offer (40% off)
    static let all = [yearly, monthly, weekly, yearlyOffer]

    @Published private(set) var products: [String: Product] = [:]
    @Published var message: String?
    @Published var busy = false
    var onChange: (() -> Void)?

    private var updates: Task<Void, Never>?

    init() {
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
                await self?.refresh()
            }
        }
        Task { await load(); await refresh() }
    }

    func load() async {
        do {
            let list = try await Product.products(for: Self.all)
            products = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
        } catch {
            message = "Couldn't reach the App Store."
        }
    }

    /// Checks active subscriptions and saves Pro status for the whole app (and extensions).
    func refresh() async {
        var pro = false
        #if DEBUG
        pro = UserDefaults.standard.bool(forKey: "testPro")
        #endif
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, Self.all.contains(t.productID), t.revocationDate == nil { pro = true }
        }
        Store.update { $0.isPro = pro }
        onChange?()
        await refreshTrialReminder()
    }

    /// Sets the day 2 reminder while a free trial is running, and removes it when the user already cancelled.
    func refreshTrialReminder() async {
        for await result in Transaction.currentEntitlements {
            guard case .verified(let t) = result, Self.all.contains(t.productID), t.revocationDate == nil,
                  Self.isTrial(t), let ends = t.expirationDate, ends > .now else { continue }
            if await willRenew(t) { TrialReminder.schedule(began: t.purchaseDate, ends: ends) } else { TrialReminder.cancel() }
            return
        }
        TrialReminder.cancel()
    }
    private static func isTrial(_ t: StoreKit.Transaction) -> Bool {
        if #available(iOS 17.2, *) { return t.offer?.type == .introductory }
        return t.offerType == .introductory
    }
    /// When Apple can't tell, remind: one reminder too many is better than a surprise bill.
    private func willRenew(_ t: StoreKit.Transaction) async -> Bool {
        guard let group = t.subscriptionGroupID, let all = try? await Product.SubscriptionInfo.status(for: group) else { return true }
        for s in all {
            if case .verified(let r) = s.renewalInfo, r.originalTransactionID == t.originalID { return r.willAutoRenew }
        }
        return true
    }

    func price(_ id: String, _ fallback: String) -> String { products[id]?.displayPrice ?? fallback }

    @discardableResult
    func buy(_ id: String) async -> Bool {
        busy = true; defer { busy = false }
        message = nil
        if products[id] == nil { await load() }   // the app may have started offline
        guard let product = products[id] else {
            #if DEBUG
            message = message ?? "The App Store products aren't set up yet for this test build."
            #else
            message = message ?? "Couldn't reach the App Store. Try again in a moment."
            #endif
            return false
        }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                if case .verified(let t) = verification {
                    await t.finish()
                    if Self.isTrial(t) {   // the promised reminder needs permission; iOS asks only if it never did
                        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
                    }
                    await refresh()
                    return true
                }
            case .pending: message = "Purchase is pending approval."
            default: break
            }
        } catch {
            message = error.localizedDescription
        }
        return false
    }

    func restore() async {
        busy = true; defer { busy = false }
        try? await AppStore.sync()
        await refresh()
    }

    #if DEBUG
    func setTestPro(_ on: Bool) { UserDefaults.standard.set(on, forKey: "testPro"); Task { await refresh() } }
    #endif
}
