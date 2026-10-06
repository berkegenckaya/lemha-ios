import StoreKit
import SwiftUI

struct PaywallView: View {
    let language: AppLanguage
    var onClose: () -> Void

    @EnvironmentObject private var store: Store
    @State private var selectedID = Store.yearlyID
    @State private var trialDays: Int?
    @State private var purchasing = false

    private func t(_ key: String) -> String { L10n.t(key, language) }

    private var selected: Product? { store.products.first { $0.id == selectedID } }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.lemhaForest.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    Image("Logo")
                        .resizable()
                        .frame(width: 84, height: 84)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .shadow(color: .black.opacity(0.3), radius: 16, y: 8)
                        .padding(.top, 40)

                    Text(t("premium.title"))
                        .font(.serif(.largeTitle, weight: .medium))
                        .padding(.top, 20)
                    Text(t("premium.subtitle"))
                        .font(.serif(.title3))
                        .foregroundStyle(Color.lemhaGold)
                        .padding(.top, 4)

                    VStack(alignment: .leading, spacing: 18) {
                        feature("sparkles", "premium.f1", "premium.f1sub")
                        feature("paintpalette", "premium.f2", "premium.f2sub")
                        feature("heart", "premium.f3", "premium.f3sub")
                    }
                    .padding(.top, 32)

                    plans.padding(.top, 32)

                    Button(action: buy) {
                        ZStack {
                            if purchasing { ProgressView().tint(Color.lemhaForest) } else {
                                Text(selectedID == Store.yearlyID && trialDays != nil ? t("cta.trial") : t("cta.continue"))
                            }
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(Color.lemhaCreamFixed, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(Color.lemhaForest)
                    }
                    .disabled(selected == nil || purchasing)
                    .padding(.top, 20)

                    if store.products.isEmpty && !store.isLoading {
                        Text(t("unavailable"))
                            .font(.footnote)
                            .foregroundStyle(Color.lemhaGold)
                            .multilineTextAlignment(.center)
                            .padding(.top, 12)
                    }

                    Button(t("notNow"), action: onClose)
                        .font(.subheadline.weight(.medium))
                        .frame(minHeight: 44)
                        .padding(.top, 6)

                    Text(t("legal"))
                        .font(.caption2)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color(hex: 0xB9C4BC))
                        .padding(.top, 8)

                    HStack(spacing: 16) {
                        Button(t("restore")) { Task { await store.restore(); if store.isPremium { onClose() } } }
                        Link(t("terms"), destination: Links.terms)
                        Link(t("privacyLink"), destination: Links.privacy)
                    }
                    .font(.caption.weight(.medium))
                    .padding(.vertical, 16)
                }
                .padding(.horizontal, 24)
                .foregroundStyle(Color.lemhaCreamFixed)
            }

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 44, height: 44)
                    .foregroundStyle(Color(hex: 0xB9C4BC))
            }
            .accessibilityLabel(t("notNow"))
            .padding(.trailing, 8)
        }
        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
        .task {
            if store.products.isEmpty { await store.loadProducts() }
            await loadTrial()
        }
    }

    private func feature(_ symbol: String, _ title: String, _ subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(Color.lemhaGold)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(t(title)).font(.body.weight(.semibold))
                Text(t(subtitle)).font(.subheadline).foregroundStyle(Color(hex: 0xC9D3CC))
            }
            Spacer(minLength: 0)
        }
    }

    private var plans: some View {
        VStack(spacing: 12) {
            planRow(id: Store.monthlyID, title: t("plan.monthly"),
                    price: store.monthly.map { "\($0.displayPrice) \(t("plan.perMonth"))" } ?? "—",
                    note: nil)
            planRow(id: Store.yearlyID, title: t("plan.yearly"),
                    price: store.yearly.map { "\($0.displayPrice) \(t("plan.perYear"))" } ?? "—",
                    note: trialDays.map { String(format: t("plan.trialDays"), $0) },
                    badge: savingsPercent.map { String(format: t("plan.save"), $0) })
            planRow(id: Store.lifetimeID, title: t("plan.lifetime"),
                    price: store.lifetime?.displayPrice ?? "—", note: t("plan.once"))
        }
    }

    /// Yearly vs twelve months of the monthly plan, from the live store prices.
    private var savingsPercent: Int? {
        guard let m = store.monthly?.price, let y = store.yearly?.price, m > 0 else { return nil }
        let pct = Int(((1 - (y / (m * 12) as NSDecimalNumber).doubleValue) * 100).rounded())
        return pct >= 5 ? pct : nil
    }

    private func planRow(id: String, title: String, price: String, note: String?, badge: String? = nil) -> some View {
        let isSelected = selectedID == id
        return Button { selectedID = id } label: {
            HStack(spacing: 14) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.lemhaGold : Color(hex: 0x7F948A))
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(title).font(.headline)
                        if let badge {
                            Text(badge)
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(Color.lemhaGold, in: Capsule())
                                .foregroundStyle(Color.lemhaForest)
                        }
                    }
                    if let note { Text(note).font(.caption).foregroundStyle(Color(hex: 0xC9D3CC)) }
                }
                Spacer()
                Text(price).font(.headline)
            }
            .padding(16)
            .frame(minHeight: 64)
            .background(Color.white.opacity(isSelected ? 0.12 : 0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isSelected ? Color.lemhaGold : .clear, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func loadTrial() async {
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
            let ok = await store.purchase(product)
            purchasing = false
            if ok { onClose() }
        }
    }
}
