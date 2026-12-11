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
            Form {
                Group {
                Section {
                    if store.isPremium {
                        Label(t("premium.active"), systemImage: "checkmark.seal.fill")
                            .foregroundStyle(Color.lemhaAccent)
                    } else {
                        Button { store.showPaywall = true } label: {
                            HStack {
                                Label(t("premium.title"), systemImage: "sparkles")
                                Spacer()
                                Image(systemName: "chevron.forward").font(.footnote).foregroundStyle(Color.lemhaMuted)
                            }
                        }
                        Button(t("restore")) {
                            Task { if !(await store.restore()) { notice = t("restore.none") } }
                        }
                    }
                }

                Section(t("language")) {
                    Picker(t("language"), selection: Binding(
                        get: { AppLanguage(rawValue: languageRaw) ?? .system },
                        set: { languageRaw = $0.rawValue })
                    ) {
                        ForEach(AppLanguage.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section {
                    NavigationLink {
                        WidgetEditorView(language: language)
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(t("widget.editor"))
                                Text(t("widget.editorSub")).font(.footnote).foregroundStyle(Color.lemhaMuted)
                            }
                        } icon: {
                            Image(systemName: "rectangle.on.rectangle")
                        }
                    }
                }

                Section {
                    Toggle(t("kehf.reminder"), isOn: Binding(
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
                        }))
                } footer: {
                    Text(t(kehfDenied ? "kehf.denied" : "kehf.reminderNote"))
                }

                Section(t("about")) {
                    Text(t("privacy"))
                    Text(t("sources"))
                    Text(t("disclaimer"))
                    Link(t("privacyLink"), destination: Links.privacy)
                    Link(t("terms"), destination: Links.terms)
                }
                .font(.footnote)
                .foregroundStyle(Color.lemhaMuted)

                #if DEBUG
                Section("Developer") {
                    Toggle("Simulate Premium", isOn: $debugPremium)
                        .onChange(of: debugPremium) { _, on in store.setDebugPremium(on) }
                    Button("Show onboarding again") {
                        Shared.defaults.set(false, forKey: Shared.Key.onboarded)
                    }
                }
                #endif
                }
                .listRowBackground(Color.lemhaCard)
            }
            .scrollContentBackground(.hidden)
            .background(Color.lemhaBackground)
            .navigationTitle(t("settings"))
            .noticeAlert($notice, language: language)
        }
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
