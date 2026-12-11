import SwiftUI

/// Size of a shared picture: a 4:5 post or a 9:16 story.
enum ShareFormat: CaseIterable, Identifiable {
    case post, story

    var id: Self { self }

    var size: CGSize {
        switch self {
        case .post: CGSize(width: 1080, height: 1350)
        case .story: CGSize(width: 1080, height: 1920)
        }
    }

    /// Width of the canvas drawing ("Paylaşım kartları"), whose height is 540 for both formats.
    /// Everything is laid out in those units and scaled up.
    var designWidth: CGFloat { self == .post ? 432 : 304 }
    var scale: CGFloat { size.width / designWidth }
}

/// Fixed colors of the share cards (not the adaptive app ones), so a card looks the same everywhere.
enum ShareLook {
    case verse, hadith, friday

    var palette: ThemePalette {
        switch self {
        case .verse: ThemePalette(background: Color(hex: 0x123328), ink: Color(hex: 0xF4EEDF), muted: Color(hex: 0xB9C4BC), accent: Color(hex: 0xE3B35C))
        case .hadith: ThemePalette(background: Color(hex: 0xF4EEDF), ink: Color(hex: 0x2A231A), muted: Color(hex: 0x6E5F4B), accent: Color(hex: 0x8A5A2B))
        case .friday: ThemePalette(background: Color(hex: 0x0F1A2E), ink: Color(hex: 0xF1ECE2), muted: Color(hex: 0xA9B3C6), accent: Color(hex: 0xD4AF6A))
        }
    }
}

/// Background art of a share card, drawn in design units (width 432 or 304, height 540).
struct ShareArt: View {
    let look: ShareLook
    let format: ShareFormat

    var body: some View {
        let p = look.palette
        Canvas { context, size in
            let s = format.scale
            context.scaleBy(x: s, y: s)
            let w = format.designWidth, h: CGFloat = 540
            switch look {
            case .verse:
                // Fish-scale lattice, then the arch filled with the ground so the text sits on a plain field.
                context.stroke(Self.scales(width: w, height: h, radius: 17), with: .color(p.accent.opacity(0.12)), lineWidth: 0.8)
                context.fill(Self.arch(width: w, top: 48.6, shoulder: 167.4, inset: 30, bottom: 510, closed: true), with: .color(p.background))
                context.stroke(Self.arch(width: w, top: 54, shoulder: 172.8, inset: 30, bottom: 510), with: .color(p.accent.opacity(0.75)), lineWidth: 1.4)
                Self.finial(&context, width: w, color: p.accent)
            case .hadith:
                var border = Path()
                for x in stride(from: 0.0, to: w, by: 16) {
                    for y in stride(from: 0.0, to: h, by: 16) { border.addPath(Self.diamond(CGPoint(x: x + 8, y: y + 8), 7)) }
                }
                context.fill(border, with: .color(p.accent.opacity(0.45)))
                context.fill(Path(CGRect(x: 16, y: 16, width: w - 32, height: h - 32)), with: .color(p.background))
                context.stroke(Path(CGRect(x: 21, y: 21, width: w - 42, height: h - 42)), with: .color(p.accent.opacity(0.6)), lineWidth: 1)
                context.stroke(Path(CGRect(x: 25, y: 25, width: w - 50, height: h - 50)), with: .color(p.accent.opacity(0.3)), lineWidth: 1)
                for (fx, fy) in [(false, false), (true, false), (false, true), (true, true)] {
                    var corner = context
                    corner.translateBy(x: fx ? w : 0, y: fy ? h : 0)
                    corner.scaleBy(x: fx ? -1 : 1, y: fy ? -1 : 1)
                    var lines = Path()
                    lines.move(to: CGPoint(x: 28, y: 41)); lines.addLine(to: CGPoint(x: 28, y: 28)); lines.addLine(to: CGPoint(x: 41, y: 28))
                    lines.move(to: CGPoint(x: 15, y: 37)); lines.addLine(to: CGPoint(x: 15, y: 15)); lines.addLine(to: CGPoint(x: 37, y: 15))
                    corner.stroke(lines, with: .color(p.accent.opacity(0.9)), lineWidth: 1)
                    corner.fill(Self.diamond(CGPoint(x: 7, y: 7), 4), with: .color(p.accent.opacity(0.9)))
                }
            case .friday:
                let tulip = OrnamentLayer.tulip.applying(CGAffineTransform(translationX: w / 2, y: 302.4).scaledBy(x: 388.8, y: 388.8))
                context.stroke(tulip, with: .color(p.accent.opacity(0.1)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                context.stroke(Self.arch(width: w, top: 54, shoulder: 172.8, inset: 30, bottom: 510), with: .color(p.accent.opacity(0.6)), lineWidth: 1.3)
                context.stroke(Self.arch(width: w, top: 54, shoulder: 172.8, inset: 40, bottom: 500), with: .color(p.accent.opacity(0.25)), lineWidth: 1)
                Self.finial(&context, width: w, color: p.accent)
            }
        }
        .frame(width: format.size.width, height: format.size.height)
        .background(p.background)
    }

    private static func diamond(_ c: CGPoint, _ r: CGFloat) -> Path {
        Path { p in
            p.move(to: CGPoint(x: c.x, y: c.y - r)); p.addLine(to: CGPoint(x: c.x + r, y: c.y))
            p.addLine(to: CGPoint(x: c.x, y: c.y + r)); p.addLine(to: CGPoint(x: c.x - r, y: c.y)); p.closeSubpath()
        }
    }

    private static func scales(width: CGFloat, height: CGFloat, radius r: CGFloat) -> Path {
        Path { p in
            for (row, y) in stride(from: 0.0, through: height + r, by: r).enumerated() {
                let shift: CGFloat = row % 2 == 0 ? 0 : r
                for x in stride(from: -2 * r + shift, through: width + 2 * r, by: 2 * r) {
                    p.move(to: CGPoint(x: x - r, y: y))
                    p.addRelativeArc(center: CGPoint(x: x, y: y), radius: r, startAngle: .degrees(180), delta: .degrees(180))
                }
            }
        }
    }

    /// The mihrab arch of the canvas: sides at `inset`, apex at `top` in the middle.
    private static func arch(width w: CGFloat, top: CGFloat, shoulder: CGFloat, inset: CGFloat, bottom: CGFloat, closed: Bool = false) -> Path {
        let cx = w / 2, pull = (cx - 30) * 0.6
        return Path { p in
            p.move(to: CGPoint(x: inset, y: bottom))
            p.addLine(to: CGPoint(x: inset, y: shoulder))
            p.addCurve(to: CGPoint(x: cx, y: top), control1: CGPoint(x: inset, y: shoulder - 53.5), control2: CGPoint(x: cx - pull, y: top + 41.6))
            p.addCurve(to: CGPoint(x: w - inset, y: shoulder), control1: CGPoint(x: cx + pull, y: top + 41.6), control2: CGPoint(x: w - inset, y: shoulder - 53.5))
            p.addLine(to: CGPoint(x: w - inset, y: bottom))
            if closed { p.closeSubpath() }
        }
    }

    private static func finial(_ context: inout GraphicsContext, width w: CGFloat, color: Color) {
        var stem = Path()
        stem.move(to: CGPoint(x: w / 2, y: 39)); stem.addLine(to: CGPoint(x: w / 2, y: 54))
        context.stroke(stem, with: .color(color), lineWidth: 1.2)
        context.fill(Path(ellipseIn: CGRect(x: w / 2 - 5, y: 29, width: 10, height: 10)), with: .color(color))
    }
}

/// Small "LEMHA" mark at the bottom of every card.
private struct ShareMark: View {
    let color: Color
    let s: CGFloat

    var body: some View {
        Text("LEMHA")
            .font(.custom("Newsreader", size: 13 * s).weight(.medium))
            .tracking(3 * s)
            .foregroundStyle(color.opacity(0.75))
    }
}

/// One verse or hadith as a picture: a verse on the emerald arch, a hadith on the cream illuminated page.
struct ShareCard: View {
    let item: Item
    let language: AppLanguage
    var format: ShareFormat = .post

    private var look: ShareLook { item.type == .verse ? .verse : .hadith }

    /// Sizes in design units, stepping down with length; text still shrinks to fit as a last resort.
    private var arabicSize: CGFloat {
        switch item.arabic.count {
        case ..<60: 28
        case ..<120: 25
        case ..<200: 21
        case ..<320: 17
        default: 14
        }
    }

    private func translationSize(_ n: Int) -> CGFloat {
        switch n {
        case ..<80: item.type == .hadith ? 22 : 19
        case ..<160: 18
        case ..<260: 15.5
        case ..<400: 13.5
        default: 11.5
        }
    }

    var body: some View {
        let s = format.scale
        let p = look.palette
        let translation = item.translation(language)
        ZStack {
            ShareArt(look: look, format: format)
            VStack(spacing: 16 * s) {
                HStack(spacing: 10 * s) {
                    Text(L10n.t(item.type == .verse ? "kind.verse" : "kind.hadith", language).uppercased(with: Locale(identifier: language.rawValue)))
                        .font(.system(size: 11 * s, weight: .semibold))
                        .tracking(2 * s)
                        .foregroundStyle(p.accent)
                    if let grade = item.grade?.value(language) ?? item.grade?.en {
                        Text(grade)
                            .font(.system(size: 11 * s, weight: .semibold))
                            .padding(.horizontal, 9 * s).padding(.vertical, 2 * s)
                            .background(p.accent, in: Capsule())
                            .foregroundStyle(p.background)
                    }
                }
                Text(item.arabic)
                    .font(.arabic(arabicSize * s))
                    .lineSpacing(arabicSize * s * 0.5)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(p.ink)
                if let translation, language != .ar {
                    Text(translation)
                        .font(.custom("Newsreader", size: translationSize(translation.count) * s).weight(.medium))
                        .lineSpacing(4 * s)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                        .foregroundStyle(p.ink)
                }
                HStack(spacing: 10 * s) {
                    Rectangle().fill(p.accent).frame(width: 26 * s, height: max(1, s * 0.6))
                    Text(item.fullSource(language))
                        .font(.system(size: 12 * s))
                        .foregroundStyle(p.muted)
                        .multilineTextAlignment(.center)
                    Rectangle().fill(p.accent).frame(width: 26 * s, height: max(1, s * 0.6))
                }
            }
            .padding(.horizontal, (look == .verse ? 52 : 44) * s)
            // The verse sits inside the arch; the hadith is centered on the page.
            .padding(.top, look == .verse ? (format == .post ? 140 : 158) * s : 60 * s)
            .padding(.bottom, 70 * s)
            .frame(width: format.size.width, height: format.size.height, alignment: look == .verse ? .top : .center)

            ShareMark(color: p.accent, s: s)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, (look == .hadith ? 44 : 26) * s)
        }
        .frame(width: format.size.width, height: format.size.height)
        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
        .environment(\.colorScheme, .light)
    }

    @MainActor
    static func render(item: Item, language: AppLanguage, format: ShareFormat) -> Image? {
        let renderer = ImageRenderer(content: ShareCard(item: item, language: language, format: format))
        renderer.proposedSize = ProposedViewSize(format.size)
        renderer.scale = 1
        return renderer.uiImage.map { Image(uiImage: $0) }
    }
}
