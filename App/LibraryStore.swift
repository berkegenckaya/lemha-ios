import Foundation

/// Text in the three app languages.
struct Trilingual: Codable, Hashable {
    var tr: String
    var en: String
    var ar: String

    func value(_ language: AppLanguage) -> String {
        switch language {
        case .tr: tr
        case .en: en
        case .ar: ar
        }
    }
}

/// One topic of a library section: a hadith topic, a seerah tab or a dhikr group.
struct LibraryGroup: Codable, Identifiable, Hashable {
    let id: String
    let title: Trilingual
    let subtitle: Trilingual
    /// Short Arabic heading shown in the corner of the topic header.
    let arabic: String?
    let items: [String]
}

/// The hadith library (HadeethEnc.com, selected and bundled unmodified by store/build_library.py).
/// App-only: the widget reads content.json alone.
enum LibraryStore {
    private struct File: Decodable {
        let downloaded: String
        let hadith: [LibraryGroup]
        let seerah: [LibraryGroup]
        let dhikr: [LibraryGroup]
        let items: [Item]
    }

    private static let file: File? = {
        guard let url = Bundle.main.url(forResource: "library", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(File.self, from: data)
    }()

    private static let byID: [String: Item] = Dictionary(uniqueKeysWithValues: (file?.items ?? []).map { ($0.id, $0) })

    static var hadithTopics: [LibraryGroup] { file?.hadith ?? [] }
    static var seerah: [LibraryGroup] { file?.seerah ?? [] }
    static var dhikr: [LibraryGroup] { file?.dhikr ?? [] }
    static var items: [Item] { file?.items ?? [] }
    static var downloaded: String { file?.downloaded ?? "" }

    static func items(in group: LibraryGroup) -> [Item] { group.items.compactMap { byID[$0] } }

    /// Any item by id: the widget pool first, then the library.
    static func item(id: String) -> Item? { ContentStore.item(id: id) ?? byID[id] }

    /// Every item the app can show, verses and hadiths, without duplicates.
    static let everything: [Item] = {
        let ids = Set(ContentStore.items.map(\.id))
        return ContentStore.items + (file?.items ?? []).filter { !ids.contains($0.id) }
    }()

    /// Whether the item can also show up in the widget.
    static func inWidget(_ item: Item) -> Bool { ContentStore.item(id: item.id) != nil }
}

/// Lowercased, without Latin accents or Arabic vowel marks, so "kuran" finds "Kur'ân" and plain Arabic finds the Uthmani text.
enum SearchKey {
    static func of(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .replacingOccurrences(of: "ٱ", with: "ا")
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "’", with: "")
            .unicodeScalars.filter { !(0x064B...0x065F).contains($0.value) && !(0x06D6...0x06ED).contains($0.value) && $0.value != 0x0670 && $0.value != 0x0640 }
            .map(String.init).joined()
    }

    static func matches(_ item: Item, words: [Substring]) -> Bool {
        let haystack = of([item.arabic, item.text.tr, item.text.en, item.source.tr, item.source.en].joined(separator: " "))
        return words.allSatisfy { haystack.contains($0) }
    }
}
