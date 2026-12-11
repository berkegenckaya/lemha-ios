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


    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                header
                VStack(alignment: .leading, spacing: 14) {
                    feature("premium.g1", "premium.g1sub")
                    feature("premium.g2", "premium.g2sub")
                    feature("premium.g3", "premium.g3sub")
                }
                .padding(.horizontal, 22)
                .padding(.top, 20)

                plans.padding(.horizontal, 16).padding(.top, 20)

                if selectedID == Store.yearlyID, let trialDays { trialTimeline(trialDays).padding(.horizontal, 16).padding(.top, 16) }

                Text(t("premium.free"))
                    .font(.footnote)
                    .foregroundStyle(Color.lemhaHeroMuted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
                    .padding(.top, 18)

                Text(t("legal"))
                    .font(.caption2)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.lemhaMuted)
                    .padding(.horizontal, 24)
                    .padding(.top, 12)

                links.padding(.vertical, 12)
            }
        }
        .scrollIndicators(.hidden)
        // Buying stays in reach on every screen size; the rest scrolls behind it.
        .safeAreaInset(edge: .bottom, spacing: 0) { purchaseBar }
        .foregroundStyle(Color.lemhaInk)
        .background(Color.lemhaBackground.ignoresSafeArea())
        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
        .noticeAlert($notice, language: language)
        .task {
            if store.products.isEmpty { await store.loadProducts() }
            await loadTrial()
        }
    }

    // MARK: Parts

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .background(Color.lemhaCreamFixed.opacity(0.10), in: Circle())
                        .foregroundStyle(Color.lemhaCreamFixed)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t("notNow"))
            }
            Text("لمحة").font(.arabic(26)).foregroundStyle(Color.lemhaGold)
            Text(t("premium.title"))
                .font(.newsreader(32, weight: .medium, relativeTo: .largeTitle))
                .foregroundStyle(Color.lemhaCreamFixed)
            Text(t("premium.subtitle"))
                .font(.newsreader(18))
                .foregroundStyle(Color(hex: 0xD5DDD7))
        }
        .padding(.horizontal, 22)
        .padding(.top, 8)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .bottom) {
            UnevenRoundedRectangle(bottomLeadingRadius: 32, bottomTrailingRadius: 32, style: .continuous)
                .fill(Color.lemhaForest)
                .overlay(UnevenRoundedRectangle(bottomLeadingRadius: 32, bottomTrailingRadius: 32, style: .continuous)
                    .stroke(Color.lemhaGold.opacity(0.28)))
                .padding(.top, -400)
        }
    }

    private var purchaseBar: some View {
        VStack(spacing: 6) {
            Button(action: buy) {
                ZStack {
                    if purchasing { ProgressView().tint(Color.lemhaOnGold) } else {
                        Text(ctaTitle)
                    }
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(Color.lemhaGold, in: Capsule())
                .foregroundStyle(Color.lemhaOnGold)
            }
            .disabled(selected == nil || purchasing)

            if selectedID == Store.yearlyID, let trialDays {
                Text(String(format: t("trial.fine"), trialDays))
                    .font(.caption)
                    .foregroundStyle(Color.lemhaMuted)
            }

            if store.products.isEmpty && !store.isLoading && !Self.samplePrices {
                Text(t("unavailable"))
                    .font(.caption)
                    .foregroundStyle(Color.lemhaGold)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button(t("notNow"), action: onClose)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.lemhaHeroMuted)
                .frame(minHeight: 40)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .background {
            Rectangle().fill(Color.lemhaBackground.shadow(.drop(color: .black.opacity(0.4), radius: 12, y: -4))).ignoresSafeArea()
        }
    }

    private var ctaTitle: String {
        if selectedID == Store.yearlyID, let trialDays { return String(format: t("cta.trialDays"), trialDays) }
        return t("cta.continue")
    }

    /// Today → reminder two days before the end → the first charge.
    private func trialTimeline(_ days: Int) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(format: t("trial.title"), days).uppercased(with: Locale(identifier: language.rawValue)))
                .font(.caption.weight(.semibold))
                .tracking(language == .ar ? 0 : 1.4)
                .foregroundStyle(Color.lemhaGold)
            VStack(alignment: .leading, spacing: 0) {
                step(dot: .filled, title: t("trial.today"), detail: t("trial.todaySub"), last: false)
                step(dot: .ring(Color.lemhaGold), title: String(format: t("trial.remind"), max(days - 2, 1)), detail: t("trial.remindSub"), last: false)
                step(dot: .ring(Color(hex: 0x5E6B64)), title: String(format: t("trial.remind"), days),
                     detail: t("trial.endSub").replacingOccurrences(of: "%@", with: price(Store.yearlyID)), last: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .plainSurface()
    }

    private enum Dot { case filled, ring(Color) }

    private func step(dot: Dot, title: String, detail: String, last: Bool) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                switch dot {
                case .filled: Circle().fill(Color.lemhaGold).frame(width: 14, height: 14)
                case .ring(let color): Circle().strokeBorder(color, lineWidth: 2).frame(width: 14, height: 14)
                }
                if !last { Rectangle().fill(Color(hex: 0x2A3A33)).frame(width: 2).frame(minHeight: 28) }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.caption).foregroundStyle(Color.lemhaMuted).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.bottom, last ? 0 : 12)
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

    private func feature(_ title: String, _ subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark")
                .font(.system(size: 11, weight: .heavy))
                .frame(width: 24, height: 24)
                .background(Color.lemhaGold.opacity(0.15), in: Circle())
                .foregroundStyle(Color.lemhaGold)
            VStack(alignment: .leading, spacing: 2) {
                Text(t(title)).font(.subheadline.weight(.medium))
                Text(t(subtitle)).font(.caption).foregroundStyle(Color.lemhaMuted)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: Plans

    private var plans: some View {
        VStack(spacing: 10) {
            planRow(id: Store.yearlyID, title: t("plan.yearly"), price: price(Store.yearlyID), period: t("plan.perYear"),
                    note: trialDays.map { String(format: t("plan.trialDays"), $0) },
                    badge: savingsPercent.map { String(format: t("plan.save"), $0) })
            planRow(id: Store.monthlyID, title: t("plan.monthly"), price: price(Store.monthlyID), period: t("plan.perMonth"), note: nil)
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
                Circle()
                    .strokeBorder(isSelected ? Color.lemhaGold : Color(hex: 0x5E6B64), lineWidth: isSelected ? 6 : 2)
                    .frame(width: 20, height: 20)
                VStack(alignment: .leading, spacing: 3) {
                    // Title and badge share a line when they fit, otherwise the badge moves under the title.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { Text(title).font(.headline); badge.map(badgeView) }
                        VStack(alignment: .leading, spacing: 3) { Text(title).font(.headline); badge.map(badgeView) }
                    }
                    if let note {
                        Text(note).font(.caption).foregroundStyle(Color.lemhaMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .trailing, spacing: 1) {
                    Text(price).font(.newsreader(18, weight: .semibold)).monospacedDigit()
                    if let period { Text(period).font(.caption).foregroundStyle(Color.lemhaMuted) }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .layoutPriority(1)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 64)
            .background(isSelected ? Color.lemhaForest : Color.lemhaCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(isSelected ? Color.lemhaGold : Color.lemhaCardBorder, lineWidth: isSelected ? 1.5 : 1))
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
            .foregroundStyle(Color.lemhaOnGold)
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
            case .purchased:
                if product.id == Store.yearlyID, let trialDays {
                    await TrialReminder.schedule(trialDays: trialDays, price: product.displayPrice, language: language)
                }
                onClose()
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
