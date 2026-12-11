import SwiftUI

// Building blocks of the dark green design (Claude Design canvas "Lemha yeni tasarım").

/// Small uppercase label in gold, e.g. "AKŞAM · HADİS".
struct Eyebrow: View {
    let text: String
    let language: AppLanguage
    var color: Color = .lemhaAccent

    var body: some View {
        Text(language == .ar ? text : text.uppercased(with: Locale(identifier: language.rawValue)))
            .font(language == .ar ? .arabic(15, bold: true, relativeTo: .caption) : .caption2.weight(.semibold))
            .tracking(language == .ar ? 0 : 1.6)
            .foregroundStyle(color)
    }
}

/// Gold capsule with the hadith grade.
struct GradePill: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 9).padding(.vertical, 3)
            .background(Color.lemhaGold, in: Capsule())
            .foregroundStyle(Color.lemhaOnGold)
    }
}

/// Source line between two short gold rules.
struct SourceLine: View {
    let text: String

    var body: some View {
        HStack(spacing: 10) {
            Rectangle().fill(Color.lemhaGold).frame(width: 24, height: 1)
            Text(text)
                .font(.caption)
                .foregroundStyle(Color.lemhaHeroMuted)
                .multilineTextAlignment(.center)
            Rectangle().fill(Color.lemhaGold).frame(width: 24, height: 1)
        }
        .accessibilityElement(children: .combine)
    }
}

/// 44 pt round icon button with a hairline ring, used on the forest card.
struct RingIcon: View {
    let systemName: String

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 17, weight: .medium))
            .frame(width: 44, height: 44)
            .overlay(Circle().stroke(Color.lemhaCreamFixed.opacity(0.25)))
            .foregroundStyle(Color.lemhaCreamFixed)
            .contentShape(Circle())
    }
}

/// The highlighted forest-green card with a thin gold edge.
struct HeroSurface: ViewModifier {
    var radius: CGFloat = 28

    func body(content: Content) -> some View {
        content
            .background(Color.lemhaForest, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(Color.lemhaGold.opacity(0.28)))
    }
}

/// The plain dark card used for lists and secondary blocks.
struct PlainSurface: ViewModifier {
    var radius: CGFloat = 22

    func body(content: Content) -> some View {
        content
            .background(Color.lemhaCard, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(Color.lemhaCardBorder))
    }
}

extension View {
    func heroSurface(radius: CGFloat = 28) -> some View { modifier(HeroSurface(radius: radius)) }
    func plainSurface(radius: CGFloat = 22) -> some View { modifier(PlainSurface(radius: radius)) }
}

/// Large screen title in Newsreader with an optional small line above it.
struct ScreenTitle: View {
    let title: String
    var overline: String? = nil
    var trailing: String? = nil
    let language: AppLanguage

    var body: some View {
        HStack(alignment: .lastTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                if let overline {
                    Text(overline.uppercased(with: Locale(identifier: language.rawValue)))
                        .font(.caption.weight(.medium))
                        .tracking(language == .ar ? 0 : 1.4)
                        .foregroundStyle(Color.lemhaMuted)
                }
                Text(title)
                    .font(language == .ar ? .arabic(34, bold: true, relativeTo: .largeTitle) : .newsreader(36, weight: .semibold, relativeTo: .largeTitle))
                    .foregroundStyle(Color.lemhaInk)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 8)
            if let trailing {
                Text(trailing)
                    .font(.arabic(15))
                    .foregroundStyle(Color.lemhaMuted)
            }
        }
        .padding(.horizontal, 24)
    }
}

/// Today's date line and the Hijri date in Arabic.
enum DateLine {
    static func gregorian(_ date: Date, _ language: AppLanguage) -> String {
        let locale = Locale(identifier: language.rawValue)
        let day = date.formatted(.dateTime.weekday(.wide).locale(locale))
        let dayMonth = date.formatted(.dateTime.day().month(.wide).locale(locale))
        return "\(day) · \(dayMonth)"
    }

    static func hijri(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = Locale(identifier: "ar@numbers=arab")
        f.setLocalizedDateFormatFromTemplate("dMMMMy")
        return f.string(from: date)
    }
}
