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

/// Friday card from the canvas: navy, double mihrab arch and a faint tulip; the wish on top, one verse or hadith below.
struct FridayGreetingCard: View {
    let item: Item
    let message: String
    let language: AppLanguage
    var format: ShareFormat = .post

    private var arabicSize: CGFloat {
        switch item.arabic.count {
        case ..<60: 21
        case ..<120: 18
        case ..<200: 15
        default: 13
        }
    }

    private var translationSize: CGFloat {
        switch item.translation(language)?.count ?? 0 {
        case ..<100: 16
        case ..<200: 14
        default: 12
        }
    }

    var body: some View {
        let s = format.scale
        let p = ShareLook.friday.palette
        let translation = item.translation(language)
        ZStack {
            ShareArt(look: .friday, format: format)
            VStack(spacing: 16 * s) {
                // The Arabic wish heads every card; an Arabic message would repeat it.
                if language != .ar {
                    Text("جُمُعَة مُبَارَكَة")
                        .font(.arabic(42 * s, bold: true))
                        .foregroundStyle(p.accent)
                }
                Text(message)
                    .font(language == .ar ? .arabic(38 * s, bold: true) : .custom("Newsreader", size: 32 * s).weight(.semibold))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                    .lineLimit(3)
                    .foregroundStyle(language == .ar ? p.accent : p.ink)
                Rectangle().fill(p.accent).frame(width: 44 * s, height: max(1, s * 0.6)).padding(.vertical, 6 * s)
                Text(item.arabic)
                    .font(.arabic(arabicSize * s))
                    .lineSpacing(arabicSize * s * 0.4)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(p.ink)
                if let translation, language != .ar {
                    Text(translation)
                        .font(.custom("Newsreader", size: translationSize * s))
                        .lineSpacing(3 * s)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                        .foregroundStyle(p.ink)
                }
                Text(item.fullSource(language))
                    .font(.system(size: 12 * s))
                    .foregroundStyle(p.muted)
            }
            .padding(.horizontal, (format == .post ? 50 : 40) * s)
            .padding(.top, (format == .post ? 120 : 110) * s)
            .padding(.bottom, 64 * s)
            .frame(width: format.size.width, height: format.size.height, alignment: format == .post ? .top : .center)

            Text("LEMHA")
                .font(.custom("Newsreader", size: 13 * s).weight(.medium))
                .tracking(3 * s)
                .foregroundStyle(p.accent.opacity(0.75))
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 26 * s)
        }
        .frame(width: format.size.width, height: format.size.height)
        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
        .environment(\.colorScheme, .light)
    }

    @MainActor
    static func render(item: Item, message: String, language: AppLanguage, format: ShareFormat) -> Image? {
        let renderer = ImageRenderer(content: FridayGreetingCard(item: item, message: message, language: language, format: format))
        renderer.proposedSize = ProposedViewSize(format.size)
        renderer.scale = 1
        return renderer.uiImage.map { Image(uiImage: $0) }
    }
}

/// Sheet: swipe between post and story, change the wish, share the picture.
struct FridayShareSheet: View {
    let item: Item
    let language: AppLanguage
    @Environment(\.dismiss) private var dismiss
    @State private var format = ShareFormat.post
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
                Picker("", selection: $format) {
                    Text(t("share.post")).tag(ShareFormat.post)
                    Text(t("share.story")).tag(ShareFormat.story)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 24)

                GeometryReader { geo in
                    let size = format.size
                    let scale = min(geo.size.width / size.width, geo.size.height / size.height)
                    FridayGreetingCard(item: item, message: message, language: language, format: format)
                        .scaleEffect(scale)
                        .frame(width: size.width * scale, height: size.height * scale)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .shadow(color: .black.opacity(0.3), radius: 12, y: 6)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(.horizontal, 24)

                HStack(spacing: 12) {
                    Button { messageIndex += 1 } label: {
                        Label(t("friday.change"), systemImage: "arrow.triangle.2.circlepath")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    .tint(Color.lemhaGold)
                    if let shareImage {
                        ShareLink(item: shareImage, preview: SharePreview(message, image: shareImage)) {
                            Label(t("share"), systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color.lemhaGold)
                        .foregroundStyle(Color.lemhaOnGold)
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
            .task(id: "\(format.hashValue)-\(messageIndex)") {
                shareImage = FridayGreetingCard.render(item: item, message: message, language: language, format: format)
            }
        }
        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
    }
}
