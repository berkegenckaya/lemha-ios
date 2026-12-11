import SwiftUI

/// Widget ornament, picked separately from the color: every color works with every ornament.
/// Only `.sade` is free. Drawn as vector paths (canvas "Renk ve süsleme ayrı seçilir"), so they add no assets.
enum WidgetOrnament: String, CaseIterable, Identifiable {
    case sade, pul, kemer, kose, tezhip, lale

    var id: String { rawValue }
    var isPremium: Bool { self != .sade }

    func label(_ language: AppLanguage) -> String { L10n.t("ornament.\(rawValue)", language) }

    /// Extra room the content needs inside the ornament. Only the arch takes room (its apex); the other
    /// ornaments sit within the widget's own margins, so text that fits keeps fitting.
    var contentInsets: EdgeInsets {
        switch self {
        case .kemer: EdgeInsets(top: 14, leading: 0, bottom: 0, trailing: 0)
        case .kose: EdgeInsets(top: 2, leading: 6, bottom: 2, trailing: 6)
        default: EdgeInsets()
        }
    }

    /// The arch centers the caption under its apex.
    var centersCaption: Bool { self == .kemer }
}

/// What kind of text the widget rotates. Premium, except `.mix`.
enum ContentKind: String, CaseIterable, Identifiable {
    case mix, verses, hadiths, seerah, dhikr

    var id: String { rawValue }
    var isPremium: Bool { self != .mix }

    func matches(_ item: Item) -> Bool {
        switch self {
        case .mix: true
        case .verses: item.type == .verse
        case .hadiths: item.type == .hadith
        case .seerah: item.tags.contains("seerah")
        case .dhikr: item.tags.contains("dhikr")
        }
    }

    func label(_ language: AppLanguage) -> String { L10n.t("kind.\(rawValue)", language) }
    func detail(_ language: AppLanguage) -> String { L10n.t("kind.\(rawValue).sub", language) }
}

/// The ornament drawn over the widget background, in the theme's accent color.
struct OrnamentLayer: View {
    let ornament: WidgetOrnament
    let palette: ThemePalette

    var body: some View {
        Canvas { context, size in
            let accent = palette.accent
            switch ornament {
            case .sade:
                break
            case .pul:
                context.stroke(Self.scales(in: size), with: .color(accent.opacity(0.13)), lineWidth: 0.8)
                context.stroke(Path(roundedRect: CGRect(origin: .zero, size: size).insetBy(dx: 7, dy: 7), cornerRadius: 15),
                               with: .color(accent.opacity(0.45)), lineWidth: 1)
            case .kemer:
                let (arch, finial) = Self.arch(in: size)
                context.stroke(arch, with: .color(accent.opacity(0.6)), lineWidth: 1.2)
                context.stroke(finial, with: .color(accent), lineWidth: 1.2)
                context.fill(Path(ellipseIn: CGRect(x: size.width / 2 - 3.2, y: 4.8 - 3.2, width: 6.4, height: 6.4)), with: .color(accent))
            case .kose:
                for (fx, fy) in [(false, false), (true, false), (false, true), (true, true)] {
                    var corner = context
                    corner.translateBy(x: fx ? size.width : 0, y: fy ? size.height : 0)
                    corner.scaleBy(x: fx ? -1 : 1, y: fy ? -1 : 1)
                    var lines = Path()
                    lines.move(to: CGPoint(x: 7, y: 33)); lines.addLine(to: CGPoint(x: 7, y: 7)); lines.addLine(to: CGPoint(x: 33, y: 7))
                    lines.move(to: CGPoint(x: 14, y: 29.5)); lines.addLine(to: CGPoint(x: 14, y: 14)); lines.addLine(to: CGPoint(x: 29.5, y: 14))
                    corner.stroke(lines, with: .color(accent.opacity(0.85)), lineWidth: 1)
                    corner.fill(Self.diamond(center: CGPoint(x: 7, y: 7), radius: 4), with: .color(accent.opacity(0.85)))
                }
                context.stroke(Path(roundedRect: CGRect(origin: .zero, size: size).insetBy(dx: 4, dy: 4), cornerRadius: 18),
                               with: .color(accent.opacity(0.25)), lineWidth: 1)
            case .tezhip:
                var border = Path()
                for x in stride(from: 0.0, to: size.width, by: 10) {
                    for y in stride(from: 0.0, to: size.height, by: 10) {
                        border.addPath(Self.diamond(center: CGPoint(x: x + 5, y: y + 5), radius: 4))
                    }
                }
                context.fill(border, with: .color(accent.opacity(0.42)))
                let field = CGRect(origin: .zero, size: size).insetBy(dx: 9, dy: 9)
                context.fill(Path(roundedRect: field, cornerRadius: 12), with: .color(palette.background))
                context.stroke(Path(roundedRect: field.insetBy(dx: 3, dy: 3), cornerRadius: 10), with: .color(accent.opacity(0.55)), lineWidth: 1)
            case .lale:
                // One large outline tulip on the trailing side, faint enough to sit behind text.
                let scale = size.height * 1.05
                let transform = CGAffineTransform(translationX: size.width - size.height * 0.34, y: size.height * 0.52).scaledBy(x: scale, y: scale)
                context.stroke(Self.tulip.applying(transform), with: .color(accent.opacity(0.22)),
                               style: StrokeStyle(lineWidth: 1.3, lineCap: .round, lineJoin: .round))
                context.stroke(Path(roundedRect: CGRect(origin: .zero, size: size).insetBy(dx: 7, dy: 7), cornerRadius: 15),
                               with: .color(accent.opacity(0.18)), lineWidth: 1)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static func diamond(center c: CGPoint, radius r: CGFloat) -> Path {
        Path { p in
            p.move(to: CGPoint(x: c.x, y: c.y - r)); p.addLine(to: CGPoint(x: c.x + r, y: c.y))
            p.addLine(to: CGPoint(x: c.x, y: c.y + r)); p.addLine(to: CGPoint(x: c.x - r, y: c.y)); p.closeSubpath()
        }
    }

    /// Fish-scale pattern: rows of upward half circles, radius 12, offset by half a step on alternate rows.
    private static func scales(in size: CGSize) -> Path {
        Path { p in
            for (row, y) in stride(from: 0.0, through: size.height + 12, by: 12).enumerated() {
                let shift: CGFloat = row % 2 == 0 ? 0 : 12
                for x in stride(from: -24.0 + shift, through: size.width + 24, by: 24) {
                    let center = CGPoint(x: x, y: y)
                    p.move(to: CGPoint(x: x - 12, y: y))
                    p.addRelativeArc(center: center, radius: 12, startAngle: .degrees(180), delta: .degrees(180))
                }
            }
        }
    }

    /// Pointed arch along the widget's edges, with an alem finial at the apex.
    private static func arch(in size: CGSize) -> (Path, Path) {
        let w = size.width, h = size.height, cx = w / 2
        let shoulder = h * 0.428, apex: CGFloat = 17
        let pull = (cx - 9) * 0.6
        let arch = Path { p in
            p.move(to: CGPoint(x: 9, y: h - 9))
            p.addLine(to: CGPoint(x: 9, y: shoulder))
            p.addCurve(to: CGPoint(x: cx, y: apex), control1: CGPoint(x: 9, y: h * 0.284), control2: CGPoint(x: cx - pull, y: h * 0.22))
            p.addCurve(to: CGPoint(x: w - 9, y: shoulder), control1: CGPoint(x: cx + pull, y: h * 0.22), control2: CGPoint(x: w - 9, y: h * 0.284))
            p.addLine(to: CGPoint(x: w - 9, y: h - 9))
        }
        let finial = Path { p in
            p.move(to: CGPoint(x: cx, y: 8)); p.addLine(to: CGPoint(x: cx, y: apex))
        }
        return (arch, finial)
    }

    /// Tulip outline in unit coordinates (centered at 0, about one unit tall): three petals, stem, two leaves.
    private static let tulip: Path = Path { p in
        p.move(to: CGPoint(x: 0, y: -0.5))
        p.addCurve(to: CGPoint(x: 0, y: 0.12), control1: CGPoint(x: 0.13, y: -0.36), control2: CGPoint(x: 0.15, y: -0.08))
        p.addCurve(to: CGPoint(x: 0, y: -0.5), control1: CGPoint(x: -0.15, y: -0.08), control2: CGPoint(x: -0.13, y: -0.36))
        p.closeSubpath()
        p.move(to: CGPoint(x: 0, y: 0.12))
        p.addCurve(to: CGPoint(x: -0.31, y: -0.4), control1: CGPoint(x: -0.1, y: -0.02), control2: CGPoint(x: -0.3, y: -0.1))
        p.addCurve(to: CGPoint(x: 0, y: 0.12), control1: CGPoint(x: -0.2, y: -0.26), control2: CGPoint(x: -0.06, y: -0.18))
        p.closeSubpath()
        p.move(to: CGPoint(x: 0, y: 0.12))
        p.addCurve(to: CGPoint(x: 0.31, y: -0.4), control1: CGPoint(x: 0.1, y: -0.02), control2: CGPoint(x: 0.3, y: -0.1))
        p.addCurve(to: CGPoint(x: 0, y: 0.12), control1: CGPoint(x: 0.2, y: -0.26), control2: CGPoint(x: 0.06, y: -0.18))
        p.closeSubpath()
        p.move(to: CGPoint(x: 0, y: 0.12)); p.addLine(to: CGPoint(x: 0, y: 0.5))
        p.move(to: CGPoint(x: 0, y: 0.42))
        p.addCurve(to: CGPoint(x: -0.26, y: 0.3), control1: CGPoint(x: -0.08, y: 0.3), control2: CGPoint(x: -0.2, y: 0.26))
        p.move(to: CGPoint(x: 0, y: 0.36))
        p.addCurve(to: CGPoint(x: 0.26, y: 0.24), control1: CGPoint(x: 0.08, y: 0.24), control2: CGPoint(x: 0.2, y: 0.2))
    }
}

/// Widget background: the theme color with the ornament over it. Shared by the widget and the editor preview.
struct WidgetBackground: View {
    let look: WidgetLook

    var body: some View {
        ZStack {
            look.palette.background
            OrnamentLayer(ornament: look.ornament, palette: look.palette)
        }
    }
}
