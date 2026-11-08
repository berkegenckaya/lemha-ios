import StoreKit
import SwiftUI

struct PaywallView: View {
    let language: AppLanguage
    var onClose: () -> Void

    @EnvironmentObject private var store: Store
    @Environment(\.purchase) private var purchaseAction
    @State private var selectedID = Store.yearlyID
    @State private var trialDays: Int?
    @State private var purchasing = false
    @State private var notice: String?

    private func t(_ key: String) -> String { L10n.t(key, language) }

    private var selected: Product? { store.products.first { $0.id == selectedID } }

    private let soft = Color(hex: 0xC9D3CC)
    private let faint = Color(hex: 0xB9C4BC)

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                header
                VStack(alignment: .leading, spacing: 14) {
                    feature("sparkles", "premium.f1", "premium.f1sub")
                    feature("paintpalette", "premium.f2", "premium.f2sub")
                }
                .padding(.top, 24)

                plans.padding(.top, 24)

                Text(t("premium.free"))
                    .font(.footnote)
                    .foregroundStyle(soft)
                    .multilineTextAlignment(.center)
                    .padding(.top, 16)

                Text(t("legal"))
                    .font(.caption2)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(faint)
                    .padding(.top, 12)

                links.padding(.vertical, 12)
            }
            .padding(.horizontal, 24)
        }
        .scrollIndicators(.hidden)
        // Buying stays in reach on every screen size; the rest scrolls behind it.
        .safeAreaInset(edge: .bottom, spacing: 0) { purchaseBar }
        .overlay(alignment: .topTrailing) { closeButton }
        .foregroundStyle(Color.lemhaCreamFixed)
        .background(Color.lemhaForest.ignoresSafeArea())
        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
        .noticeAlert($notice, language: language)
        .task {
            if store.products.isEmpty { await store.loadProducts() }
            await loadTrial()
        }
    }

    // MARK: Parts

    private var header: some View {
        VStack(spacing: 0) {
            Image("Logo")
                .resizable()
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                .shadow(color: .black.opacity(0.3), radius: 12, y: 6)
                .padding(.top, 28)
            Text(t("premium.title"))
                .font(.serif(.title, weight: .medium))
                .padding(.top, 14)
            Text(t("premium.subtitle"))
                .font(.serif(.body))
                .foregroundStyle(Color.lemhaGold)
                .padding(.top, 2)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    private var closeButton: some View {
        Button(action: onClose) {
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 44, height: 44)
                .foregroundStyle(faint)
        }
        .accessibilityLabel(t("notNow"))
        .padding(.horizontal, 8)
    }

    private var purchaseBar: some View {
        VStack(spacing: 4) {
            Button(action: buy) {
                ZStack {
                    if purchasing { ProgressView().tint(Color.lemhaForest) } else {
                        Text(selectedID == Store.yearlyID && trialDays != nil ? t("cta.trial") : t("cta.continue"))
                    }
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(Color.lemhaCreamFixed, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .foregroundStyle(Color.lemhaForest)
            }
            .disabled(selected == nil || purchasing)

            if store.products.isEmpty && !store.isLoading && !Self.samplePrices {
                Text(t("unavailable"))
                    .font(.caption)
                    .foregroundStyle(Color.lemhaGold)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button(t("notNow"), action: onClose)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(soft)
                .frame(minHeight: 40)
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .background {
            Rectangle().fill(Color.lemhaForest.shadow(.drop(color: .black.opacity(0.25), radius: 12, y: -4))).ignoresSafeArea()
        }
    }

    private var links: some View {
        HStack(spacing: 16) {
            Button(t("restore")) {
                Task { if await store.restore() { onClose() } else { notice = t("restore.none") } }
            }
            Link(t("terms"), destination: Links.terms)
            Link(t("privacyLink"), destination: Links.privacy)
        }
        .font(.caption.weight(.medium))
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }

    private func feature(_ symbol: String, _ title: String, _ subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(Color.lemhaGold)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(t(title)).font(.body.weight(.semibold))
                Text(t(subtitle)).font(.subheadline).foregroundStyle(soft)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: Plans

    private var plans: some View {
        VStack(spacing: 10) {
            planRow(id: Store.monthlyID, title: t("plan.monthly"), price: price(Store.monthlyID), period: t("plan.perMonth"), note: nil)
            planRow(id: Store.yearlyID, title: t("plan.yearly"), price: price(Store.yearlyID), period: t("plan.perYear"),
                    note: trialDays.map { String(format: t("plan.trialDays"), $0) },
                    badge: savingsPercent.map { String(format: t("plan.save"), $0) })
            planRow(id: Store.lifetimeID, title: t("plan.lifetime"), price: price(Store.lifetimeID), period: nil, note: t("plan.once"))
        }
    }

    private func price(_ id: String) -> String {
        if let product = store.products.first(where: { $0.id == id }) { return product.displayPrice }
        #if DEBUG
        // `-dbg_paywallPrices 1` fills in long sample prices to check the layout without StoreKit.
        if Self.samplePrices {
            return [Store.monthlyID: "₺249,99", Store.yearlyID: "₺1.499,99", Store.lifetimeID: "₺4.999,99"][id] ?? "—"
        }
        #endif
        return "—"
    }

    private static var samplePrices: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "dbg_paywallPrices")
        #else
        false
        #endif
    }

    /// Yearly vs twelve months of the monthly plan, from the live store prices.
    private var savingsPercent: Int? {
        #if DEBUG
        if Self.samplePrices && store.products.isEmpty { return 50 }
        #endif
        guard let m = store.monthly?.price, let y = store.yearly?.price, m > 0 else { return nil }
        let pct = Int(((1 - (y / (m * 12) as NSDecimalNumber).doubleValue) * 100).rounded())
        return pct >= 5 ? pct : nil
    }

    private func planRow(id: String, title: String, price: String, period: String?, note: String?, badge: String? = nil) -> some View {
        let isSelected = selectedID == id
        return Button { selectedID = id } label: {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.lemhaGold : Color(hex: 0x7F948A))
                VStack(alignment: .leading, spacing: 3) {
                    // Title and badge share a line when they fit, otherwise the badge moves under the title.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { Text(title).font(.headline); badge.map(badgeView) }
                        VStack(alignment: .leading, spacing: 3) { Text(title).font(.headline); badge.map(badgeView) }
                    }
                    if let note {
                        Text(note).font(.caption).foregroundStyle(soft)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .trailing, spacing: 1) {
                    Text(price).font(.headline).monospacedDigit()
                    if let period { Text(period).font(.caption).foregroundStyle(soft) }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .layoutPriority(1)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(minHeight: 60)
            .background(Color.white.opacity(isSelected ? 0.12 : 0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isSelected ? Color.lemhaGold : .clear, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func badgeView(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .lineLimit(1)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(Color.lemhaGold, in: Capsule())
            .foregroundStyle(Color.lemhaForest)
    }

    // MARK: Actions

    private func loadTrial() async {
        #if DEBUG
        if Self.samplePrices && store.products.isEmpty { trialDays = 7; return }
        #endif
        guard let sub = store.yearly?.subscription, let offer = sub.introductoryOffer,
              offer.paymentMode == .freeTrial, await sub.isEligibleForIntroOffer else { trialDays = nil; return }
        let p = offer.period
        switch p.unit {
        case .day: trialDays = p.value
        case .week: trialDays = p.value * 7
        case .month: trialDays = p.value * 30
        case .year: trialDays = p.value * 365
        @unknown default: trialDays = nil
        }
    }

    private func buy() {
        guard let product = selected else { return }
        purchasing = true
        Task {
            let outcome = await store.purchase(product) { try await purchaseAction($0) }
            purchasing = false
            switch outcome {
            case .purchased: onClose()
            case .pending: notice = t("purchase.pending")
            case .failed:
                // If products failed to load earlier, try again so the next tap can work.
                if store.products.isEmpty { await store.loadProducts() }
                notice = [t("purchase.failed"), store.lastErrorDetail].compactMap { $0 }.joined(separator: "\n\n")
            case .cancelled: break
            }
        }
    }
}

extension View {
    /// A one-button alert that shows `message` while it is set.
    func noticeAlert(_ message: Binding<String?>, language: AppLanguage) -> some View {
        alert(message.wrappedValue ?? "", isPresented: Binding(get: { message.wrappedValue != nil }, set: { if !$0 { message.wrappedValue = nil } })) {
            Button(L10n.t("ok", language)) {}
        }
    }
}
