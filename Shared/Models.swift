import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case tr, en, ar

    var id: String { rawValue }

    var label: String {
        switch self {
        case .tr: "Türkçe"
        case .en: "English"
        case .ar: "العربية"
        }
    }

    var isRTL: Bool { self == .ar }

    /// The first of the device's preferred languages that Lemha speaks. Reads the user's own list rather than
    /// `Locale.current`, which in an extension falls back to the development language when the bundle
    /// lists no matching localization.
    static var system: AppLanguage {
        for code in Locale.preferredLanguages {
            switch Locale(identifier: code).language.languageCode?.identifier {
            case "tr": return .tr
            case "ar": return .ar
            case "en": return .en
            default: continue
            }
        }
        return .en
    }
}

/// What the user is going through right now. Premium: narrows the pool to matching items.
enum Need: String, CaseIterable, Identifiable {
    case patience, gratitude, hope, anxiety, forgiveness, knowledge, illness, grief, family, provision

    var id: String { rawValue }
    var tag: String { rawValue }

    var symbol: String {
        switch self {
        case .patience: "hourglass"
        case .gratitude: "hands.sparkles"
        case .hope: "sunrise"
        case .anxiety: "wind"
        case .forgiveness: "arrow.uturn.backward"
        case .knowledge: "book"
        case .illness: "cross.case"
        case .grief: "leaf"
        case .family: "house"
        case .provision: "basket"
        }
    }

    func label(_ language: AppLanguage) -> String { L10n.t("need.\(rawValue)", language) }
}

/// Widget look. Only `.cream` is free. `.jumuah` is applied automatically on Fridays and is not pickable.
enum WidgetTheme: String, CaseIterable, Identifiable {
    // Raw values are stored; the order is the picker's (Krem, Zümrüt, Lacivert, Mürekkep, Kum, Gül).
    case cream, night, navy, ink, sand, rose, jumuah

    var id: String { rawValue }
    var isPremium: Bool { self != .cream && self != .jumuah }

    /// The themes offered in the picker.
    static var selectable: [WidgetTheme] { allCases.filter { $0 != .jumuah } }

    func label(_ language: AppLanguage) -> String { L10n.t("theme.\(rawValue)", language) }
}

/// Values the app and the widget share through the App Group.
enum Shared {
    static let group = "group.com.ajans.lemha"
    static let defaults = UserDefaults(suiteName: group) ?? .standard

    enum Key {
        static let language = "language"
        static let need = "need"
        static let theme = "theme"
        static let premium = "isPremium"
        static let premiumUntil = "premiumUntil"
        static let homeArabic = "homeArabic"
        static let textSize = "textSize"
        static let favorites = "favorites"
        static let onboarded = "onboarded"
        static let fridayTheme = "fridayTheme"
        static let kehfReminder = "kehfReminder"
        static let ornament = "ornament"
        static let contentKind = "contentKind"
        static let trialReminder = "trialReminder"
    }

    static var language: AppLanguage {
        AppLanguage(rawValue: defaults.string(forKey: Key.language) ?? "") ?? .system
    }

    /// Premium as last recorded, honouring a subscription's expiry (see `Entitlements`).
    static var isPremium: Bool {
        guard defaults.bool(forKey: Key.premium) else { return false }
        guard let until = defaults.object(forKey: Key.premiumUntil) as? Date else { return true }
        return until > Date()
    }

    /// The selected need, honoured only while premium is active.
    static var activeNeed: Need? {
        guard isPremium else { return nil }
        return Need(rawValue: defaults.string(forKey: Key.need) ?? "")
    }

    /// The selected theme, falling back to the free one without premium.
    static var activeTheme: WidgetTheme {
        let theme = WidgetTheme(rawValue: defaults.string(forKey: Key.theme) ?? "") ?? .cream
        return theme.isPremium && !isPremium ? .cream : theme
    }

    /// The selected ornament, falling back to the free one without premium.
    static var activeOrnament: WidgetOrnament {
        let ornament = WidgetOrnament(rawValue: defaults.string(forKey: Key.ornament) ?? "") ?? .sade
        return ornament.isPremium && !isPremium ? .sade : ornament
    }

    /// What the widget rotates, falling back to the mix without premium.
    static var activeContentKind: ContentKind {
        let kind = ContentKind(rawValue: defaults.string(forKey: Key.contentKind) ?? "") ?? .mix
        return kind.isPremium && !isPremium ? .mix : kind
    }

    /// "Now" for the app and the widget. Debug builds can pin it with `-dbg_date 2026-10-09T10:00:00Z`
    /// (stored in the App Group so the widget sees it too; `-dbg_date none` clears it).
    static var now: Date {
        #if DEBUG
        if let text = defaults.string(forKey: "debugDate"), let date = ISO8601DateFormatter().date(from: text) { return date }
        #endif
        return Date()
    }

    /// Whether home widgets switch to the Friday look on Fridays (on by default).
    static var fridayThemeOn: Bool {
        defaults.object(forKey: Key.fridayTheme) as? Bool ?? true
    }

    static var homeScreenShowsArabic: Bool {
        defaults.object(forKey: Key.homeArabic) as? Bool ?? true
    }
}

struct Item: Codable, Identifiable, Hashable {
    enum Kind: String, Codable { case verse, hadith }

    struct Localized: Codable, Hashable {
        var tr: String
        var en: String
        /// Only sources and grades carry Arabic; verse text in Arabic is `Item.arabic`.
        var ar: String? = nil

        func value(_ language: AppLanguage) -> String? {
            switch language {
            case .tr: tr
            case .en: en
            case .ar: ar
            }
        }
    }

    let id: String
    let type: Kind
    let arabic: String
    let text: Localized
    let source: Localized
    let grade: Localized?
    let tags: [String]

    func translation(_ language: AppLanguage) -> String? { text.value(language) }

    func fullSource(_ language: AppLanguage) -> String { source.value(language) ?? source.en }

    /// Compact line for widgets: "Bakara 2:153" or "Buhârî 5641 · Sahih".
    func shortSource(_ language: AppLanguage) -> String {
        let full = fullSource(language)
        guard type == .hadith else { return full }
        // Several collectors ("Tirmizî, İbn Mâce, Ahmed") shorten to the first; the app shows them all.
        let tail = (full.components(separatedBy: " · ").last ?? full).components(separatedBy: language == .ar ? "، " : ", ").first ?? full
        if let grade = grade?.value(language) ?? grade?.en { return "\(tail) · \(grade)" }
        return tail
    }

    /// The text a widget or card shows as the main line.
    func display(_ language: AppLanguage) -> String { translation(language) ?? arabic }

    var shareText: String {
        "\(arabic)\n\n\(display(Shared.language))\n— \(fullSource(Shared.language))"
    }

    static let fallback = Item(
        id: "q94_6", type: .verse,
        arabic: "إِنَّ مَعَ ٱلْعُسْرِ يُسْرًا",
        text: .init(tr: "Evet, zorlukla beraber bir kolaylık vardır.", en: "Lo! with hardship goeth ease;"),
        source: .init(tr: "İnşirah 94:6", en: "Ash-Sharh 94:6"), grade: nil, tags: ["hope"])
}

enum ContentStore {
    /// content.json (curated verses and hadiths) plus pool.json (short HadeethEnc hadiths that fit the
    /// widget in full, built by store/build_library.py and tagged `hadeethenc`).
    static let items: [Item] = {
        let curated = load("content")
        guard !curated.isEmpty else { return [Item.fallback] }
        let ids = Set(curated.map(\.id))
        return curated + load("pool").filter { !ids.contains($0.id) }
    }()

    private static func load(_ name: String) -> [Item] {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let items = try? JSONDecoder().decode([Item].self, from: data) else { return [] }
        return items
    }

    static func item(id: String) -> Item? { items.first { $0.id == id } }
}

/// Verse commentary (Al-Mukhtasar, Tafsir Center for Quranic Studies, via QuranEnc.com), bundled unmodified.
/// App-only: the widget never shows it.
enum TafsirStore {
    private static let all: [String: [String: String]] = {
        guard let url = Bundle.main.url(forResource: "tafsir", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let all = try? JSONDecoder().decode([String: [String: String]].self, from: data)
        else { return [:] }
        return all
    }()

    static func text(for id: String, _ language: AppLanguage) -> String? { all[id]?[language.rawValue] }
}
