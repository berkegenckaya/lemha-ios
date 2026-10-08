import StoreKit
import WidgetKit

/// StoreKit 2 purchases. No server: entitlements are verified on device and mirrored
/// into the App Group so the widget can read them.
@MainActor
final class Store: ObservableObject {
    static let monthlyID = "com.ajans.lemha.premium.monthly"
    static let yearlyID = "com.ajans.lemha.premium.yearly"
    static let lifetimeID = "com.ajans.lemha.premium.lifetime"
    static let productIDs = [monthlyID, yearlyID, lifetimeID]

    @Published private(set) var products: [Product] = []
    @Published private(set) var isPremium = Shared.isPremium
    @Published private(set) var isLoading = false
    @Published var showPaywall = false

    private var updates: Task<Void, Never>?

    init() {
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refreshEntitlements()
            }
        }
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    deinit { updates?.cancel() }

    var monthly: Product? { products.first { $0.id == Self.monthlyID } }
    var yearly: Product? { products.first { $0.id == Self.yearlyID } }
    var lifetime: Product? { products.first { $0.id == Self.lifetimeID } }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        products = (try? await Product.products(for: Self.productIDs)) ?? []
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
        #if DEBUG
        if Shared.defaults.bool(forKey: "debugPremium") { active = true }
        #endif
        #if TESTER_PREMIUM
        // TestFlight builds carry a sandbox receipt; App Store installs do not.
        if Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt" { active = true }
        #endif
        setPremium(active)
    }

    /// Returns true when the purchase went through.
    func purchase(_ product: Product) async -> Bool {
        guard let result = try? await product.purchase() else { return false }
        switch result {
        case .success(.verified(let transaction)):
            await transaction.finish()
            await refreshEntitlements()
            return true
        default:
            return false
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await refreshEntitlements()
    }

    private func setPremium(_ value: Bool) {
        guard value != isPremium || value != Shared.isPremium else { return }
        isPremium = value
        Shared.defaults.set(value, forKey: Shared.Key.premium)
        WidgetCenter.shared.reloadAllTimelines()
    }

    #if DEBUG
    func setDebugPremium(_ on: Bool) {
        Shared.defaults.set(on, forKey: "debugPremium")
        Task { await refreshEntitlements() }
    }
    #endif
}

enum Links {
    /// Apple's standard EULA.
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let privacy = URL(string: "https://berkegenckaya.github.io/lemha-legal/")!
}
