import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
                           green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }

    // App palette (dark green design, Dec 2026). The app always runs in dark mode.
    static let lemhaBackground = Color(hex: 0x0D1512)
    static let lemhaCard = Color(hex: 0x15201B)
    static let lemhaCardBorder = Color(hex: 0x22302A)
    static let lemhaInk = Color(hex: 0xECE8DE)
    static let lemhaMuted = Color(hex: 0x8E9A93)
    static let lemhaAccent = Color(hex: 0xE3B35C)
    static let lemhaSection = Color(hex: 0xD9A86A)
    static let lemhaForest = Color(hex: 0x1A3A2F)
    static let lemhaCreamFixed = Color(hex: 0xF4EEDF)
    static let lemhaHeroMuted = Color(hex: 0xB9C4BC)
    static let lemhaGold = Color(hex: 0xE3B35C)
    static let lemhaOnGold = Color(hex: 0x10201A)

    // The cream widget and share-card theme keeps its own light/dark colors.
    static let creamBackground = dynamic(light: 0xF7F3EA, dark: 0x101512)
    static let creamInk = dynamic(light: 0x1F2A24, dark: 0xECE7DB)
    static let creamMuted = dynamic(light: 0x5F6A64, dark: 0x9AA39D)
    static let creamAccent = dynamic(light: 0x2F5D50, dark: 0x7FB8A4)
}

/// Colors for one widget theme.
struct ThemePalette {
    let background: Color
    let ink: Color
    let muted: Color
    let accent: Color
}

extension WidgetTheme {
    var palette: ThemePalette {
        switch self {
        case .cream: ThemePalette(background: .creamBackground, ink: .creamInk, muted: .creamMuted, accent: .creamAccent)
        // Zümrüt (stored as "night").
        case .night: ThemePalette(background: Color(hex: 0x123328), ink: Color(hex: 0xF4EEDF), muted: Color(hex: 0xB9C4BC), accent: Color(hex: 0xE3B35C))
        case .sand: ThemePalette(background: Color(hex: 0xF1E7D3), ink: Color(hex: 0x3A2E1F), muted: Color(hex: 0x6E5F4B), accent: Color(hex: 0x8A5A2B))
        case .ink: ThemePalette(background: Color(hex: 0x0E0E0E), ink: Color(hex: 0xF2F2F2), muted: Color(hex: 0x9A9A9A), accent: Color(hex: 0xC9A96E))
        case .navy: ThemePalette(background: Color(hex: 0x0F1A2E), ink: Color(hex: 0xF1ECE2), muted: Color(hex: 0xA9B3C6), accent: Color(hex: 0xD4AF6A))
        case .jumuah: ThemePalette(background: Color(hex: 0x16382E), ink: Color(hex: 0xF7F0DC), muted: Color(hex: 0xB5C7B9), accent: Color(hex: 0xE8C170))
        case .rose: ThemePalette(background: Color(hex: 0xF4E6E4), ink: Color(hex: 0x3B2326), muted: Color(hex: 0x7A6466), accent: Color(hex: 0x9B4D57))
        }
    }
}

extension Font {
    /// Amiri (bundled, OFL) for Quranic and hadith Arabic.
    static func arabic(_ size: CGFloat, bold: Bool = false, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(bold ? "Amiri-Bold" : "Amiri-Regular", size: size, relativeTo: style)
    }

    static func serif(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .serif).weight(weight)
    }

    /// Newsreader (bundled, OFL, variable weight and optical size) for headings and translations in the app.
    static func newsreader(_ size: CGFloat, weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("Newsreader", size: size, relativeTo: style).weight(weight)
    }
}

struct ArabicText: View {
    let text: String
    var size: CGFloat = 26
    var bold = false
    var lineLimit: Int? = nil
    var alignment: TextAlignment = .center

    var body: some View {
        Text(text)
            .font(.arabic(size, bold: bold))
            .lineLimit(lineLimit)
            .minimumScaleFactor(0.6)
            .multilineTextAlignment(alignment)
            .environment(\.layoutDirection, .rightToLeft)
            .frame(maxWidth: .infinity, alignment: alignment == .center ? .center : .trailing)
    }
}
