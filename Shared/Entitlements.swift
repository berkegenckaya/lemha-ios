import StoreKit

/// Premium state from StoreKit, shared by the app and the widget. Subscriptions store their expiry in the
/// App Group, so the widget drops Premium when one lapses while the app stays closed, and checks StoreKit
/// itself before doing so (an auto-renewal may have happened in the meantime).
enum Entitlements {
    static let productIDs = ["com.ajans.lemha.premium.monthly", "com.ajans.lemha.premium.yearly", "com.ajans.lemha.premium.lifetime"]

    /// `until` is nil when nothing expires (lifetime purchase).
    static func current() async -> (active: Bool, until: Date?) {
        var active = false
        var lifetime = false
        var until: Date?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  productIDs.contains(transaction.productID),
                  transaction.revocationDate == nil else { continue }
            active = true
            if var expiry = transaction.expirationDate {
                // In a billing grace period StoreKit still grants the subscription while its expiry is already
                // past. Keep it on for a few hours so the widget checks again rather than dropping it right away.
                if expiry <= Date() { expiry = Date().addingTimeInterval(6 * 3600) }
                until = max(until ?? expiry, expiry)
            } else {
                lifetime = true
            }
        }
        return (active, lifetime ? nil : until)
    }

    static func save(active: Bool, until: Date?) {
        Shared.defaults.set(active, forKey: Shared.Key.premium)
        if active, let until {
            Shared.defaults.set(until, forKey: Shared.Key.premiumUntil)
        } else {
            Shared.defaults.removeObject(forKey: Shared.Key.premiumUntil)
        }
    }

    /// The stored subscription expiry, when Premium is on and comes from a subscription.
    static var storedExpiry: Date? {
        guard Shared.defaults.bool(forKey: Shared.Key.premium) else { return nil }
        return Shared.defaults.object(forKey: Shared.Key.premiumUntil) as? Date
    }
}
