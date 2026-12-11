import Foundation

/// Hadith explanation, lessons and the narrator line from HadeethEnc.com (Encyclopedia of Translated
/// Prophetic Hadiths), bundled unmodified. App-only, loaded on first use: the widget never reads it.
struct Sharh: Decodable {
    /// Narrator line before the saying, e.g. "Mikdâd b. Mâdikerib (r.a.)'dan rivayet edildiğine göre…".
    let intro: String?
    let explanation: String
    let hints: [String]
    /// HadeethEnc's own source and grade lines, e.g. "Muttefekun aleyh", "Sahih Hadis".
    let attribution: String?
    let gradeText: String?
}

enum SharhStore {
    private static let all: [String: [String: Sharh]] = {
        guard let url = Bundle.main.url(forResource: "sharh", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let all = try? JSONDecoder().decode([String: [String: Sharh]].self, from: data)
        else { return [:] }
        return all
    }()

    static func sharh(for id: String, _ language: AppLanguage) -> Sharh? { all[id]?[language.rawValue] }

    static func has(_ id: String) -> Bool { all[id] != nil }
}
