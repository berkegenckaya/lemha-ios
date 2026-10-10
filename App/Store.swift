import StoreKit
import WidgetKit

/// StoreKit 2 purchases. No server: entitlements are verified on device and mirrored
/// into the App Group so the widget can read them.
@MainActor
final class Store: ObservableObject {
    enum PurchaseOutcome { case purchased, cancelled, pending, failed }

    static let monthlyID = "com.ajans.lemha.premium.monthly"
    static let yearlyID = "com.ajans.lemha.premium.yearly"
    static let lifetimeID = "com.ajans.lemha.premium.lifetime"
    static let productIDs = Entitlements.productIDs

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
            // Entitlements first: they work offline, while loading products can wait on the network.
            await refreshEntitlements()
            await loadProducts()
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
        var (active, until) = await Entitlements.current()
        #if DEBUG
        if Shared.defaults.bool(forKey: "debugPremium") { active = true; until = nil }
        #endif
        #if TESTER_PREMIUM
        // TestFlight builds carry a sandbox receipt; App Store installs do not.
        if Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt" { active = true; until = nil }
        #endif
        setPremium(active, until: until)
    }

    func purchase(_ product: Product) async -> PurchaseOutcome {
        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                await transaction.finish()
                await refreshEntitlements()
                return .purchased
            case .success(.unverified):
                return .failed
            case .pending:
                return .pending
            case .userCancelled:
                return .cancelled
            @unknown default:
                return .failed
            }
        } catch {
            return .failed
        }
    }

    /// Returns whether Premium is active afterwards.
    func restore() async -> Bool {
        try? await AppStore.sync()
        await refreshEntitlements()
        return isPremium
    }

    private func setPremium(_ value: Bool, until: Date?) {
        let changed = value != isPremium || value != Shared.isPremium || until != Entitlements.storedExpiry
        Entitlements.save(active: value, until: until)
        isPremium = value
        if changed { WidgetCenter.shared.reloadAllTimelines() }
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
    static let privacy = URL(string: "https://berkegenckaya.github.io/lemha-legal/privacy/")!
}
