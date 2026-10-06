import SwiftUI

/// A 4:5 branded image of one item, made for sharing to X, Instagram, WhatsApp and the like.
/// Uses fixed colors (not the adaptive app ones) so it looks the same in light and dark mode.
struct ShareCard: View {
    static let size = CGSize(width: 1080, height: 1350)

    let item: Item
    let language: AppLanguage
    let theme: WidgetTheme

    private var colors: ThemePalette {
        theme == .cream
            ? ThemePalette(background: Color(hex: 0xF7F3EA), ink: Color(hex: 0x1F2A24), muted: Color(hex: 0x5F6A64), accent: Color(hex: 0x2F5D50))
            : theme.palette
    }

    /// Font sizes step down with text length so long hadith still fit the 4:5 canvas.
    private func arabicSize(hasTranslation: Bool) -> CGFloat {
        let n = item.arabic.count
        let steps: [(Int, CGFloat)] = hasTranslation
            ? [(40, 76), (90, 62), (160, 50), (260, 40), (400, 32)]
            : [(40, 96), (90, 78), (160, 62), (260, 50), (400, 40)]
        return steps.first { n < $0.0 }?.1 ?? (hasTranslation ? 26 : 34)
    }

    private func translationSize(_ n: Int) -> CGFloat {
        switch n {
        case ..<90: 46
        case ..<180: 40
        case ..<300: 34
        case ..<450: 29
        default: 25
        }
    }

    var body: some View {
        let translation = item.translation(language)
        VStack(spacing: 0) {
            Spacer(minLength: 0)

            ArabicText(text: item.arabic, size: arabicSize(hasTranslation: translation != nil))
                .foregroundStyle(colors.ink)
                .lineSpacing(12)

            if let translation {
                Rectangle()
                    .fill(colors.accent.opacity(0.5))
                    .frame(width: 96, height: 3)
                    .padding(.vertical, 40)
                Text(translation)
                    .font(.system(size: translationSize(translation.count), design: .serif))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(colors.ink)
            }

            Spacer(minLength: 0)

            VStack(spacing: 10) {
                Text(item.fullSource(language))
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(colors.muted)
                if let grade = item.grade?.value(language) ?? item.grade?.en {
                    Text(grade)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(colors.accent)
                }
            }
            .multilineTextAlignment(.center)

            HStack(spacing: 16) {
                Image("Logo")
                    .resizable()
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                Text("Lemha")
                    .font(.system(size: 38, weight: .semibold, design: .serif))
                    .foregroundStyle(colors.ink)
                Text("لمحة")
                    .font(.arabic(40))
                    .foregroundStyle(colors.accent)
            }
            .padding(.top, 52)
            .environment(\.layoutDirection, .leftToRight)
        }
        .padding(.horizontal, 90)
        .padding(.vertical, 96)
        .frame(width: Self.size.width, height: Self.size.height)
        .background(colors.background)
        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
        .environment(\.colorScheme, .light)
    }

    @MainActor
    static func render(item: Item, language: AppLanguage, theme: WidgetTheme) -> Image? {
        let renderer = ImageRenderer(content: ShareCard(item: item, language: language, theme: theme))
        renderer.proposedSize = ProposedViewSize(size)
        renderer.scale = 1
        return renderer.uiImage.map { Image(uiImage: $0) }
    }
}
