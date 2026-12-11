import StoreKit
import SwiftUI

/// The forest-green card for one verse or hadith (Today screen, onboarding sample).
struct ItemCard: View {
    let item: Item
    let language: AppLanguage
    var caption: String? = nil
    @EnvironmentObject private var favorites: Favorites
    @State private var detailOpen = false

    /// The detail screen has something more to show: a tafsir for verses, a sharh for hadiths.
    private var hasDetail: Bool {
        item.type == .verse ? TafsirStore.text(for: item.id, language) != nil : SharhStore.has(item.id)
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                if let caption { Eyebrow(text: caption, language: language) }
                Spacer()
                if let grade = item.grade?.value(language) ?? item.grade?.en { GradePill(text: grade) }
            }

            ArabicText(text: item.arabic, size: 27)
                .foregroundStyle(Color.lemhaCreamFixed)
                .lineSpacing(8)
                .padding(.top, 4)

            if let translation = item.translation(language) {
                Text(translation)
                    .font(.newsreader(19, weight: .medium))
                    .lineSpacing(2)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.lemhaCreamFixed)
            }

            SourceLine(text: item.fullSource(language))

            HStack(spacing: 8) {
                if hasDetail {
                    Button { detailOpen = true } label: {
                        Label(L10n.t(item.type == .verse ? "tafsir" : "sharh.button", language), systemImage: "book.closed")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Color.lemhaGold, in: Capsule())
                            .foregroundStyle(Color.lemhaOnGold)
                    }
                    .buttonStyle(.plain)
                } else {
                    Spacer()
                }
                FavoriteButton(item: item, language: language) { on in RingIcon(systemName: on ? "heart.fill" : "heart") }
                ShareMenu(item: item, language: language) { RingIcon(systemName: "square.and.arrow.up") }
                if !hasDetail { Spacer() }
            }
            .padding(.top, 14)
            .overlay(alignment: .top) { Rectangle().fill(Color.lemhaCreamFixed.opacity(0.14)).frame(height: 1) }
        }
        .padding(.horizontal, 22).padding(.top, 24).padding(.bottom, 18)
        .frame(maxWidth: .infinity)
        .heroSurface()
        .sheet(isPresented: $detailOpen) { DetailSheet(item: item, language: language) }
    }
}

/// Heart toggle that also counts towards the review prompt.
struct FavoriteButton<Label: View>: View {
    let item: Item
    let language: AppLanguage
    @ViewBuilder var label: (Bool) -> Label
    @EnvironmentObject private var favorites: Favorites
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        let on = favorites.contains(item.id)
        Button {
            favorites.toggle(item.id)
            if favorites.contains(item.id), ReviewPrompt.noteFavoriteAdded(total: favorites.ids.count) { requestReview() }
        } label: { label(on) }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.t(on ? "favorites.remove" : "favorites.add", language))
    }
}

/// Share as image, as text, or (for Friday verses) as a Friday greeting.
struct ShareMenu<Label: View>: View {
    let item: Item
    let language: AppLanguage
    @ViewBuilder var label: () -> Label
    @State private var postImage: Image?
    @State private var storyImage: Image?
    @State private var fridaySheet = false

    var body: some View {
        Menu {
            if let postImage {
                ShareLink(item: postImage, preview: SharePreview(item.fullSource(language), image: postImage)) {
                    SwiftUI.Label(L10n.t("share.image", language), systemImage: "photo")
                }
            }
            if let storyImage {
                ShareLink(item: storyImage, preview: SharePreview(item.fullSource(language), image: storyImage)) {
                    SwiftUI.Label(L10n.t("share.storyImage", language), systemImage: "rectangle.portrait")
                }
            }
            ShareLink(item: item.shareText) {
                SwiftUI.Label(L10n.t("share.text", language), systemImage: "text.quote")
            }
            if item.tags.contains("friday") {
                Button { fridaySheet = true } label: {
                    SwiftUI.Label(L10n.t("friday.share", language), systemImage: "moon.stars")
                }
            }
        } label: { label() }
            .accessibilityLabel(L10n.t("share", language))
            .task(id: item.id) {
                postImage = ShareCard.render(item: item, language: language, format: .post)
                storyImage = ShareCard.render(item: item, language: language, format: .story)
            }
            .sheet(isPresented: $fridaySheet) { FridayShareSheet(item: item, language: language) }
    }
}

/// Full view of one item: forest header with the text, then tafsir or sharh and lessons.
struct DetailSheet: View {
    let item: Item
    let language: AppLanguage
    @Environment(\.dismiss) private var dismiss
    /// Shows the Arabic sharh instead of the one in the app language.
    @State private var arabicSharh = false

    private var sharh: Sharh? { SharhStore.sharh(for: item.id, arabicSharh ? .ar : language) }
    private var narrator: String? { SharhStore.sharh(for: item.id, language)?.intro }

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                header
                VStack(spacing: 14) {
                    if item.type == .verse, let tafsir = TafsirStore.text(for: item.id, language) {
                        section(title: L10n.t("tafsir", language), rtl: language.isRTL) { bodyText(tafsir, rtl: language.isRTL) }
                        credit(L10n.t("tafsir.source", language))
                    }
                    if item.type == .hadith, SharhStore.has(item.id) {
                        if language != .ar { sharhLanguagePicker }
                        if let sharh {
                            let rtl = arabicSharh || language == .ar
                            section(title: L10n.t("sharh", rtl ? .ar : language), rtl: rtl) { bodyText(sharh.explanation, rtl: rtl) }
                            if !sharh.hints.isEmpty {
                                section(title: L10n.t("lessons", rtl ? .ar : language), rtl: rtl) { lessons(sharh.hints, rtl: rtl) }
                            }
                        }
                    }
                    actions
                    if item.type == .hadith, SharhStore.has(item.id) { credit(L10n.t("sharh.source", language)) }
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 32)
        }
        .ignoresSafeArea(edges: .top)
        .background(Color.lemhaBackground)
        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
    }

    private var header: some View {
        VStack(spacing: 16) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .background(Color.lemhaCreamFixed.opacity(0.10), in: Circle())
                }
                .accessibilityLabel(L10n.t("close", language))
                Spacer()
                Eyebrow(text: L10n.t(item.type == .verse ? "kind.verse" : "kind.hadith", language), language: language)
                Spacer()
                ShareMenu(item: item, language: language) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .background(Color.lemhaCreamFixed.opacity(0.10), in: Circle())
                }
            }
            .buttonStyle(.plain)

            // Long narrations get a smaller size so the header stays readable.
            ArabicText(text: item.arabic, size: item.arabic.count > 260 ? 21 : item.arabic.count > 130 ? 24 : 28)
                .lineSpacing(item.arabic.count > 130 ? 6 : 8)
                .padding(.top, 6)

            if let narrator, language != .ar {
                Text(narrator)
                    .font(.footnote)
                    .foregroundStyle(Color.lemhaHeroMuted)
                    .multilineTextAlignment(.center)
            }

            if let translation = item.translation(language) {
                let long = translation.count > 220
                Text(translation)
                    .font(long ? .newsreader(18, weight: .medium, relativeTo: .body) : .newsreader(22, weight: .semibold, relativeTo: .title3))
                    .lineSpacing(long ? 3 : 0)
                    .multilineTextAlignment(long ? .leading : .center)
                    .frame(maxWidth: .infinity, alignment: long ? .leading : .center)
            }

            HStack(spacing: 8) {
                if let grade = item.grade?.value(language) ?? item.grade?.en { GradePill(text: grade) }
                Text(item.fullSource(language))
                    .font(.caption)
                    .foregroundStyle(Color.lemhaHeroMuted)
                    .multilineTextAlignment(.center)
            }
        }
        .foregroundStyle(Color.lemhaCreamFixed)
        .padding(.horizontal, 22)
        .padding(.top, 20)
        .padding(.bottom, 26)
        .background(Color.lemhaForest, in: UnevenRoundedRectangle(bottomLeadingRadius: 32, bottomTrailingRadius: 32, style: .continuous))
    }

    private var sharhLanguagePicker: some View {
        HStack(spacing: 4) {
            pickerButton(L10n.t("sharh", language), on: !arabicSharh) { arabicSharh = false }
            pickerButton("العربية", on: arabicSharh) { arabicSharh = true }
        }
        .padding(4)
        .background(Color.lemhaCard, in: Capsule())
    }

    private func pickerButton(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(on ? .semibold : .medium))
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(on ? Color(hex: 0x2A3A33) : .clear, in: Capsule())
                .foregroundStyle(on ? Color.lemhaInk : Color.lemhaMuted)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func section<Content: View>(title: String, rtl: Bool, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(rtl ? title : title.uppercased(with: Locale(identifier: language.rawValue)))
                .font(rtl ? .arabic(18, bold: true, relativeTo: .headline) : .caption.weight(.semibold))
                .tracking(rtl ? 0 : 1.4)
                .foregroundStyle(Color.lemhaSection)
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .plainSurface()
        .environment(\.layoutDirection, rtl ? .rightToLeft : .leftToRight)
    }

    private func bodyText(_ text: String, rtl: Bool) -> some View {
        Text(text)
            .font(rtl ? .arabic(21, relativeTo: .body) : .newsreader(17, weight: .medium))
            .lineSpacing(rtl ? 6 : 4)
            .foregroundStyle(Color.lemhaInk)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
    }

    private func lessons(_ hints: [String], rtl: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(hints.enumerated()), id: \.offset) { index, hint in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text((index + 1).formatted(.number.locale(Locale(identifier: rtl ? "ar" : "en"))))
                        .font(.newsreader(16, weight: .semibold))
                        .foregroundStyle(Color.lemhaGold)
                        .frame(width: 26, height: 26)
                        .background(Color.lemhaForest, in: Circle())
                        .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 5 }
                    Text(hint)
                        .font(rtl ? .arabic(20, relativeTo: .body) : .callout)
                        .lineSpacing(3)
                        .foregroundStyle(Color.lemhaInk)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var actions: some View {
        HStack(spacing: 8) {
            FavoriteButton(item: item, language: language) { on in
                Label(L10n.t(on ? "favorites.remove" : "favorites.add", language), systemImage: on ? "heart.fill" : "heart")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Color.lemhaForest, in: Capsule())
                    .foregroundStyle(Color.lemhaCreamFixed)
            }
            ShareMenu(item: item, language: language) {
                Label(L10n.t("share", language), systemImage: "square.and.arrow.up")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .overlay(Capsule().stroke(Color(hex: 0x33453D)))
                    .foregroundStyle(Color.lemhaInk)
            }
        }
        .padding(.top, 4)
    }

    private func credit(_ text: String) -> some View {
        Text(text)
            .font(.caption2)
            .foregroundStyle(Color.lemhaMuted)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 8)
    }
}
