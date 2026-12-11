import RevenueCat
import StoreKit
import WidgetKit

/// StoreKit 2 purchases. Entitlements are verified on device and mirrored into the App Group so the widget
/// can read them. RevenueCat only records purchases for its dashboard (`purchasesAreCompletedBy: .myApp`):
/// it never decides Premium, so the app works the same when it is off or unreachable.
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

    /// Configures RevenueCat when Info.plist carries a key (`REVENUECAT_API_KEY` in project.yml).
    static func configureRevenueCat() {
        guard let key = Bundle.main.object(forInfoDictionaryKey: "RevenueCatAPIKey") as? String,
              key.hasPrefix("appl_") else { return }
        #if DEBUG
        Purchases.logLevel = .warn
        #endif
        Purchases.configure(with: .builder(withAPIKey: key)
            .with(purchasesAreCompletedBy: .myApp, storeKitVersion: .storeKit2)
            .build())
    }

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

    /// Last purchase error text, shown under the generic failure message so a failure can be diagnosed.
    private(set) var lastErrorDetail: String?

    /// `buy` should be SwiftUI's `@Environment(\.purchase)` action: it presents the payment sheet
    /// in the view's own scene. A bare `product.purchase()` can fail to find a scene on iPad.
    func purchase(_ product: Product, using buy: (Product) async throws -> Product.PurchaseResult) async -> PurchaseOutcome {
        lastErrorDetail = nil
        do {
            let result = try await buy(product)
            if Purchases.isConfigured { _ = try? await Purchases.shared.recordPurchase(result) }
            switch result {
            case .success(.verified(let transaction)):
                await transaction.finish()
                await refreshEntitlements()
                return .purchased
            case .success(.unverified(_, let error)):
                lastErrorDetail = error.localizedDescription
                return .failed
            case .pending:
                return .pending
            case .userCancelled:
                return .cancelled
            @unknown default:
                return .failed
            }
        } catch StoreKitError.userCancelled {
            return .cancelled
        } catch {
            lastErrorDetail = error.localizedDescription
            return .failed
        }
    }

    /// Returns whether Premium is active afterwards.
    func restore() async -> Bool {
        try? await AppStore.sync()
        if Purchases.isConfigured { _ = try? await Purchases.shared.syncPurchases() }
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
