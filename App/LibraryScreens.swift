import SwiftUI

// Library sub-screens of the 1.1 design: Hadis by topic, one topic, Seerah, Dua ve Zikir, Quran
// by topic, favorites and a need. Every screen opens items in `DetailSheet`.

// MARK: - Building blocks

/// Forest header that ends the top of a pushed screen: back button, Arabic word, eyebrow, title.
struct ForestHeader<Accessory: View>: View {
    let eyebrow: String
    let title: String
    var subtitle: String? = nil
    var arabic: String? = nil
    let language: AppLanguage
    @ViewBuilder var accessory: () -> Accessory
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: language.isRTL ? "chevron.right" : "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .background(Color.lemhaCreamFixed.opacity(0.10), in: Circle())
                        .foregroundStyle(Color.lemhaCreamFixed)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("back", language))
                Spacer()
                if let arabic {
                    Text(arabic).font(.arabic(19)).foregroundStyle(Color.lemhaGold)
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Eyebrow(text: eyebrow, language: language)
                Text(title)
                    .font(language == .ar ? .arabic(30, bold: true, relativeTo: .largeTitle) : .newsreader(30, weight: .medium, relativeTo: .largeTitle))
                    .foregroundStyle(Color.lemhaCreamFixed)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle)
                        .font(.footnote)
                        .lineSpacing(2)
                        .foregroundStyle(Color.lemhaHeroMuted)
                }
            }
            accessory()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .bottom) {
            UnevenRoundedRectangle(bottomLeadingRadius: 28, bottomTrailingRadius: 28, style: .continuous)
                .fill(Color.lemhaForest)
                .overlay(alignment: .bottom) {
                    UnevenRoundedRectangle(bottomLeadingRadius: 28, bottomTrailingRadius: 28, style: .continuous)
                        .stroke(Color.lemhaGold.opacity(0.28))
                }
                .padding(.top, -400)
        }
    }
}

extension ForestHeader where Accessory == EmptyView {
    init(eyebrow: String, title: String, subtitle: String? = nil, arabic: String? = nil, language: AppLanguage) {
        self.init(eyebrow: eyebrow, title: title, subtitle: subtitle, arabic: arabic, language: language) { EmptyView() }
    }
}

/// Gold pill segmented control on the forest header.
struct PillTabs<ID: Hashable>: View {
    let tabs: [(id: ID, label: String)]
    @Binding var selection: ID

    var body: some View {
        HStack(spacing: 4) {
            ForEach(tabs.indices, id: \.self) { index in
                let tab = tabs[index]
                let on = tab.id == selection
                Button { withAnimation(.snappy(duration: 0.2)) { selection = tab.id } } label: {
                    Text(tab.label)
                        .font(.subheadline.weight(on ? .semibold : .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(on ? Color.lemhaGold : .clear, in: Capsule())
                        .foregroundStyle(on ? Color.lemhaOnGold : Color.lemhaCreamFixed)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Color.lemhaBackground.opacity(0.45), in: Capsule())
    }
}

/// Horizontally scrolling chips, light when selected.
struct ChipRow<ID: Hashable>: View {
    let chips: [(id: ID, label: String)]
    @Binding var selection: ID

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(chips.indices, id: \.self) { index in
                        let chip = chips[index]
                        let on = chip.id == selection
                        Button { withAnimation(.snappy(duration: 0.2)) { selection = chip.id } } label: {
                            Text(chip.label)
                                .font(.subheadline.weight(on ? .semibold : .medium))
                                .padding(.horizontal, 16)
                                .frame(minHeight: 40)
                                .background(on ? Color.lemhaInk : Color.lemhaCard, in: Capsule())
                                .overlay(Capsule().stroke(on ? .clear : Color(hex: 0x2A3A33)))
                                .foregroundStyle(on ? Color.lemhaBackground : Color.lemhaInk)
                        }
                        .buttonStyle(.plain)
                        .id(chip.id)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 16)
            }
            .onAppear { proxy.scrollTo(selection, anchor: .center) }
        }
    }
}

/// "Sahih · Buhârî, Müslim" with the grade in gold.
struct GradeSourceLine: View {
    let item: Item
    let language: AppLanguage

    var body: some View {
        let source = item.fullSource(language)
        if let grade = item.grade?.value(language) ?? item.grade?.en {
            (Text(grade).fontWeight(.semibold).foregroundColor(.lemhaAccent) + Text(" · " + source))
                .font(.caption)
                .foregroundStyle(Color.lemhaMuted)
        } else {
            Text(source).font(.caption).foregroundStyle(Color.lemhaMuted)
        }
    }
}

/// Numbered row of a hadith or verse list.
struct NumberedItemRow: View {
    let number: Int
    let item: Item
    let language: AppLanguage
    let open: (Item) -> Void

    var body: some View {
        Button { open(item) } label: {
            HStack(alignment: .top, spacing: 14) {
                Text(number.formatted(.number.locale(Locale(identifier: language == .ar ? "ar" : "en"))))
                    .font(.newsreader(15, weight: .semibold))
                    .foregroundStyle(Color.lemhaGold)
                    .frame(width: 28, height: 28)
                    .background(Color.lemhaForest, in: Circle())
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.display(language))
                        .font(language == .ar ? .arabic(19) : .newsreader(16))
                        .lineSpacing(3)
                        .lineLimit(5)
                        .multilineTextAlignment(.leading)
                        .foregroundStyle(Color.lemhaInk)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    GradeSourceLine(item: item, language: language)
                }
            }
            .padding(14)
            .plainSurface(radius: 18)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Screen scaffold for pushed library screens: forest header, then content on the dark ground.
struct LibraryPage<Header: View, Content: View>: View {
    @ViewBuilder var header: () -> Header
    @ViewBuilder var content: () -> Content

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                header()
                content()
                    .padding(.top, 18)
                    .padding(.bottom, 32)
            }
        }
        .background(Color.lemhaBackground.ignoresSafeArea())
        .scrollIndicators(.hidden)
        .toolbar(.hidden, for: .navigationBar)
    }
}

private func countLabel(_ n: Int, _ key: String, _ language: AppLanguage) -> String {
    L10n.t(key, language).replacingOccurrences(of: "%d", with: n.formatted(.number.locale(Locale(identifier: language == .ar ? "ar" : "en"))))
}

// MARK: - Hadis

struct HadithTopicsView: View {
    let language: AppLanguage

    var body: some View {
        LibraryPage {
            ForestHeader(eyebrow: L10n.t("kind.hadith", language), title: L10n.t("hadith.title", language),
                         subtitle: L10n.t("hadith.subtitle", language), arabic: "الحديث", language: language)
        } content: {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(LibraryStore.hadithTopics) { topic in
                    NavigationLink(value: LibraryRoute.hadithTopic(topic)) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(topic.title.value(language))
                                .font(language == .ar ? .arabic(19, bold: true) : .newsreader(18, weight: .semibold))
                                .foregroundStyle(Color.lemhaInk)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            Text(topic.subtitle.value(language))
                                .font(.caption)
                                .foregroundStyle(Color.lemhaMuted)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)
                        .plainSurface(radius: 18)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

struct HadithTopicView: View {
    let topic: LibraryGroup
    let language: AppLanguage
    @State private var widgetOnly = false
    @State private var selected: Item?

    var body: some View {
        let all = LibraryStore.items(in: topic)
        let inWidget = all.filter(LibraryStore.inWidget)
        let items = widgetOnly ? inWidget : all
        LibraryPage {
            ForestHeader(eyebrow: L10n.t("hadith.topicEyebrow", language), title: topic.title.value(language),
                         subtitle: topic.subtitle.value(language), arabic: topic.arabic, language: language) {
                // The tab appears only for topics with hadiths that the widget can show in full.
                if !inWidget.isEmpty {
                    PillTabs(tabs: [(false, L10n.t("all", language)), (true, L10n.t("widget.row", language))], selection: $widgetOnly)
                }
            }
        } content: {
            ItemList(items: items, caption: widgetOnly ? L10n.t("topic.widgetCaption", language) : countLabel(items.count, "count.hadith", language),
                     language: language) { selected = $0 }
        }
        .sheet(item: $selected) { DetailSheet(item: $0, language: language) }
    }
}

/// Caption and numbered rows.
struct ItemList: View {
    let items: [Item]
    let caption: String
    let language: AppLanguage
    let open: (Item) -> Void

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 6) {
            Text(caption)
                .font(.caption)
                .foregroundStyle(Color.lemhaMuted)
                .padding(.horizontal, 6)
                .padding(.bottom, 4)
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                NumberedItemRow(number: index + 1, item: item, language: language, open: open)
            }
        }
        .padding(.horizontal, 16)
    }
}

// MARK: - Siyer

struct SeerahView: View {
    let language: AppLanguage
    @State var tab: String
    @State private var selected: Item?

    var body: some View {
        let groups = LibraryStore.seerah
        let group = groups.first { $0.id == tab } ?? groups.first
        let items = group.map(LibraryStore.items(in:)) ?? []
        LibraryPage {
            ForestHeader(eyebrow: L10n.t("seerah.eyebrow", language), title: L10n.t("seerah.title", language),
                         subtitle: L10n.t("seerah.subtitle", language), arabic: "السيرة", language: language)
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                ChipRow(chips: groups.map { ($0.id, $0.title.value(language)) }, selection: $tab)
                if let group {
                    ItemList(items: items, caption: group.subtitle.value(language) + " · " + countLabel(items.count, "count.hadith", language),
                             language: language) { selected = $0 }
                }
            }
        }
        .sheet(item: $selected) { DetailSheet(item: $0, language: language) }
    }
}

// MARK: - Dua ve Zikir

struct DhikrView: View {
    let language: AppLanguage
    @State private var tab: String
    @State private var selected: Item?
    private let timeNote: String?

    init(language: AppLanguage) {
        self.language = language
        // Morning and evening put the morning-evening remembrances first.
        switch ContextEngine.slot(at: Shared.now) {
        case .morning: timeNote = "dhikr.nowMorning"
        case .evening: timeNote = "dhikr.nowEvening"
        default: timeNote = nil
        }
        let first = LibraryStore.dhikr.first?.id ?? ""
        _tab = State(initialValue: timeNote != nil ? "sabahaksam" : (LibraryStore.dhikr.first { $0.id == "dualar" }?.id ?? first))
    }

    var body: some View {
        let groups = LibraryStore.dhikr
        let group = groups.first { $0.id == tab } ?? groups.first
        LibraryPage {
            ForestHeader(eyebrow: L10n.t("dhikr.eyebrow", language), title: L10n.t("dhikr.title", language), arabic: "الأذكار", language: language)
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                ChipRow(chips: groups.map { ($0.id, $0.title.value(language)) }, selection: $tab)
                if let timeNote, tab == "sabahaksam" {
                    HStack(spacing: 10) {
                        Image(systemName: "clock").foregroundStyle(Color.lemhaSection)
                        Text(L10n.t(timeNote, language))
                    }
                    .font(.footnote)
                    .foregroundStyle(Color(hex: 0xF0E3C8))
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(hex: 0x2A2318), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 16)
                }
                if let group {
                    LazyVStack(spacing: 10) {
                        ForEach(LibraryStore.items(in: group)) { item in
                            DhikrCard(item: item, when: group.subtitle.value(language), language: language) { selected = $0 }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
        .sheet(item: $selected) { DetailSheet(item: $0, language: language) }
    }
}

/// Card with the Arabic text first, as it is said, then the translation. Long texts are cut to a
/// few lines here and open in full, with the sharh, in the detail sheet.
struct DhikrCard: View {
    let item: Item
    let when: String
    let language: AppLanguage
    let open: (Item) -> Void

    private var translation: String? { language == .ar ? nil : item.translation(language) }
    private var isLong: Bool { item.arabic.count > 120 || (translation?.count ?? 0) > 200 }

    var body: some View {
        Button { open(item) } label: {
            VStack(alignment: .leading, spacing: 12) {
                Eyebrow(text: when, language: language, color: .lemhaSection)
                Text(item.arabic)
                    .font(.arabic(23))
                    .lineSpacing(8)
                    .lineLimit(3)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .foregroundStyle(Color.lemhaInk)
                if let translation {
                    Text(translation)
                        .font(.newsreader(16))
                        .lineSpacing(3)
                        .lineLimit(4)
                        .multilineTextAlignment(.leading)
                        .foregroundStyle(Color.lemhaInk)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                HStack {
                    GradeSourceLine(item: item, language: language)
                    Spacer()
                    if isLong || SharhStore.has(item.id) {
                        HStack(spacing: 4) {
                            Text(L10n.t(isLong ? "readFull" : "sharh", language))
                            Image(systemName: language.isRTL ? "chevron.left" : "chevron.right").font(.caption2.weight(.bold))
                        }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.lemhaAccent)
                    }
                }
                .padding(.top, 10)
                .overlay(alignment: .top) { Rectangle().fill(Color.lemhaCardBorder).frame(height: 1) }
            }
            .padding(18)
            .plainSurface()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Kur'an, favorites, needs

struct QuranTopicsView: View {
    let language: AppLanguage
    @State private var need: Need = .patience
    @State private var selected: Item?

    var body: some View {
        let verses = ContentStore.items.filter { $0.type == .verse }
        let needs = Need.allCases.filter { n in verses.contains { $0.tags.contains(n.tag) } }
        let items = verses.filter { $0.tags.contains(need.tag) }
        LibraryPage {
            ForestHeader(eyebrow: L10n.t("kind.verse", language), title: L10n.t("quran.title", language),
                         subtitle: L10n.t("quran.subtitle", language), arabic: "القرآن", language: language)
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                ChipRow(chips: needs.map { ($0, $0.label(language)) }, selection: $need)
                ItemList(items: items, caption: countLabel(items.count, "count.verse", language), language: language) { selected = $0 }
            }
        }
        .sheet(item: $selected) { DetailSheet(item: $0, language: language) }
    }
}

struct FavoritesView: View {
    let language: AppLanguage
    @EnvironmentObject private var favorites: Favorites
    @State private var selected: Item?

    var body: some View {
        let items = LibraryStore.everything.filter { favorites.contains($0.id) }
        LibraryPage {
            ForestHeader(eyebrow: L10n.t("library", language), title: L10n.t("favorites", language), language: language)
        } content: {
            if items.isEmpty {
                Text(L10n.t("noFavorites", language))
                    .font(.callout)
                    .foregroundStyle(Color.lemhaMuted)
                    .padding(.horizontal, 24)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ItemList(items: items, caption: countLabel(items.count, "count.item", language), language: language) { selected = $0 }
            }
        }
        .sheet(item: $selected) { DetailSheet(item: $0, language: language) }
    }
}

struct NeedView: View {
    let need: Need
    let language: AppLanguage
    @State private var selected: Item?

    var body: some View {
        let items = ContentStore.items.filter { $0.tags.contains(need.tag) }
        LibraryPage {
            ForestHeader(eyebrow: L10n.t("library.needs", language), title: need.label(language), language: language)
        } content: {
            ItemList(items: items, caption: countLabel(items.count, "count.item", language), language: language) { selected = $0 }
        }
        .sheet(item: $selected) { DetailSheet(item: $0, language: language) }
    }
}

enum LibraryRoute: Hashable {
    case hadithTopics, hadithTopic(LibraryGroup), seerah(String), dhikr, quran, favorites, need(Need)
}

extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    /// Keeps the swipe-back gesture on screens that hide the navigation bar.
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}
