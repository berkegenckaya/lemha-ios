import SwiftUI

/// Home Screen widget text size, picked in the app's widget editor.
enum TextSize: String, CaseIterable, Identifiable {
    case small, medium, large

    var id: String { rawValue }

    var scale: CGFloat {
        switch self {
        case .small: 0.88
        case .medium: 1
        case .large: 1.14
        }
    }

    func label(_ language: AppLanguage) -> String { L10n.t("size.\(rawValue)", language) }
}

extension Shared {
    static var textSize: TextSize {
        TextSize(rawValue: defaults.string(forKey: Key.textSize) ?? "") ?? .medium
    }
}

enum LockFit {
    /// The lock-screen rectangle is a fixed ~170×76 pt: three lines of 14 pt text (about 21 characters each)
    /// plus the source line.
    static func rule(_ language: AppLanguage) -> (length: (Item) -> Int, limit: Int) {
        language == .ar ? ({ $0.arabic.count }, 45) : ({ $0.display(language).count }, 64)
    }

    /// Verses always keep their Arabic line; a hadith keeps it only when both lines fit.
    static func mediumShowsArabic(_ item: Item, _ language: AppLanguage) -> Bool {
        item.type == .verse || max(item.display(language).count, item.arabic.count) <= 95
    }

    /// The medium Home Screen widget holds about twice as much, less when the Arabic line is shown too.
    static func mediumRule(_ language: AppLanguage, withArabic: Bool) -> (length: (Item) -> Int, limit: Int) {
        if language == .ar { return ({ $0.arabic.count }, 110) }
        if withArabic {
            // A hadith whose Arabic is too long shows its translation alone, which takes up to 140 characters.
            return ({ item in
                mediumShowsArabic(item, language) ? max(item.display(language).count, item.arabic.count)
                    : Int((Double(item.display(language).count) * 95 / 140).rounded(.up))
            }, 95)
        }
        return ({ $0.display(language).count }, 140)
    }
}

/// Everything a widget layout needs, shared by the widget and the app's live preview.
struct WidgetLook {
    /// For the medium widget. The small and lock-screen widgets use the shorter `lockItem`.
    var item: Item
    var lockItem: Item
    var caption: String
    var language: AppLanguage
    var theme: WidgetTheme
    var ornament: WidgetOrnament = .sade
    var homeArabic: Bool
    var textSize: TextSize

    var palette: ThemePalette { theme.palette }
    var arabicOnly: Bool { language == .ar }

    /// The theme home widgets actually draw with: the Friday look replaces the pick on Fridays when it is on.
    /// The in-app editor uses this too, so its preview matches the home screen.
    static func effectiveTheme(_ selected: WidgetTheme, at date: Date, fridayThemeOn: Bool) -> WidgetTheme {
        fridayThemeOn && ContextEngine.isFriday(date) ? .jumuah : selected
    }

    /// On Fridays the Friday look brings its own ornament, the arch.
    static func effectiveOrnament(_ selected: WidgetOrnament, theme: WidgetTheme) -> WidgetOrnament {
        theme == .jumuah ? .kemer : selected
    }

    static func make(at date: Date) -> WidgetLook {
        let theme = effectiveTheme(Shared.activeTheme, at: date, fridayThemeOn: Shared.fridayThemeOn)
        return make(at: date, language: Shared.language, need: Shared.activeNeed, theme: theme,
                    ornament: effectiveOrnament(Shared.activeOrnament, theme: theme), kind: Shared.activeContentKind,
                    homeArabic: Shared.homeScreenShowsArabic, textSize: Shared.textSize)
    }

    static func make(at date: Date, language: AppLanguage, need: Need?, theme: WidgetTheme, ornament: WidgetOrnament = .sade,
                     kind: ContentKind = .mix, homeArabic: Bool, textSize: TextSize) -> WidgetLook {
        let item = ContextEngine.item(at: date, need: need, kind: kind, maxLength: LockFit.mediumRule(language, withArabic: homeArabic))
        let lockItem = ContextEngine.item(at: date, need: need, kind: kind, maxLength: LockFit.rule(language))
        return WidgetLook(item: item, lockItem: lockItem,
                          caption: ContextEngine.caption(at: date, item: item, need: need, language: language),
                          language: language, theme: theme, ornament: ornament, homeArabic: homeArabic, textSize: textSize)
    }
}

// MARK: Lock Screen

struct LockRectangularLayout: View {
    let look: WidgetLook

    var body: some View {
        let item = look.lockItem
        let language = look.language
        VStack(alignment: .leading, spacing: 1) {
            if look.arabicOnly {
                ArabicText(text: item.arabic, size: 17, bold: true, lineLimit: 2, alignment: .leading)
            } else {
                Text(item.display(language))
                    .font(.system(size: 14, weight: .medium, design: .serif))
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            Text(item.shortSource(language).uppercased(with: Locale(identifier: language.rawValue)))
                .font(.system(size: 9, weight: .semibold))
                .tracking(language == .ar ? 0 : 0.8)
                .lineLimit(1)
                .opacity(0.7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: Home Screen

private struct CaptionLabel: View {
    let look: WidgetLook

    var body: some View {
        Text(look.caption.uppercased(with: Locale(identifier: look.language.rawValue)))
            .font(.system(size: 9, weight: .semibold))
            .tracking(look.language == .ar ? 0 : 1.2)
            .foregroundStyle(look.palette.accent)
            .lineLimit(1)
    }
}

private struct SourceLabel: View {
    let look: WidgetLook
    var item: Item? = nil

    var body: some View {
        Text((item ?? look.item).shortSource(look.language))
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(look.palette.muted)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }
}

struct HomeSmallLayout: View {
    let look: WidgetLook

    var body: some View {
        let item = look.lockItem
        let s = look.textSize.scale
        // The arch takes the top of the small widget, so the translation gets the room the Arabic line had.
        let withArabic = look.homeArabic && !look.arabicOnly && item.arabic.count <= 60 && look.ornament != .kemer
        VStack(alignment: .leading, spacing: 6) {
            CaptionLabel(look: look)
                .frame(maxWidth: .infinity, alignment: look.ornament.centersCaption ? .center : .leading)
            Spacer(minLength: 0)
            if look.arabicOnly {
                ArabicText(text: item.arabic, size: 19 * s, lineLimit: 4, alignment: .leading)
            } else {
                if withArabic {
                    ArabicText(text: item.arabic, size: 16 * s, lineLimit: 2, alignment: .leading)
                }
                Text(item.display(look.language))
                    .font(.system(size: (withArabic ? 13 : 16) * s, design: .serif))
                    .lineLimit(withArabic ? 3 : 6)
                    .minimumScaleFactor(0.65)
            }
            Spacer(minLength: 0)
            Rectangle().fill(look.palette.accent).frame(width: 16, height: 1.5)
            SourceLabel(look: look, item: item)
        }
        .foregroundStyle(look.palette.ink)
        .padding(look.ornament.contentInsets)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

struct HomeMediumLayout: View {
    let look: WidgetLook

    var body: some View {
        let item = look.item
        let s = look.textSize.scale
        let withArabic = look.arabicOnly || (look.homeArabic && LockFit.mediumShowsArabic(item, look.language))
        VStack(spacing: 6) {
            if look.ornament.centersCaption {
                CaptionLabel(look: look)
            } else {
                HStack {
                    CaptionLabel(look: look)
                    Spacer()
                    Text("ل").font(.arabic(14, bold: true)).foregroundStyle(look.palette.accent)
                }
            }
            Spacer(minLength: 0)
            if withArabic {
                ArabicText(text: item.arabic, size: (look.arabicOnly ? 24 : 20) * s, lineLimit: look.arabicOnly ? 3 : 2)
            }
            if !look.arabicOnly {
                Text(item.display(look.language))
                    .font(.system(size: (withArabic ? 13 : 17) * s, design: .serif))
                    .lineLimit(withArabic ? 3 : 4)
                    .minimumScaleFactor(0.7)
                    .multilineTextAlignment(.center)
            }
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                Rectangle().fill(look.palette.accent).frame(width: 14, height: 1.5)
                SourceLabel(look: look)
                Rectangle().fill(look.palette.accent).frame(width: 14, height: 1.5)
            }
        }
        .foregroundStyle(look.palette.ink)
        .padding(look.ornament.contentInsets)
    }
}
