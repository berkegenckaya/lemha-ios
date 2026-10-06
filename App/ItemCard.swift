import SwiftUI

struct ItemCard: View {
    let item: Item
    let language: AppLanguage
    var caption: String? = nil
    @EnvironmentObject private var favorites: Favorites
    @State private var shareImage: Image?

    var body: some View {
        VStack(spacing: 18) {
            if let caption {
                Text(caption.uppercased(with: Locale(identifier: language.rawValue)))
                    .font(.caption.weight(.semibold))
                    .tracking(1.2)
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

            HStack(spacing: 8) {
                Button { favorites.toggle(item.id) } label: {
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
                } label: {
                    Image(systemName: "square.and.arrow.up").frame(width: 44, height: 44)
                }
                .accessibilityLabel(L10n.t("share", language))
            }
            .font(.title3)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .task(id: item.id) {
            shareImage = ShareCard.render(item: item, language: language, theme: Shared.activeTheme)
        }
        .background(Color.lemhaCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct DetailSheet: View {
    let item: Item
    let language: AppLanguage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                ItemCard(item: item, language: language).padding()
            }
            .background(Color.lemhaBackground)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: { Image(systemName: "xmark.circle.fill") }
                        .foregroundStyle(Color.lemhaMuted)
                }
            }
        }
    }
}
