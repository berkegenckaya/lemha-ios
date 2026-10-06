import SwiftUI

struct LibraryView: View {
    enum Filter: CaseIterable { case all, verses, hadiths, favorites }

    let language: AppLanguage
    @EnvironmentObject private var favorites: Favorites
    @State private var filter: Filter = .all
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
        ContentStore.items.filter {
            switch filter {
            case .all: true
            case .verses: $0.type == .verse
            case .hadiths: $0.type == .hadith
            case .favorites: favorites.contains($0.id)
            }
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Picker("", selection: $filter) {
                    ForEach(Filter.allCases, id: \.self) { Text(title($0)).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

                if items.isEmpty {
                    Text(L10n.t("noFavorites", language))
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
            .sheet(item: $selected) { item in
                DetailSheet(item: item, language: language)
            }
        }
    }
}
