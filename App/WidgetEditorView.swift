import SwiftUI
import WidgetKit

/// In-app widget editor: live previews on top, theme / text size / Arabic options below.
struct WidgetEditorView: View {
    let language: AppLanguage
    @EnvironmentObject private var store: Store
    @AppStorage(Shared.Key.theme, store: Shared.defaults) private var themeRaw = WidgetTheme.cream.rawValue
    @AppStorage(Shared.Key.homeArabic, store: Shared.defaults) private var homeArabic = true
    @AppStorage(Shared.Key.textSize, store: Shared.defaults) private var textSizeRaw = TextSize.medium.rawValue
    @AppStorage(Shared.Key.need, store: Shared.defaults) private var needRaw = ""
    @AppStorage(Shared.Key.fridayTheme, store: Shared.defaults) private var fridayTheme = true

    private func t(_ key: String) -> String { L10n.t(key, language) }

    private var theme: WidgetTheme {
        let theme = WidgetTheme(rawValue: themeRaw) ?? .cream
        return theme.isPremium && !store.isPremium ? .cream : theme
    }

    /// Built from the same inputs the widget uses, so the preview matches what lands on screen.
    private var look: WidgetLook {
        WidgetLook.make(at: Shared.now, language: language, need: store.isPremium ? Need(rawValue: needRaw) : nil,
                        theme: WidgetLook.effectiveTheme(theme, at: Shared.now, fridayThemeOn: fridayTheme), homeArabic: homeArabic, textSize: TextSize(rawValue: textSizeRaw) ?? .medium)
    }

    var body: some View {
        Form {
            Group {
            Section {
                previews
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 12)], spacing: 12) {
                    ForEach(WidgetTheme.selectable) { option in
                        ThemeSwatch(theme: option, language: language, selected: option == theme,
                                    locked: option.isPremium && !store.isPremium, scheme: systemScheme) {
                            if option.isPremium && !store.isPremium {
                                store.showPaywall = true
                            } else {
                                themeRaw = option.rawValue
                            }
                        }
                    }
                }
                .padding(.vertical, 6)
            } header: {
                Text(t("themes.title"))
            } footer: {
                if WidgetLook.effectiveTheme(theme, at: Shared.now, fridayThemeOn: fridayTheme) != theme {
                    Text(t("friday.themeToday"))
                }
            }

            Section {
                Toggle(t("friday.theme"), isOn: $fridayTheme)
            } footer: {
                Text(t("friday.themeNote"))
            }

            Section {
                Picker(t("size.title"), selection: $textSizeRaw) {
                    ForEach(TextSize.allCases) { Text($0.label(language)).tag($0.rawValue) }
                }
                .pickerStyle(.segmented)
                Toggle(t("home.arabic"), isOn: $homeArabic)
            } header: {
                Text(t("preview.home"))
            } footer: {
                Text(t("home.arabicNote"))
            }

            Section {
                Text(t("lock.note")).font(.footnote).foregroundStyle(Color.lemhaMuted)
            } header: {
                Text(t("preview.lock"))
            }

            Section(t("widget.title")) {
                Label(t("widget.lock"), systemImage: "lock.iphone")
                Label(t("widget.home"), systemImage: "square.grid.2x2")
            }
            }
            .listRowBackground(Color.lemhaCard)
        }
        .scrollContentBackground(.hidden)
        .background(Color.lemhaBackground)
        .navigationTitle(t("widget.editor"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: themeRaw) { _, _ in reload() }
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

    private var previews: some View {
        VStack(spacing: 18) {
            // Lock Screen: a dark wallpaper with the system's white rendering.
            VStack(spacing: 10) {
                Text(Date.now.formatted(.dateTime.hour().minute().locale(Locale(identifier: language.rawValue))))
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

            HStack(alignment: .top, spacing: 14) {
                HomeSmallLayout(look: look)
                    .padding(16)
                    .frame(width: 158, height: 158)
                    .background(look.palette.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                Spacer(minLength: 0)
            }

            HomeMediumLayout(look: look)
                .padding(16)
                .frame(maxWidth: .infinity)
                .frame(height: 158)
                .background(look.palette.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
        }
        .padding(.vertical, 8)
        .environment(\.colorScheme, systemScheme)
    }
}
