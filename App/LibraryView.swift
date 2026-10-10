import SwiftUI

struct LibraryView: View {
    enum Filter: CaseIterable { case all, verses, hadiths, favorites }

    let language: AppLanguage
    @EnvironmentObject private var favorites: Favorites
    @State private var filter: Filter = .all
    @State private var topic: Need?
    @State private var query = ""
    @State private var selected: Item?

    private func title(_ f: Filter) -> String {
        switch f {
        case .all: L10n.t("all", language)
        case .verses: L10n.t("verses", language)
        case .hadiths: L10n.t("hadiths", language)
        case .favorites: L10n.t("favorites", language)
        }
    }

    private var items: [Item] {
        let words = Self.searchKey(query).split(separator: " ")
        return ContentStore.items.filter {
            let kind = switch filter {
            case .all: true
            case .verses: $0.type == .verse
            case .hadiths: $0.type == .hadith
            case .favorites: favorites.contains($0.id)
            }
            guard kind else { return false }
            if let topic, !$0.tags.contains(topic.tag) { return false }
            guard !words.isEmpty else { return true }
            let haystack = Self.searchKey([$0.arabic, $0.text.tr, $0.text.en, $0.source.tr, $0.source.en].joined(separator: " "))
            return words.allSatisfy { haystack.contains($0) }
        }
    }

    /// Lowercased, without Latin accents or Arabic vowel marks, so "kuran" finds "Kur'ân" and plain Arabic finds the Uthmani text.
    private static func searchKey(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .replacingOccurrences(of: "ٱ", with: "ا")
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "’", with: "")
            .unicodeScalars.filter { !(0x064B...0x065F).contains($0.value) && !(0x06D6...0x06ED).contains($0.value) && $0.value != 0x0670 && $0.value != 0x0640 }
            .map(String.init).joined()
    }

    var body: some View {
        NavigationStack {
            List {
                Picker(L10n.t("library.filter", language), selection: $filter) {
                    ForEach(Filter.allCases, id: \.self) { Text(title($0)).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

                if items.isEmpty {
                    Text(L10n.t(filter == .favorites && query.isEmpty && topic == nil ? "noFavorites" : "noResults", language))
                        .foregroundStyle(Color.lemhaMuted)
                        .listRowBackground(Color.clear)
                }

                ForEach(items) { item in
                    Button { selected = item } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.display(language))
                                .font(.system(.subheadline, design: .serif))
                                .foregroundStyle(Color.lemhaInk)
                                .lineLimit(3)
                                .multilineTextAlignment(.leading)
                            Text(item.shortSource(language))
                                .font(.caption)
                                .foregroundStyle(Color.lemhaAccent)
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(Color.lemhaCard)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.lemhaBackground)
            .navigationTitle(L10n.t("library", language))
            .searchable(text: $query, prompt: L10n.t("search.prompt", language))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker(L10n.t("topic", language), selection: $topic) {
                            Text(L10n.t("topic.all", language)).tag(Need?.none)
                            ForEach(Need.allCases) { need in
                                Label(need.label(language), systemImage: need.symbol).tag(Need?.some(need))
                            }
                        }
                    } label: {
                        Label(topic?.label(language) ?? L10n.t("topic", language),
                              systemImage: topic == nil ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                    }
                    .accessibilityLabel(L10n.t("topic", language))
                }
            }
            .sheet(item: $selected) { item in
                DetailSheet(item: item, language: language)
            }
        }
    }
}
