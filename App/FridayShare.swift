import SwiftUI

/// Short Friday wishes, one pool per language.
enum FridayGreetings {
    static func all(_ language: AppLanguage) -> [String] {
        switch language {
        case .tr: [
            "Cumanız mübarek olsun",
            "Hayırlı Cumalar",
            "Rabbim Cumanızı bereketli kılsın",
            "Bu mübarek günde duanız kabul olsun",
            "Cumanız nur, gönlünüz huzur dolsun",
            "Bu Cuma Efendimize bol salavat getirelim",
            "Hayırlı, bereketli ve huzurlu Cumalar",
            "Allah dualarınızı kabul etsin, Cumanız mübarek olsun",
        ]
        case .en: [
            "Jumu'ah Mubarak",
            "Blessed Friday",
            "May Allah accept your duas this Friday",
            "Wishing you a Friday full of peace and light",
            "May this blessed day bring you mercy and barakah",
            "Send plenty of salawat upon the Prophet ﷺ today",
            "May your Friday be blessed and your heart at ease",
            "Have a peaceful and blessed Jumu'ah",
        ]
        case .ar: [
            "جمعة مباركة",
            "جمعة طيبة مباركة",
            "تقبّل الله دعاءكم في هذا اليوم المبارك",
            "جمعتكم نور وسكينة",
            "أكثروا من الصلاة على النبي ﷺ",
            "بارك الله لكم في جمعتكم",
            "جمعة مباركة وقلوب مطمئنة",
            "كل جمعة وأنتم بخير",
        ]
        }
    }
}

/// One of the card designs offered when sharing a Friday message.
enum FridayStyle: CaseIterable, Identifiable {
    case forest, midnight, cream, rose, ink

    var id: Self { self }

    var palette: ThemePalette {
        switch self {
        case .forest: WidgetTheme.jumuah.palette
        case .midnight: WidgetTheme.navy.palette
        case .cream: ThemePalette(background: Color(hex: 0xF7F3EA), ink: Color(hex: 0x1F2A24), muted: Color(hex: 0x5F6A64), accent: Color(hex: 0x2F5D50))
        case .rose: WidgetTheme.rose.palette
        case .ink: WidgetTheme.ink.palette
        }
    }
}

/// 4:5 Friday greeting card: a wish on top, one verse or hadith below.
struct FridayGreetingCard: View {
    static let size = ShareCard.size

    let item: Item
    let message: String
    let language: AppLanguage
    let style: FridayStyle

    private var colors: ThemePalette { style.palette }

    private var arabicSize: CGFloat {
        switch item.arabic.count {
        case ..<60: 64
        case ..<120: 52
        case ..<200: 42
        default: 34
        }
    }

    private var translationSize: CGFloat {
        switch item.translation(language)?.count ?? 0 {
        case ..<100: 38
        case ..<200: 33
        default: 28
        }
    }

    @ViewBuilder private var ornament: some View {
        switch style {
        case .forest:
            ZStack {
                Circle().stroke(colors.accent.opacity(0.35), lineWidth: 3).frame(width: 150, height: 150)
                Image(systemName: "moon.stars.fill").font(.system(size: 64)).foregroundStyle(colors.accent)
            }
        case .midnight:
            HStack(spacing: 18) {
                ForEach(0..<3) { i in
                    Image(systemName: "star.fill").font(.system(size: i == 1 ? 44 : 26)).foregroundStyle(colors.accent)
                }
            }
        case .cream:
            Image(systemName: "leaf.fill").font(.system(size: 60)).foregroundStyle(colors.accent)
        case .rose:
            ZStack {
                ForEach(0..<8) { i in
                    Capsule().fill(colors.accent.opacity(0.7)).frame(width: 14, height: 46).offset(y: -34)
                        .rotationEffect(.degrees(Double(i) * 45))
                }
            }
            .frame(width: 110, height: 110)
        case .ink:
            Rectangle().fill(colors.accent).frame(width: 90, height: 3)
        }
    }

    var body: some View {
        let translation = item.translation(language)
        ZStack {
            colors.background
            if style == .forest || style == .cream {
                RoundedRectangle(cornerRadius: 36, style: .continuous)
                    .stroke(colors.accent.opacity(0.45), lineWidth: 4)
                    .padding(40)
            }

            VStack(spacing: 0) {
                ornament.padding(.bottom, 40)

                Text(message)
                    .font(language == .ar ? .arabic(84, bold: true) : .system(size: 80, weight: .semibold, design: .serif))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(colors.ink)

                Rectangle().fill(colors.accent.opacity(0.6)).frame(width: 110, height: 3).padding(.vertical, 44)

                ArabicText(text: item.arabic, size: arabicSize)
                    .foregroundStyle(colors.ink)
                    .lineSpacing(10)
                if let translation {
                    Text(translation)
                        .font(.system(size: translationSize, design: .serif))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(colors.muted)
                        .padding(.top, 24)
                }
                Text(item.fullSource(language))
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(colors.accent)
                    .padding(.top, 22)

                Spacer(minLength: 24)

                HStack(spacing: 14) {
                    Image("Logo").resizable().frame(width: 48, height: 48)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    Text("Lemha").font(.system(size: 34, weight: .semibold, design: .serif)).foregroundStyle(colors.ink)
                    Text("لمحة").font(.arabic(36)).foregroundStyle(colors.accent)
                }
                .environment(\.layoutDirection, .leftToRight)
            }
            .padding(.horizontal, 96)
            .padding(.vertical, 104)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
        .environment(\.colorScheme, .light)
    }

    @MainActor
    static func render(item: Item, message: String, language: AppLanguage, style: FridayStyle) -> Image? {
        let renderer = ImageRenderer(content: FridayGreetingCard(item: item, message: message, language: language, style: style))
        renderer.proposedSize = ProposedViewSize(size)
        renderer.scale = 1
        return renderer.uiImage.map { Image(uiImage: $0) }
    }
}

/// Sheet: swipe between card designs, change the wish, share the picture.
struct FridayShareSheet: View {
    let item: Item
    let language: AppLanguage
    @Environment(\.dismiss) private var dismiss
    @State private var style = FridayStyle.forest
    @State private var messageIndex: Int
    @State private var shareImage: Image?

    init(item: Item, language: AppLanguage) {
        self.item = item
        self.language = language
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        _messageIndex = State(initialValue: day % FridayGreetings.all(language).count)
    }

    private var message: String {
        let all = FridayGreetings.all(language)
        return all[messageIndex % all.count]
    }

    private func t(_ key: String) -> String { L10n.t(key, language) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                TabView(selection: $style) {
                    ForEach(FridayStyle.allCases) { s in
                        GeometryReader { geo in
                            let scale = min(geo.size.width / FridayGreetingCard.size.width, geo.size.height / FridayGreetingCard.size.height)
                            FridayGreetingCard(item: item, message: message, language: language, style: s)
                                .scaleEffect(scale)
                                .frame(width: FridayGreetingCard.size.width * scale, height: FridayGreetingCard.size.height * scale)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                        .padding(.horizontal, 24)
                        .tag(s)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                HStack(spacing: 12) {
                    Button { messageIndex += 1 } label: {
                        Label(t("friday.change"), systemImage: "arrow.triangle.2.circlepath")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    if let shareImage {
                        ShareLink(item: shareImage, preview: SharePreview(message, image: shareImage)) {
                            Label(t("share"), systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 8)
            }
            .background(Color.lemhaBackground)
            .navigationTitle(t("friday.share"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button(t("done")) { dismiss() } }
            }
            .task(id: "\(style.hashValue)-\(messageIndex)") {
                shareImage = FridayGreetingCard.render(item: item, message: message, language: language, style: style)
            }
        }
        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
    }
}
