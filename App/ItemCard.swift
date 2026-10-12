import StoreKit
import SwiftUI

struct ItemCard: View {
    let item: Item
    let language: AppLanguage
    var caption: String? = nil
    var showTafsir = false
    @EnvironmentObject private var favorites: Favorites
    @Environment(\.requestReview) private var requestReview
    @State private var shareImage: Image?
    @State private var tafsirOpen = false
    @State private var fridaySheet = false

    var body: some View {
        VStack(spacing: 18) {
            if let caption {
                Text(caption.uppercased(with: Locale(identifier: language.rawValue)))
                    .font(.caption.weight(.semibold))
                    .tracking(language == .ar ? 0 : 1.2)
                    .foregroundStyle(Color.lemhaAccent)
            }

            ArabicText(text: item.arabic, size: 30)
                .foregroundStyle(Color.lemhaInk)
                .lineSpacing(6)

            if let translation = item.translation(language) {
                Text(translation)
                    .font(.serif(.body))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.lemhaInk)
            }

            VStack(spacing: 4) {
                Text(item.fullSource(language))
                    .font(.footnote)
                    .foregroundStyle(Color.lemhaMuted)
                if let grade = item.grade?.value(language) ?? item.grade?.en {
                    Text(grade)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.lemhaAccent.opacity(0.15), in: Capsule())
                        .foregroundStyle(Color.lemhaAccent)
                }
            }

            if let tafsir = TafsirStore.text(for: item.id, language) {
                tafsirSection(tafsir)
            }

            HStack(spacing: 8) {
                Button {
                    favorites.toggle(item.id)
                    if favorites.contains(item.id), ReviewPrompt.noteFavoriteAdded(total: favorites.ids.count) { requestReview() }
                } label: {
                    Image(systemName: favorites.contains(item.id) ? "heart.fill" : "heart")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(L10n.t("favorites", language))
                Menu {
                    if let shareImage {
                        ShareLink(item: shareImage, preview: SharePreview(item.fullSource(language), image: shareImage)) {
                            Label(L10n.t("share.image", language), systemImage: "photo")
                        }
                    }
                    ShareLink(item: item.shareText) {
                        Label(L10n.t("share.text", language), systemImage: "text.quote")
                    }
                    if item.tags.contains("friday") {
                        Button { fridaySheet = true } label: {
                            Label(L10n.t("friday.share", language), systemImage: "moon.stars")
                        }
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up").frame(width: 44, height: 44)
                }
                .accessibilityLabel(L10n.t("share", language))
            }
            .font(.title3)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .sheet(isPresented: $fridaySheet) { FridayShareSheet(item: item, language: language) }
        .onAppear { tafsirOpen = showTafsir }
        .task(id: item.id) {
            shareImage = ShareCard.render(item: item, language: language, theme: Shared.activeTheme)
        }
        .background(Color.lemhaCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

extension ItemCard {
    @ViewBuilder
    fileprivate func tafsirSection(_ text: String) -> some View {
        VStack(spacing: 10) {
            Button { withAnimation(.easeInOut(duration: 0.2)) { tafsirOpen.toggle() } } label: {
                HStack(spacing: 6) {
                    Text(L10n.t("tafsir", language)).font(.subheadline.weight(.semibold))
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.bold))
                        .rotationEffect(.degrees(tafsirOpen ? 180 : 0))
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 40)
                .background(Color.lemhaAccent.opacity(0.12), in: Capsule())
                .foregroundStyle(Color.lemhaAccent)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(tafsirOpen ? .isSelected : [])

            if tafsirOpen {
                VStack(spacing: 8) {
                    Text(text)
                        .font(language == .ar ? .arabic(20, relativeTo: .body) : .serif(.callout))
                        .multilineTextAlignment(language == .ar ? .trailing : .leading)
                        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
                        .foregroundStyle(Color.lemhaInk)
                        .frame(maxWidth: .infinity, alignment: language.isRTL ? .trailing : .leading)
                    Text(L10n.t("tafsir.source", language))
                        .font(.caption2)
                        .foregroundStyle(Color.lemhaMuted)
                        .multilineTextAlignment(.center)
                }
                .transition(.opacity)
            }
        }
    }
}

struct DetailSheet: View {
    let item: Item
    let language: AppLanguage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                ItemCard(item: item, language: language, showTafsir: true).padding()
            }
            .background(Color.lemhaBackground)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: { Image(systemName: "xmark.circle.fill") }
                        .foregroundStyle(Color.lemhaMuted)
                        .accessibilityLabel(L10n.t("close", language))
                }
            }
        }
    }
}
