import SwiftUI
import WidgetKit

/// In-app widget editor: live previews, then content, color × ornament, Friday look, text size and Arabic.
/// Premium options can be picked without Premium: the preview shows them and the widget keeps the free
/// look (`Shared.activeTheme` etc. fall back) until Premium is active.
struct WidgetEditorView: View {
    let language: AppLanguage
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Shared.Key.theme, store: Shared.defaults) private var themeRaw = WidgetTheme.cream.rawValue
    @AppStorage(Shared.Key.ornament, store: Shared.defaults) private var ornamentRaw = WidgetOrnament.sade.rawValue
    @AppStorage(Shared.Key.contentKind, store: Shared.defaults) private var kindRaw = ContentKind.mix.rawValue
    @AppStorage(Shared.Key.homeArabic, store: Shared.defaults) private var homeArabic = true
    @AppStorage(Shared.Key.textSize, store: Shared.defaults) private var textSizeRaw = TextSize.medium.rawValue
    @AppStorage(Shared.Key.need, store: Shared.defaults) private var needRaw = ""
    @AppStorage(Shared.Key.fridayTheme, store: Shared.defaults) private var fridayTheme = true

    private func t(_ key: String) -> String { L10n.t(key, language) }

    private var theme: WidgetTheme { WidgetTheme(rawValue: themeRaw) ?? .cream }
    private var ornament: WidgetOrnament { WidgetOrnament(rawValue: ornamentRaw) ?? .sade }
    private var kind: ContentKind { ContentKind(rawValue: kindRaw) ?? .mix }

    /// A picked option that only Premium puts on the widget.
    private var previewingLocked: Bool {
        !store.isPremium && (theme.isPremium || ornament.isPremium || kind.isPremium)
    }

    /// Built from the same inputs the widget uses (with the picks as chosen), so the preview matches the home screen.
    private var look: WidgetLook {
        let shownTheme = WidgetLook.effectiveTheme(theme, at: Shared.now, fridayThemeOn: fridayTheme)
        return WidgetLook.make(at: Shared.now, language: language, need: store.isPremium ? Need(rawValue: needRaw) : nil,
                               theme: shownTheme, ornament: WidgetLook.effectiveOrnament(ornament, theme: shownTheme), kind: kind,
                               homeArabic: homeArabic, textSize: TextSize(rawValue: textSizeRaw) ?? .medium)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                previews

                sectionTitle(t("widget.contentTitle"))
                card {
                    ForEach(Array(ContentKind.allCases.enumerated()), id: \.element) { index, option in
                        if index > 0 { divider }
                        contentRow(option)
                    }
                }
                note(t("widget.contentNote"))

                sectionTitle(t("colors.title"))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 12) {
                    ForEach(WidgetTheme.selectable) { option in
                        ThemeSwatch(theme: option, language: language, selected: option == theme,
                                    locked: option.isPremium && !store.isPremium, scheme: systemScheme) { themeRaw = option.rawValue }
                    }
                }

                sectionTitle(t("ornaments.title"))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(WidgetOrnament.allCases) { option in ornamentTile(option) }
                }
                if WidgetLook.effectiveTheme(theme, at: Shared.now, fridayThemeOn: fridayTheme) != theme {
                    note(t("friday.themeToday"))
                }

                card {
                    Toggle(t("friday.theme"), isOn: $fridayTheme).tint(.lemhaGold).editorRow()
                }
                note(t("friday.themeNote"))

                sectionTitle(t("preview.home"))
                card {
                    Picker(t("size.title"), selection: $textSizeRaw) {
                        ForEach(TextSize.allCases) { Text($0.label(language)).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                    .padding(12)
                    divider
                    Toggle(t("home.arabic"), isOn: $homeArabic).tint(.lemhaGold).editorRow()
                }
                note(t("home.arabicNote"))

                sectionTitle(t("preview.lock"))
                note(t("lock.note"))

                sectionTitle(t("widget.title"))
                card {
                    Label(t("widget.lock"), systemImage: "lock.iphone").font(.footnote).padding(16)
                    divider
                    Label(t("widget.home"), systemImage: "square.grid.2x2").font(.footnote).padding(16)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        // Pinned to the bottom so it shows right where the pick was made, not up by the previews off screen.
        .safeAreaInset(edge: .bottom) {
            if previewingLocked {
                lockedBanner
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.25), value: previewingLocked)
        .background(Color.lemhaBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: themeRaw) { _, _ in reload() }
        .onChange(of: ornamentRaw) { _, _ in reload() }
        .onChange(of: kindRaw) { _, _ in reload() }
        .onChange(of: homeArabic) { _, _ in reload() }
        .onChange(of: fridayTheme) { _, _ in reload() }
        .onChange(of: textSizeRaw) { _, _ in reload() }
    }

    private func reload() { WidgetCenter.shared.reloadAllTimelines() }

    /// The phone's own light/dark setting. The app itself always runs dark, but home widgets follow the system,
    /// and the cream theme has a light and a dark variant.
    private var systemScheme: ColorScheme {
        UIScreen.main.traitCollection.userInterfaceStyle == .dark ? .dark : .light
    }

    // MARK: Parts

    private var header: some View {
        HStack(spacing: 12) {
            Button { dismiss() } label: {
                Image(systemName: language.isRTL ? "chevron.right" : "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(width: 44, height: 44)
                    .background(Color.lemhaCard, in: Circle())
                    .foregroundStyle(Color.lemhaInk)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(t("back"))
            Text(t("widget.row"))
                .font(language == .ar ? .arabic(28, bold: true) : .newsreader(28, weight: .semibold))
                .foregroundStyle(Color.lemhaInk)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.top, 8)
    }

    private var previews: some View {
        VStack(spacing: 16) {
            // Lock Screen: a dark wallpaper with the system's white rendering.
            VStack(spacing: 10) {
                Text(Shared.now.formatted(.dateTime.hour().minute().locale(Locale(identifier: language.rawValue))))
                    .font(.system(size: 52, weight: .semibold, design: .rounded))
                LockRectangularLayout(look: look)
                    .frame(width: 172, height: 76)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .foregroundStyle(.white)
            .padding(.vertical, 22)
            .frame(maxWidth: .infinity)
            .background(
                LinearGradient(colors: [Color(hex: 0x23443A), Color(hex: 0x0E1A16)], startPoint: .top, endPoint: .bottom),
                in: RoundedRectangle(cornerRadius: 24, style: .continuous))

            HomeMediumLayout(look: look)
                .padding(16)
                .frame(maxWidth: .infinity)
                .frame(height: 158)
                .background { WidgetBackground(look: look) }
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: .black.opacity(0.3), radius: 10, y: 5)
                .environment(\.colorScheme, systemScheme)

            HStack(alignment: .top, spacing: 14) {
                HomeSmallLayout(look: look)
                    .padding(16)
                    .frame(width: 158, height: 158)
                    .background { WidgetBackground(look: look) }
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: .black.opacity(0.3), radius: 10, y: 5)
                    .environment(\.colorScheme, systemScheme)
                Text(t("widget.tapNote"))
                    .font(.caption)
                    .foregroundStyle(Color.lemhaMuted)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .frame(height: 158)
        }
        .padding(.top, 4)
    }

    private var lockedBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.fill").foregroundStyle(Color.lemhaGold)
            Text(t("widget.previewLocked"))
                .font(.footnote)
                .foregroundStyle(Color.lemhaCreamFixed)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(t("widget.unlock")) { store.showPaywall = true }
                .font(.footnote.weight(.semibold))
                .padding(.horizontal, 12)
                .frame(minHeight: 36)
                .background(Color.lemhaGold, in: Capsule())
                .foregroundStyle(Color.lemhaOnGold)
        }
        .padding(14)
        .heroSurface(radius: 18)
    }

    private func contentRow(_ option: ContentKind) -> some View {
        let on = option == kind
        return Button { kindRaw = option.rawValue } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(option.label(language)).font(.body.weight(.medium)).foregroundStyle(Color.lemhaInk)
                    Text(option.detail(language)).font(.caption).foregroundStyle(Color.lemhaMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(option.isPremium ? "Premium" : t("tier.free"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.lemhaAccent)
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(on ? Color.lemhaGold : Color(hex: 0x5E6B64))
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 60)
            .background(on ? Color.lemhaForest : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func ornamentTile(_ option: WidgetOrnament) -> some View {
        let on = option == ornament
        let tilePalette = ThemePalette(background: .lemhaCard, ink: .lemhaInk, muted: .lemhaMuted, accent: .lemhaGold)
        return Button { ornamentRaw = option.rawValue } label: {
            VStack(spacing: 6) {
                ZStack {
                    if option == .sade {
                        RoundedRectangle(cornerRadius: 6).stroke(Color.lemhaMuted).frame(width: 26, height: 26)
                    } else {
                        OrnamentLayer(ornament: option, palette: tilePalette)
                    }
                }
                .frame(width: 60, height: 60)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                Text(option.label(language)).font(.footnote.weight(.medium)).foregroundStyle(Color.lemhaInk)
                Text(option.isPremium ? "Premium" : t("tier.free")).font(.caption2).foregroundStyle(Color.lemhaMuted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(on ? Color.lemhaForest : Color.lemhaCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(on ? Color.lemhaGold : Color.lemhaCardBorder, lineWidth: on ? 1.5 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.label(language) + (option.isPremium && !store.isPremium ? ", Premium" : ""))
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var divider: some View { Rectangle().fill(Color.lemhaCardBorder).frame(height: 1) }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color.lemhaMuted)
            .padding(.horizontal, 8)
            .padding(.top, 8)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .lineSpacing(2)
            .foregroundStyle(Color.lemhaMuted)
            .padding(.horizontal, 8)
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) { content() }
            .foregroundStyle(Color.lemhaInk)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .plainSurface(radius: 20)
    }
}

private extension View {
    func editorRow() -> some View {
        padding(.horizontal, 16).frame(minHeight: 52)
    }
}
