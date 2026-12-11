import SwiftUI
import WidgetKit

struct SettingsView: View {
    let language: AppLanguage
    @EnvironmentObject private var store: Store
    @AppStorage(Shared.Key.language, store: Shared.defaults) private var languageRaw = ""
    @AppStorage(Shared.Key.kehfReminder, store: Shared.defaults) private var kehfReminder = false
    @State private var kehfDenied = false
    @State private var notice: String?
    #if DEBUG
    @AppStorage("debugPremium", store: Shared.defaults) private var debugPremium = false
    #endif

    private func t(_ key: String) -> String { L10n.t(key, language) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(t("settings"))
                        .font(language == .ar ? .arabic(34, bold: true, relativeTo: .largeTitle) : .newsreader(36, weight: .semibold, relativeTo: .largeTitle))
                        .foregroundStyle(Color.lemhaInk)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.horizontal, 8)
                        .padding(.bottom, 4)

                    premium

                    card {
                        HStack {
                            Text(t("language"))
                            Spacer()
                            Menu {
                                Picker(t("language"), selection: Binding(
                                    get: { AppLanguage(rawValue: languageRaw) ?? .system },
                                    set: { languageRaw = $0.rawValue })
                                ) {
                                    ForEach(AppLanguage.allCases) { Text($0.label).tag($0) }
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text((AppLanguage(rawValue: languageRaw) ?? .system).label)
                                    Image(systemName: "chevron.up.chevron.down").font(.caption2)
                                }
                                .foregroundStyle(Color.lemhaMuted)
                            }
                        }
                        .row()
                        divider
                        NavigationLink {
                            WidgetEditorView(language: language)
                        } label: {
                            HStack {
                                Text(t("widget.row"))
                                Spacer()
                                Text(t("widget.rowDetail")).foregroundStyle(Color.lemhaMuted)
                                Image(systemName: "chevron.forward").font(.footnote).foregroundStyle(Color.lemhaMuted)
                            }
                            .row()
                        }
                        .buttonStyle(.plain)
                        divider
                        Toggle(t("kehf.reminder"), isOn: kehfBinding)
                            .tint(.lemhaGold)
                            .row()
                    }
                    Text(t(kehfDenied ? "kehf.denied" : "kehf.reminderNote"))
                        .font(.caption)
                        .foregroundStyle(Color.lemhaMuted)
                        .padding(.horizontal, 8)
                        .padding(.top, -6)

                    sectionTitle(t("sources.title"))
                    card {
                        source("src.quran", "src.quranName", "tanzil.net")
                        divider
                        source("src.meal", "src.mealName", t("src.mealMeta"))
                        divider
                        source("tafsir", "src.tafsirName", t("src.tafsirMeta"))
                        divider
                        source("src.hadith", "src.hadithName", t("src.hadithMeta"))
                        divider
                        source("src.fonts", nil, t("src.fontsMeta"), name: "Amiri · Newsreader")
                        divider
                        Text(t("src.note"))
                            .font(.caption)
                            .lineSpacing(2)
                            .foregroundStyle(Color.lemhaMuted)
                            .padding(16)
                    }

                    card {
                        Link(destination: Links.privacy) { Text(t("privacyLink")).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading) }
                            .padding(.horizontal, 16)
                        divider
                        Link(destination: Links.terms) { Text(t("terms")).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading) }
                            .padding(.horizontal, 16)
                        divider
                        VStack(alignment: .leading, spacing: 8) {
                            Text(t("privacy"))
                            Text(t("disclaimer"))
                        }
                        .font(.caption)
                        .lineSpacing(2)
                        .foregroundStyle(Color.lemhaMuted)
                        .padding(16)
                    }
                    .foregroundStyle(Color.lemhaInk)

                    #if DEBUG
                    sectionTitle("Developer")
                    card {
                        Toggle("Simulate Premium", isOn: $debugPremium)
                            .onChange(of: debugPremium) { _, on in store.setDebugPremium(on) }
                            .row()
                        divider
                        Button("Show onboarding again") {
                            Shared.defaults.set(false, forKey: Shared.Key.onboarded)
                        }
                        .row()
                    }
                    #endif
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background(Color.lemhaBackground.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .noticeAlert($notice, language: language)
        }
    }

    @ViewBuilder private var premium: some View {
        if store.isPremium {
            Label(t("premium.active"), systemImage: "checkmark.seal.fill")
                .font(.headline)
                .foregroundStyle(Color.lemhaAccent)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .heroSurface(radius: 22)
        } else {
            VStack(spacing: 0) {
                Button { store.showPaywall = true } label: {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Eyebrow(text: "Premium", language: language)
                            Text(t("premium.card"))
                                .font(.newsreader(20, weight: .semibold))
                                .foregroundStyle(Color.lemhaCreamFixed)
                            Text(t("premium.cardSub"))
                                .font(.footnote)
                                .foregroundStyle(Color.lemhaHeroMuted)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer()
                        Image(systemName: language.isRTL ? "chevron.left" : "chevron.right")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.lemhaGold)
                    }
                    .padding(18)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Button(t("restore")) {
                    Task { if !(await store.restore()) { notice = t("restore.none") } }
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(Color.lemhaHeroMuted)
                .frame(maxWidth: .infinity, minHeight: 44)
                .overlay(alignment: .top) { Rectangle().fill(Color.lemhaCreamFixed.opacity(0.14)).frame(height: 1) }
            }
            .heroSurface(radius: 22)
        }
    }

    private var kehfBinding: Binding<Bool> {
        Binding(
            get: { kehfReminder },
            set: { on in
                kehfDenied = false
                if on {
                    Task {
                        let granted = await KehfReminder.enable(language: language)
                        kehfReminder = granted
                        kehfDenied = !granted
                    }
                } else {
                    kehfReminder = false
                    KehfReminder.disable()
                }
            })
    }

    private var divider: some View { Rectangle().fill(Color.lemhaCardBorder).frame(height: 1) }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color.lemhaMuted)
            .padding(.horizontal, 8)
            .padding(.top, 6)
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) { content() }
            .foregroundStyle(Color.lemhaInk)
            .plainSurface(radius: 20)
    }

    private func source(_ what: String, _ nameKey: String?, _ meta: String, name: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(t(what)).font(.caption.weight(.semibold)).foregroundStyle(Color.lemhaSection)
            Text(name ?? nameKey.map(t) ?? "").font(.subheadline)
            Text(meta).font(.caption).foregroundStyle(Color.lemhaMuted)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private extension View {
    func row() -> some View {
        font(.body)
            .padding(.horizontal, 16)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
    }
}

struct ThemeSwatch: View {
    let theme: WidgetTheme
    let language: AppLanguage
    let selected: Bool
    let locked: Bool
    /// Light or dark variant of the swatch, matching the home screen rather than the app.
    var scheme: ColorScheme = .light
    var action: () -> Void

    var body: some View {
        let p = theme.palette
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack(alignment: .topTrailing) {
                    VStack(spacing: 2) {
                        Text("ل").font(.arabic(26, bold: true))
                        Rectangle().fill(p.accent).frame(width: 18, height: 2)
                    }
                    .foregroundStyle(p.ink)
                    .frame(maxWidth: .infinity, minHeight: 64)
                    .background(p.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .environment(\.colorScheme, scheme)
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(selected ? Color.lemhaAccent : Color.lemhaCardBorder, lineWidth: selected ? 2.5 : 1))

                    if locked {
                        Image(systemName: "lock.fill")
                            .font(.caption2)
                            .foregroundStyle(p.muted)
                            .padding(6)
                    }
                }
                Text(theme.label(language))
                    .font(.caption.weight(selected ? .semibold : .regular))
                    .foregroundStyle(Color.lemhaInk)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(theme.label(language) + (locked ? ", " + L10n.t("premium.locked", language) : ""))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
