import StoreKit
import SwiftUI
import WidgetKit

struct TodayView: View {
    let language: AppLanguage
    @EnvironmentObject private var store: Store
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.requestReview) private var requestReview
    @AppStorage(Shared.Key.need, store: Shared.defaults) private var needRaw = ""
    @State private var now = Shared.now
    @State private var fridaySheet = false

    /// The need actually in effect: a stored pick only counts while premium is active.
    private var need: Need? { store.isPremium ? Need(rawValue: needRaw) : nil }

    var body: some View {
        let item = ContextEngine.item(at: now, need: need)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    NeedPicker(language: language, selected: need) { pick in
                        if pick != nil && !store.isPremium {
                            store.showPaywall = true
                            return
                        }
                        needRaw = pick?.rawValue ?? ""
                        WidgetCenter.shared.reloadAllTimelines()
                    }

                    ItemCard(item: item, language: language,
                             caption: ContextEngine.caption(at: now, item: item, need: need, language: language))
                        .padding(.horizontal)

                    if ContextEngine.isFriday(now) {
                        Button { fridaySheet = true } label: {
                            Label(L10n.t("friday.shareButton", language), systemImage: "moon.stars.fill")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .background(Color.lemhaForest, in: Capsule())
                                .foregroundStyle(Color.lemhaCreamFixed)
                        }
                        .padding(.horizontal)
                        .sheet(isPresented: $fridaySheet) { FridayShareSheet(item: item, language: language) }
                    }
                }
                .padding(.vertical)
            }
            .background(Color.lemhaBackground)
            .navigationTitle(L10n.t("today", language))
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    now = Shared.now
                    Task { if await ReviewPrompt.noteWidgetInstalled() { requestReview() } }
                }
            }
            // Moves on to the next slot's item while the app stays open.
            .task(id: now) {
                let wait = ContextEngine.nextBoundary(after: now).timeIntervalSince(now)
                try? await Task.sleep(for: .seconds(max(wait, 1) + 1))
                if !Task.isCancelled { now = Shared.now }
            }
            .onAppear { if ReviewPrompt.noteActiveDay() { requestReview() } }
            .task { if await ReviewPrompt.noteWidgetInstalled() { requestReview() } }
        }
    }
}

/// Horizontal chips for "what do you need right now". Locked chips open the paywall.
struct NeedPicker: View {
    let language: AppLanguage
    let selected: Need?
    var onPick: (Need?) -> Void
    @EnvironmentObject private var store: Store

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t("needs.title", language))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.lemhaMuted)
                .padding(.horizontal)
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        chip(label: L10n.t("needs.general", language), symbol: "circle.grid.2x2", isOn: selected == nil, locked: false) {
                            onPick(nil)
                        }
                        ForEach(Need.allCases) { need in
                            chip(label: need.label(language), symbol: need.symbol, isOn: selected == need, locked: !store.isPremium) {
                                onPick(need)
                            }
                            .id(need)
                        }
                    }
                    .padding(.horizontal)
                }
                .onAppear { if let selected { proxy.scrollTo(selected, anchor: .center) } }
            }
        }
    }

    private func chip(label: String, symbol: String, isOn: Bool, locked: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol).font(.footnote)
                Text(label).font(.subheadline.weight(.medium))
                if locked {
                    Image(systemName: "lock.fill").font(.caption2).opacity(0.6)
                }
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 40)
            .background(isOn ? Color.lemhaForest : Color.lemhaCard, in: Capsule())
            .foregroundStyle(isOn ? Color.lemhaCreamFixed : Color.lemhaInk)
            .overlay(Capsule().stroke(isOn ? .clear : Color.lemhaMuted.opacity(0.25)))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
