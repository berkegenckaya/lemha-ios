import SwiftUI

/// Library home: search, the seerah card, Hadis · Dua ve Zikir · Kur'an · Favoriler, and needs.
struct LibraryView: View {
    let language: AppLanguage
    @State private var path = NavigationPath()
    @State private var query = ""
    @State private var selected: Item?
    @FocusState private var searching: Bool

    private static let needs: [Need] = [.patience, .gratitude, .hope, .anxiety, .family, .grief]

    private var results: [Item] {
        let words = SearchKey.of(query).split(separator: " ")
        guard !words.isEmpty else { return [] }
        return LibraryStore.everything.filter { SearchKey.matches($0, words: words) }
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    if query.trimmingCharacters(in: .whitespaces).isEmpty {
                        home
                    } else {
                        let found = results
                        if found.isEmpty {
                            Text(L10n.t("noResults", language))
                                .foregroundStyle(Color.lemhaMuted)
                                .padding(24)
                        } else {
                            ItemList(items: Array(found.prefix(200)), caption: L10n.t("count.item", language)
                                .replacingOccurrences(of: "%d", with: "\(found.count)"), language: language) { selected = $0 }
                                .padding(.top, 18)
                        }
                    }
                }
                .padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.immediately)
            .scrollIndicators(.hidden)
            .background(Color.lemhaBackground.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: LibraryRoute.self) { route in
                switch route {
                case .hadithTopics: HadithTopicsView(language: language)
                case .hadithTopic(let topic): HadithTopicView(topic: topic, language: language)
                case .seerah(let tab): SeerahView(language: language, tab: tab)
                case .dhikr: DhikrView(language: language)
                case .quran: QuranTopicsView(language: language)
                case .favorites: FavoritesView(language: language)
                case .need(let need): NeedView(need: need, language: language)
                }
            }
            .sheet(item: $selected) { DetailSheet(item: $0, language: language) }
            .onAppear {
                #if DEBUG
                // Screenshot hook: `-dbg_library hadith|topic|seerah|dhikr|quran`.
                switch UserDefaults.standard.string(forKey: "dbg_library") {
                case "hadith": path.append(LibraryRoute.hadithTopics)
                case "topic": if let t = LibraryStore.hadithTopics.first { path.append(LibraryRoute.hadithTopics); path.append(LibraryRoute.hadithTopic(t)) }
                case "seerah": path.append(LibraryRoute.seerah("hayati"))
                case "dhikr": path.append(LibraryRoute.dhikr)
                case "quran": path.append(LibraryRoute.quran)
                default: break
                }
                #endif
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L10n.t("library", language))
                .font(language == .ar ? .arabic(34, bold: true, relativeTo: .largeTitle) : .newsreader(36, weight: .semibold, relativeTo: .largeTitle))
                .foregroundStyle(Color.lemhaInk)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(Color.lemhaMuted)
                TextField("", text: $query, prompt: Text(L10n.t("library.search", language)).foregroundStyle(Color.lemhaMuted))
                    .focused($searching)
                    .submitLabel(.search)
                    .autocorrectionDisabled()
                    .foregroundStyle(Color.lemhaInk)
                if !query.isEmpty {
                    Button { query = ""; searching = false } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(Color.lemhaMuted)
                    }
                    .accessibilityLabel(L10n.t("close", language))
                }
            }
            .font(.subheadline)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(Color.lemhaCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.lemhaCardBorder))
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
    }

    private var home: some View {
        VStack(alignment: .leading, spacing: 12) {
            seerahCard
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                sectionTile(arabic: "الحديث", title: L10n.t("kind.hadith", language), sub: L10n.t("tile.hadith", language), route: .hadithTopics)
                sectionTile(arabic: "الأذكار", title: L10n.t("dhikr.tile", language), sub: L10n.t("tile.dhikr", language), route: .dhikr)
                sectionTile(arabic: "القرآن", title: L10n.t("quran", language), sub: L10n.t("tile.quran", language), route: .quran)
                sectionTile(arabic: nil, title: L10n.t("favorites", language), sub: L10n.t("tile.favorites", language), route: .favorites)
            }
            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.t("library.needs", language))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.lemhaMuted)
                    .padding(.horizontal, 8)
                FlowLayout(spacing: 8) {
                    ForEach(Self.needs) { need in
                        NavigationLink(value: LibraryRoute.need(need)) {
                            Text(need.label(language))
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, 16)
                                .frame(minHeight: 40)
                                .background(Color.lemhaCard, in: Capsule())
                                .overlay(Capsule().stroke(Color(hex: 0x2A3A33)))
                                .foregroundStyle(Color.lemhaInk)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.top, 10)
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
    }

    private var seerahCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Eyebrow(text: L10n.t("seerah.new", language), language: language)
                Spacer()
                Text("السيرة").font(.arabic(16)).foregroundStyle(Color.lemhaHeroMuted)
            }
            Text(L10n.t("seerah.title", language))
                .font(language == .ar ? .arabic(26, bold: true) : .newsreader(27, weight: .semibold, relativeTo: .title))
                .foregroundStyle(Color.lemhaCreamFixed)
            VStack(spacing: 0) {
                seerahRow("hayati", title: "seerah.row.life", detail: "seerah.row.lifeDetail")
                seerahRow("semail", title: "seerah.row.character", detail: "seerah.row.characterDetail")
                seerahRow("sahabe", title: "seerah.row.companions", detail: "seerah.row.companionsDetail")
            }
        }
        .padding(20)
        .heroSurface(radius: 26)
    }

    private func seerahRow(_ tab: String, title: String, detail: String) -> some View {
        NavigationLink(value: LibraryRoute.seerah(tab)) {
            HStack {
                Text(L10n.t(title, language)).font(.subheadline).foregroundStyle(Color.lemhaCreamFixed)
                Spacer()
                Text(L10n.t(detail, language)).font(.footnote).foregroundStyle(Color.lemhaHeroMuted)
            }
            .frame(minHeight: 44)
            .overlay(alignment: .top) { Rectangle().fill(Color.lemhaCreamFixed.opacity(0.14)).frame(height: 1) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func sectionTile(arabic: String?, title: String, sub: String, route: LibraryRoute) -> some View {
        NavigationLink(value: route) {
            VStack(alignment: .leading, spacing: 8) {
                if let arabic {
                    Text(arabic).font(.arabic(18)).foregroundStyle(Color.lemhaSection)
                } else {
                    Image(systemName: "heart").font(.system(size: 18, weight: .medium)).foregroundStyle(Color.lemhaSection)
                        .frame(height: 26)
                }
                Text(title)
                    .font(language == .ar ? .arabic(21, bold: true) : .newsreader(22, weight: .semibold))
                    .foregroundStyle(Color.lemhaInk)
                Text(sub)
                    .font(.caption)
                    .lineSpacing(2)
                    .foregroundStyle(Color.lemhaMuted)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 148, alignment: .topLeading)
            .plainSurface(radius: 20)
        }
        .buttonStyle(.plain)
    }
}

/// Wraps its children onto new lines, left to right.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        return CGSize(width: proposal.width ?? rows.width, height: rows.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(width: bounds.width, subviews: subviews)
        for (index, point) in rows.points.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + point.x, y: bounds.minY + point.y), proposal: .unspecified)
        }
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> (points: [CGPoint], width: CGFloat, height: CGFloat) {
        var points: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            points.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            maxX = max(maxX, x - spacing)
        }
        return (points, maxX, y + rowHeight)
    }
}
