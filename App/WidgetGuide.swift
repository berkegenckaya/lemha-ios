import SwiftUI

/// Where the widget goes in the onboarding guide.
enum GuidePlace: CaseIterable {
    case home, lock

    var steps: Int { self == .home ? 5 : 4 }
}

/// Step-by-step "add the widget" guide: tabs for Home and Lock Screen, a phone showing the step with the place
/// to tap marked in gold, the step's words and arrows. Turkish devices see real iOS screens; other languages
/// see a drawn phone, since the system's button names differ by language.
struct WidgetGuide: View {
    let language: AppLanguage
    @State private var place = GuidePlace.home
    @State private var step = 0

    private func t(_ key: String) -> String { L10n.t(key, language) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 0) {
                tab(.home, "guide.tab.home")
                tab(.lock, "guide.tab.lock")
            }
            .padding(4)
            .background(Color.lemhaCard, in: Capsule())
            .overlay(Capsule().stroke(Color.lemhaCardBorder))

            HStack(spacing: 6) {
                arrow("chevron.backward", label: "guide.prev") { step = max(0, step - 1) }
                    .opacity(step == 0 ? 0.35 : 1)
                GeometryReader { geo in
                    let width = min(geo.size.height / 2.174, geo.size.width, 200)
                    GuidePhone(place: place, step: step, language: language)
                        .frame(width: width, height: width * 2.174)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .accessibilityElement()
                .accessibilityLabel(t(stepKey))
                arrow("chevron.forward", label: "guide.next") { step = min(place.steps - 1, step + 1) }
                    .opacity(step == place.steps - 1 ? 0.35 : 1)
            }

            HStack(spacing: 6) {
                ForEach(0..<place.steps, id: \.self) { i in
                    Capsule().fill(i == step ? Color.lemhaGold : Color(hex: 0x34433C))
                        .frame(width: i == step ? 20 : 6, height: 6)
                }
            }
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: t("guide.step"), step + 1, place.steps))
                    .font(.caption.weight(.semibold))
                    .tracking(language == .ar ? 0 : 1.4)
                    .foregroundStyle(Color.lemhaGold)
                Text(t(stepKey))
                    .font(.subheadline)
                    .foregroundStyle(Color.lemhaInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: 40, alignment: .topLeading)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: step)
        .animation(.easeInOut(duration: 0.2), value: place)
        #if DEBUG
        // Screenshot hook: `-guidePlace lock -guideStep 2` (step counted from 1).
        .onAppear {
            if UserDefaults.standard.string(forKey: "guidePlace") == "lock" { place = .lock }
            let s = UserDefaults.standard.integer(forKey: "guideStep")
            if s > 0 { step = min(s, place.steps) - 1 }
        }
        #endif
    }

    private var stepKey: String { "guide.\(place == .home ? "home" : "lock")\(step + 1)" }

    private func tab(_ value: GuidePlace, _ key: String) -> some View {
        Button {
            place = value
            step = 0
        } label: {
            Text(t(key))
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(place == value ? Color.lemhaGold : .clear, in: Capsule())
                .foregroundStyle(place == value ? Color.lemhaOnGold : Color.lemhaHeroMuted)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(place == value ? .isSelected : [])
    }

    private func arrow(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 44, height: 44)
                .background(Color.lemhaCard, in: Circle())
                .overlay(Circle().stroke(Color.lemhaCardBorder))
                .foregroundStyle(Color.lemhaInk)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(t(label))
    }
}

// MARK: - Phone

/// One step on a phone: a real Turkish iOS screen, or a drawn one for other languages.
private struct GuidePhone: View {
    let place: GuidePlace
    let step: Int
    let language: AppLanguage

    /// Place to tap on the real screens, as fractions of the screen (x, y, width, height).
    private static let marks: [String: CGRect] = [
        "guide_home1": CGRect(x: 0.085, y: 0.016, width: 0.19, height: 0.042),
        "guide_home2": CGRect(x: 0.065, y: 0.082, width: 0.64, height: 0.046),
        "guide_home3": CGRect(x: 0.03, y: 0.256, width: 0.62, height: 0.054),
        "guide_home4": CGRect(x: 0.061, y: 0.877, width: 0.88, height: 0.056),
        "guide_lock1": CGRect(x: 0.255, y: 0.894, width: 0.49, height: 0.068),
        "guide_lock2": CGRect(x: 0.045, y: 0.732, width: 0.90, height: 0.114),
        "guide_lock3": CGRect(x: 0.035, y: 0.844, width: 0.93, height: 0.074),
        "guide_lock4": CGRect(x: 0.17, y: 0.694, width: 0.635, height: 0.092),
    ]

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let radius = size.width * 0.15
            ZStack {
                if language == .tr {
                    let name = "guide_\(place == .home ? "home" : "lock")\(step + 1)"
                    Image(name).resizable().scaledToFill()
                        .frame(width: size.width, height: size.height)
                    if let mark = Self.marks[name] {
                        GuideMark(radius: 8)
                            .frame(width: mark.width * size.width, height: mark.height * size.height)
                            .position(x: (mark.midX) * size.width, y: mark.midY * size.height)
                    }
                } else {
                    DrawnScreen(place: place, step: step, language: language, size: size)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(Color(hex: 0x3A4842), lineWidth: 3))
            // Real screens are left-to-right whatever the app language.
            .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
        }
    }
}

/// Gold ring around the place to tap.
private struct GuideMark: View {
    var radius: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .stroke(Color.lemhaGold, lineWidth: 2)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(Color.lemhaGold.opacity(0.35), lineWidth: 8))
            .shadow(color: Color.lemhaGold.opacity(0.7), radius: 6)
    }
}

// MARK: - Drawn screens (English, Arabic)

private struct DrawnScreen: View {
    let place: GuidePlace
    let step: Int
    let language: AppLanguage
    let size: CGSize

    private var s: CGFloat { size.width / 165 }
    private func t(_ key: String) -> String { L10n.t(key, language) }
    private let wallpaper = Color(hex: 0x24405A)

    var body: some View {
        ZStack(alignment: .top) {
            // The wallpaper's circle is drawn as an overlay so it never widens the screen's layout.
            wallpaper.overlay {
                Circle().fill(Color(hex: 0x3D6A73).opacity(0.55))
                    .frame(width: size.width * 1.4, height: size.width * 1.4)
                    .offset(x: size.width * 0.35, y: size.height * 0.45)
            }
            .clipped()
            Capsule().fill(.black).frame(width: 46 * s, height: 13 * s).padding(.top, 6 * s)
            content
        }
        .frame(width: size.width, height: size.height)
        .foregroundStyle(.white)
    }

    @ViewBuilder private var content: some View {
        switch (place, step) {
        case (.home, 0): homeEditing
        case (.home, 1): homeMenu
        case (.home, 2): searchSheet
        case (.home, 3): gallerySheet
        case (.home, _): homeDone
        case (.lock, 0): lockCustomize
        case (.lock, 1): lockAddBox
        case (.lock, 2): lockList
        default: lockPick
        }
    }

    // Parts

    private func icons(dimmed: Bool = false, logoAt: Int = 6) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(28 * s), spacing: 0), count: 4), spacing: 14 * s) {
            ForEach(0..<8, id: \.self) { i in
                if i == logoAt {
                    Image("Logo").resizable().frame(width: 28 * s, height: 28 * s)
                        .clipShape(RoundedRectangle(cornerRadius: 7 * s, style: .continuous))
                } else {
                    RoundedRectangle(cornerRadius: 7 * s, style: .continuous).fill(.white.opacity(0.28))
                        .frame(width: 28 * s, height: 28 * s)
                }
            }
        }
        .frame(width: size.width - 24 * s)
        .opacity(dimmed ? 0.35 : 1)
    }

    private var touch: some View {
        Circle().fill(.white.opacity(0.22))
            .overlay(Circle().stroke(.white.opacity(0.8), lineWidth: 2))
            .frame(width: 32 * s, height: 32 * s)
    }

    private func pill(_ text: String, mark: Bool = false) -> some View {
        Text(text)
            .font(.system(size: 9 * s, weight: .semibold))
            .padding(.horizontal, 10 * s).padding(.vertical, 5 * s)
            .background(.white.opacity(0.2), in: Capsule())
            .overlay { if mark { GuideMark(radius: 20 * s).padding(-3 * s) } }
    }

    private func sheet<Content: View>(top: CGFloat, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 8 * s) {
            Capsule().fill(Color(hex: 0xC8C8CC)).frame(width: 24 * s, height: 3 * s)
            content()
            Spacer(minLength: 0)
        }
        .padding(.top, 6 * s).padding(.horizontal, 9 * s)
        .frame(width: size.width, height: size.height * (1 - top))
        .background(Color(hex: 0xF4F4F6), in: UnevenRoundedRectangle(topLeadingRadius: 18 * s, topTrailingRadius: 18 * s))
        .foregroundStyle(.black)
        .frame(maxHeight: .infinity, alignment: .bottom)
    }

    private var lemhaRow: some View {
        HStack(spacing: 7 * s) {
            Image("Logo").resizable().frame(width: 20 * s, height: 20 * s)
                .clipShape(RoundedRectangle(cornerRadius: 5 * s, style: .continuous))
            Text("Lemha").font(.system(size: 10 * s, weight: .semibold))
            Spacer(minLength: 0)
        }
    }

    private var widgetPreview: some View {
        let item = ContentStore.item(id: "q94_6") ?? .fallback
        return VStack(spacing: 3 * s) {
            Text(item.arabic).font(.arabic(11 * s)).lineLimit(1)
            if language != .ar, let tr = item.translation(language) {
                Text(tr).font(.system(size: 7.5 * s, design: .serif)).multilineTextAlignment(.center).lineLimit(2)
            }
            Text(item.shortSource(language)).font(.system(size: 6 * s, weight: .medium)).foregroundStyle(Color.lemhaGold)
        }
        .padding(8 * s)
        .frame(width: 140 * s)
        .background(Color.lemhaForest, in: RoundedRectangle(cornerRadius: 14 * s, style: .continuous))
        .foregroundStyle(Color.lemhaCreamFixed)
    }

    private var clock: some View {
        VStack(spacing: 0) {
            Text(Date.now.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(Locale(identifier: language.rawValue))))
                .font(.system(size: 9 * s, weight: .medium)).opacity(0.85)
            Text("9:41").font(.system(size: 40 * s, weight: .semibold, design: .rounded))
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    // Home

    private var homeEditing: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 18 * s) {
                HStack {
                    pill("+", mark: true)
                    Spacer()
                    pill(t("guide.done"))
                }
                icons()
            }
            .padding(.horizontal, 10 * s).padding(.top, 24 * s)
            touch.offset(y: size.height * 0.5)
        }
    }

    private var homeMenu: some View {
        ZStack(alignment: .topLeading) {
            icons(dimmed: true).padding(.top, 60 * s).frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: 0) {
                Text(t("guide.addWidget")).font(.system(size: 10 * s, weight: .semibold))
                    .padding(.horizontal, 10 * s).frame(maxWidth: .infinity, minHeight: 28 * s, alignment: .leading)
                    .overlay { GuideMark(radius: 8 * s).padding(2 * s) }
                Divider().overlay(.white.opacity(0.2))
                Text(t("guide.customize")).font(.system(size: 10 * s))
                    .padding(.horizontal, 10 * s).frame(maxWidth: .infinity, minHeight: 28 * s, alignment: .leading)
            }
            .frame(width: 118 * s)
            .background(Color(hex: 0x2A2D2C), in: RoundedRectangle(cornerRadius: 12 * s, style: .continuous))
            .padding(.leading, 10 * s).padding(.top, 26 * s)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var searchSheet: some View {
        sheet(top: 0.12) {
            HStack(spacing: 5 * s) {
                Image(systemName: "magnifyingglass").font(.system(size: 9 * s))
                Text("Lemha").font(.system(size: 10 * s))
                Spacer()
            }
            .padding(.horizontal, 8 * s).frame(height: 24 * s)
            .background(.white, in: Capsule())
            lemhaRow.padding(.horizontal, 6 * s).padding(.vertical, 5 * s)
                .overlay { GuideMark(radius: 8 * s) }
                .padding(.top, 4 * s)
        }
    }

    private var gallerySheet: some View {
        sheet(top: 0.12) {
            lemhaRow
            Text("Lemha").font(.system(size: 14 * s, weight: .bold)).padding(.top, 6 * s)
            Spacer(minLength: 0)
            widgetPreview
            Spacer(minLength: 0)
            Text(t("guide.addWidget"))
                .font(.system(size: 10 * s, weight: .semibold))
                .frame(maxWidth: .infinity, minHeight: 28 * s)
                .background(Color(hex: 0x0A84FF), in: Capsule())
                .foregroundStyle(.white)
                .overlay { GuideMark(radius: 20 * s).padding(-3 * s) }
                .padding(.bottom, 18 * s)
        }
    }

    private var homeDone: some View {
        VStack(spacing: 14 * s) {
            widgetPreview.padding(.top, 26 * s)
            icons()
        }
    }

    // Lock

    private var lockCustomize: some View {
        ZStack(alignment: .top) {
            clock.padding(.top, 28 * s)
            touch.offset(y: size.height * 0.48)
            pill(t("guide.customize"), mark: true)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 26 * s)
        }
    }

    private var addBox: some View {
        Text("+ " + t("guide.addWidgets").uppercased(with: Locale(identifier: language.rawValue)))
            .font(.system(size: 8 * s, weight: .semibold))
            .frame(width: size.width - 24 * s, height: 34 * s)
            .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 10 * s, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10 * s, style: .continuous).stroke(.white.opacity(0.5), lineWidth: 1))
    }

    private var lockAddBox: some View {
        ZStack(alignment: .top) {
            HStack {
                pill(t("guide.cancel"))
                Spacer()
                pill(t("guide.done"))
            }
            .padding(.horizontal, 10 * s).padding(.top, 8 * s)
            clock.padding(.top, 34 * s)
            addBox.overlay { GuideMark(radius: 10 * s).padding(-3 * s) }
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 54 * s)
        }
    }

    private var lockList: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 8 * s) {
                clock
                addBox
            }
            .padding(.top, 28 * s)
            sheet(top: 0.5) {
                Text(t("guide.addWidgets")).font(.system(size: 9 * s, weight: .semibold))
                ForEach(0..<2, id: \.self) { _ in
                    HStack(spacing: 7 * s) {
                        RoundedRectangle(cornerRadius: 5 * s).fill(Color(hex: 0xD1D1D6)).frame(width: 20 * s, height: 20 * s)
                        RoundedRectangle(cornerRadius: 3 * s).fill(Color(hex: 0xD1D1D6)).frame(width: 50 * s, height: 7 * s)
                        Spacer()
                    }
                }
                lemhaRow.padding(.horizontal, 5 * s).padding(.vertical, 4 * s)
                    .overlay { GuideMark(radius: 8 * s) }
            }
        }
    }

    private var lockPick: some View {
        ZStack(alignment: .top) {
            clock.padding(.top, 28 * s)
            sheet(top: 0.45) {
                lemhaRow
                Text("Lemha").font(.system(size: 13 * s, weight: .bold))
                HStack(spacing: 8 * s) {
                    Circle().fill(Color(hex: 0xB8B8BE)).frame(width: 26 * s, height: 26 * s)
                    RoundedRectangle(cornerRadius: 7 * s).fill(Color(hex: 0xB8B8BE)).frame(width: 62 * s, height: 26 * s)
                }
                .padding(5 * s)
                .overlay { GuideMark(radius: 9 * s) }
                .padding(.top, 8 * s)
            }
        }
    }
}
