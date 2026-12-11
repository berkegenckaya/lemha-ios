import SwiftUI

/// First-run flow: welcome → source → timing → language → widget → paywall (dismissible).
struct OnboardingView: View {
    @Binding var languageRaw: String
    var onFinish: () -> Void

    @State private var step = 0

    private var language: AppLanguage { AppLanguage(rawValue: languageRaw) ?? .system }
    private func t(_ key: String) -> String { L10n.t(key, language) }

    var body: some View {
        Group {
            switch step {
            case 0: welcome
            case 1: page(index: 1, title: "ob.source.title", body: "ob.source.body") { sourceContent }
            case 2: page(index: 2, title: "ob.time.title", body: "ob.time.body") { timeContent }
            case 3: page(index: 3, title: "ob.lang.title", body: "ob.lang.body") { languageContent }
            case 4: page(index: 4, title: "ob.widget.title", body: nil, primary: "ob.widget.done", secondary: "ob.skip") { widgetContent }
            default: PaywallView(language: language, onClose: onFinish)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: step)
        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
        #if DEBUG
        // Screenshot hook: launch with `-obStep 3 -obLang ar`.
        .onAppear {
            let args = UserDefaults.standard
            if args.object(forKey: "obStep") != nil { step = args.integer(forKey: "obStep") }
            if let lang = args.string(forKey: "obLang") { languageRaw = lang }
        }
        #endif
    }

    private func next() { withAnimation { step += 1 } }

    // MARK: Welcome

    private var welcome: some View {
        VStack(spacing: 0) {
            Image("Logo")
                .resizable()
                .frame(width: 112, height: 112)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .shadow(color: .black.opacity(0.35), radius: 16, y: 12)
                .padding(.top, 150)
            Text("Lemha")
                .font(.newsreader(34, weight: .medium, relativeTo: .largeTitle))
                .padding(.top, 28)
            Text("لَمْحَة")
                .font(.arabic(22, relativeTo: .title3))
                .foregroundStyle(Color.lemhaGold)
            Spacer()
            Text(t("ob.welcome.title"))
                .font(.newsreader(36, weight: .medium, relativeTo: .largeTitle))
                .multilineTextAlignment(.center)
            Text(t("ob.welcome.body"))
                .font(.body)
                .foregroundStyle(Color(hex: 0xC9D3CC))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
                .padding(.top, 16)
            Spacer()
            Button(action: next) {
                Text(t("ob.start"))
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Color.lemhaGold, in: Capsule())
                    .foregroundStyle(Color.lemhaOnGold)
            }
            Text(t("ob.badges"))
                .font(.footnote)
                .foregroundStyle(Color(hex: 0xB9C4BC))
                .padding(.top, 16)
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 24)
        .foregroundStyle(Color.lemhaCreamFixed)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            ZStack {
                Color.lemhaForest.ignoresSafeArea()
                WelcomeArch(finial: true)
                    .stroke(Color.lemhaGold.opacity(0.55), lineWidth: 1.3)
                    .padding(.horizontal, 20)
                    .padding(.top, 18)
                    .padding(.bottom, 150)
                WelcomeArch(finial: false)
                    .stroke(Color.lemhaGold.opacity(0.2), lineWidth: 1)
                    .padding(.horizontal, 30)
                    .padding(.top, 30)
                    .padding(.bottom, 160)
            }
        }
    }

    // MARK: Shared page layout

    private func page<Content: View>(index: Int, title: String, body: String?, primary: String = "ob.next",
                                     secondary: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                ForEach(1...4, id: \.self) { i in
                    Capsule()
                        .fill(i <= index ? Color.lemhaAccent : Color(hex: 0xD8D2C4))
                        .frame(width: i == index ? 28 : 12, height: 4)
                }
            }
            .accessibilityHidden(true)
            .padding(.top, 24)

            Text(t(title))
                .font(.newsreader(34, weight: .medium, relativeTo: .largeTitle))
                .foregroundStyle(Color.lemhaInk)
                .padding(.top, 32)
            if let body {
                Text(t(body))
                    .font(.body)
                    .foregroundStyle(Color.lemhaMuted)
                    .padding(.top, 14)
            }

            content().padding(.top, 28)

            Spacer(minLength: 16)

            Button(action: next) {
                Text(t(primary))
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Color.lemhaGold, in: Capsule())
                    .foregroundStyle(Color.lemhaOnGold)
            }
            if let secondary {
                Button(t(secondary), action: next)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.lemhaAccent)
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.lemhaBackground.ignoresSafeArea())
    }

    // MARK: Page contents

    private var sourceContent: some View {
        VStack(alignment: .leading, spacing: 28) {
            let sample = ContentStore.item(id: "h16") ?? .fallback
            VStack(spacing: 14) {
                ArabicText(text: sample.arabic, size: 34)
                if let tr = sample.translation(language) {
                    Text(tr).font(.serif(.title3))
                }
                Text(sample.fullSource(language)).font(.footnote).foregroundStyle(Color.lemhaMuted)
                if let grade = sample.grade?.value(language) ?? sample.grade?.en {
                    Text(grade)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Color.lemhaAccent.opacity(0.14), in: Capsule())
                        .foregroundStyle(Color.lemhaAccent)
                }
            }
            .foregroundStyle(Color.lemhaInk)
            .multilineTextAlignment(.center)
            .padding(.vertical, 28).padding(.horizontal, 24)
            .frame(maxWidth: .infinity)
            .background(Color.lemhaCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.06), radius: 12, y: 6)

            VStack(alignment: .leading, spacing: 14) {
                ForEach(["ob.source.b1", "ob.source.b2", "ob.source.b3"], id: \.self) { key in
                    Label {
                        Text(t(key)).foregroundStyle(Color.lemhaInk)
                    } icon: {
                        Image(systemName: "checkmark").foregroundStyle(Color.lemhaAccent)
                    }
                    .font(.subheadline)
                }
            }
        }
    }

    private var timeContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            timeRow("ob.time.morning", "05–12", item: ContentStore.item(id: "q94_6"), dark: false)
            timeRow("ob.time.day", "12–17", item: ContentStore.item(id: "q65_3"), dark: false)
            timeRow("ob.time.evening", "17–22", item: ContentStore.item(id: "q13_28"), dark: true)
            HStack(spacing: 8) {
                ForEach(["ob.time.friday", "ob.time.ramadan"], id: \.self) { key in
                    Text(t(key))
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Color.lemhaInk)
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .overlay(Capsule().stroke(Color(hex: 0xCFC8B8)))
                }
            }
            .padding(.top, 4)
        }
    }

    private func timeRow(_ label: String, _ hours: String, item: Item?, dark: Bool) -> some View {
        let item = item ?? .fallback
        return HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(t(label)).font(.footnote.weight(.semibold))
                    .foregroundStyle(dark ? Color.lemhaGold : Color.lemhaAccent)
                Text(hours).font(.caption).foregroundStyle(dark ? Color(hex: 0xB9C4BC) : Color.lemhaMuted)
            }
            .frame(width: 64, alignment: .leading)
            VStack(alignment: .leading, spacing: 6) {
                if language == .ar {
                    ArabicText(text: item.arabic, size: 18, lineLimit: 2, alignment: .leading)
                } else {
                    Text(item.display(language)).font(.serif(.subheadline)).lineLimit(2)
                }
                Text(item.shortSource(language)).font(.caption)
                    .foregroundStyle(dark ? Color(hex: 0xB9C4BC) : Color.lemhaMuted)
            }
        }
        .foregroundStyle(dark ? Color.lemhaCreamFixed : Color.lemhaInk)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(dark ? Color.lemhaForest : Color.lemhaCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var languageContent: some View {
        VStack(spacing: 12) {
            ForEach(AppLanguage.allCases) { option in
                let isSelected = option == language
                Button { languageRaw = option.rawValue } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(option.label).font(.headline).foregroundStyle(Color.lemhaInk)
                            Text(t("ob.lang.\(option.rawValue)Hint")).font(.footnote).foregroundStyle(Color.lemhaMuted)
                        }
                        Spacer()
                        if isSelected {
                            Image(systemName: "checkmark").font(.headline).foregroundStyle(Color.lemhaAccent)
                        }
                    }
                    .padding(.horizontal, 18)
                    .frame(minHeight: 64)
                    .background(Color.lemhaCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(isSelected ? Color.lemhaAccent : .clear, lineWidth: 2))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    private var widgetContent: some View {
        VStack(alignment: .leading, spacing: 24) {
            let item = ContentStore.item(id: "q94_6") ?? .fallback
            VStack(spacing: 4) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: language.rawValue))))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color(hex: 0xC9D3CC))
                Text(Date.now.formatted(.dateTime.hour().minute().locale(Locale(identifier: language.rawValue))))
                    .font(.system(size: 64, weight: .semibold, design: .rounded))
                LockPreview(item: item, language: language)
                    .padding(.top, 14)
            }
            .foregroundStyle(Color.lemhaCreamFixed)
            .padding(.horizontal, 22).padding(.top, 22).padding(.bottom, 22)
            .frame(maxWidth: .infinity)
            .background(Color.lemhaForest, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(["ob.widget.s1", "ob.widget.s2", "ob.widget.s3"].enumerated()), id: \.offset) { i, key in
                    HStack(spacing: 12) {
                        Text("\(i + 1)")
                            .font(.footnote.weight(.semibold))
                            .frame(width: 26, height: 26)
                            .background(Color.lemhaAccent.opacity(0.14), in: Circle())
                            .foregroundStyle(Color.lemhaAccent)
                        Text(t(key)).font(.subheadline).foregroundStyle(Color.lemhaInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}

/// The mihrab arch of the canvas with its finial: sides go straight down to the bottom of the rect.
struct WelcomeArch: Shape {
    var finial: Bool

    func path(in r: CGRect) -> Path {
        let shoulder = r.minY + r.width * 0.42, apex = r.minY + 24
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: shoulder))
        p.addCurve(to: CGPoint(x: r.midX, y: apex), control1: CGPoint(x: r.minX, y: shoulder - r.width * 0.18), control2: CGPoint(x: r.midX - r.width * 0.3, y: apex + r.width * 0.14))
        p.addCurve(to: CGPoint(x: r.maxX, y: shoulder), control1: CGPoint(x: r.midX + r.width * 0.3, y: apex + r.width * 0.14), control2: CGPoint(x: r.maxX, y: shoulder - r.width * 0.18))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        if finial {
            p.move(to: CGPoint(x: r.midX, y: apex)); p.addLine(to: CGPoint(x: r.midX, y: apex - 14))
            p.addEllipse(in: CGRect(x: r.midX - 4, y: apex - 22, width: 8, height: 8))
        }
        return p
    }
}

/// Mimics the lock-screen rectangular widget inside the app.
struct LockPreview: View {
    let item: Item
    let language: AppLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            if language == .ar {
                ArabicText(text: item.arabic, size: 17, bold: true, lineLimit: 2, alignment: .leading)
            } else {
                Text(item.display(language)).font(.system(size: 15, weight: .medium, design: .serif)).lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(item.shortSource(language).uppercased())
                .font(.system(size: 10, weight: .semibold))
                .tracking(language == .ar ? 0 : 0.8)
                .opacity(0.7)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
