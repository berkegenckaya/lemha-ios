import SwiftUI
import WidgetKit

final class Favorites: ObservableObject {
    @Published private(set) var ids: Set<String>

    init() { ids = Set(Shared.defaults.stringArray(forKey: Shared.Key.favorites) ?? []) }

    func contains(_ id: String) -> Bool { ids.contains(id) }

    func toggle(_ id: String) {
        if ids.contains(id) { ids.remove(id) } else { ids.insert(id) }
        Shared.defaults.set(Array(ids), forKey: Shared.Key.favorites)
    }
}

@main
struct LemhaApp: App {
    @StateObject private var favorites = Favorites()
    @StateObject private var store = Store()
    @AppStorage(Shared.Key.language, store: Shared.defaults) private var languageRaw = ""
    @AppStorage(Shared.Key.onboarded, store: Shared.defaults) private var onboarded = false
    @State private var openedItem: Item?
    @Environment(\.scenePhase) private var scenePhase

    private var language: AppLanguage { AppLanguage(rawValue: languageRaw) ?? .system }

    init() {
        Store.configureRevenueCat()
        Self.styleNavigationBars()
        #if DEBUG
        // Screenshot hook: `-dbg_onboarded 1 -dbg_need patience -dbg_theme night -dbg_debugPremium 1 -dbg_language tr`.
        for key in [Shared.Key.onboarded, Shared.Key.need, Shared.Key.theme, Shared.Key.language, Shared.Key.homeArabic, Shared.Key.textSize, Shared.Key.fridayTheme, Shared.Key.ornament, Shared.Key.contentKind, "debugPremium"] {
            guard let value = UserDefaults.standard.string(forKey: "dbg_" + key) else { continue }
            if value == "1" || value == "0" {
                Shared.defaults.set(value == "1", forKey: key)
            } else {
                Shared.defaults.set(value, forKey: key)
            }
        }
        if let text = UserDefaults.standard.string(forKey: "dbg_date") {
            if text == "none" { Shared.defaults.removeObject(forKey: "debugDate") } else { Shared.defaults.set(text, forKey: "debugDate") }
            WidgetCenter.shared.reloadAllTimelines()
        }
        // `-dbg_shareOut /dir -dbg_shareItems q2_153,he4716 -dbg_language tr` renders post and story cards
        // and the Friday card for each item into the directory.
        if let dir = UserDefaults.standard.string(forKey: "dbg_shareOut") {
            let ids = (UserDefaults.standard.string(forKey: "dbg_shareItems") ?? "q2_153").split(separator: ",").map(String.init)
            func write(_ view: some View, _ size: CGSize, _ name: String) {
                let renderer = ImageRenderer(content: view)
                renderer.proposedSize = ProposedViewSize(size)
                renderer.scale = 1
                do { try renderer.uiImage?.pngData()?.write(to: URL(fileURLWithPath: dir + "/" + name + ".png")) } catch { NSLog("LEMHA share: \(error)") }
                NSLog("LEMHA share \(name): \(renderer.uiImage == nil ? "nil" : "ok")")
            }
            for id in ids {
                guard let item = LibraryStore.item(id: id) else { NSLog("LEMHA share: no item \(id)"); continue }
                for format in ShareFormat.allCases {
                    write(ShareCard(item: item, language: Shared.language, format: format), format.size, "\(id)_\(format)")
                    write(FridayGreetingCard(item: item, message: FridayGreetings.all(Shared.language)[1], language: Shared.language, format: format), format.size, "\(id)_friday_\(format)")
                }
            }
        }
        #endif
    }

    /// Newsreader titles in the app's ink color for every navigation bar.
    private static func styleNavigationBars() {
        func newsreader(_ size: CGFloat) -> UIFont {
            let base = UIFont(name: "Newsreader", size: size) ?? .systemFont(ofSize: size, weight: .semibold)
            // Newsreader is a variable font: set the weight axis ("wght") directly.
            let descriptor = base.fontDescriptor.addingAttributes([UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [0x7767_6874: 600]])
            return UIFont(descriptor: descriptor, size: size)
        }
        let ink = UIColor(Color.lemhaInk)
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.largeTitleTextAttributes = [.font: newsreader(36), .foregroundColor: ink]
        appearance.titleTextAttributes = [.font: newsreader(18), .foregroundColor: ink]
        let scrolled = UINavigationBarAppearance()
        scrolled.configureWithDefaultBackground()
        scrolled.backgroundColor = UIColor(Color.lemhaBackground).withAlphaComponent(0.92)
        scrolled.largeTitleTextAttributes = appearance.largeTitleTextAttributes
        scrolled.titleTextAttributes = appearance.titleTextAttributes
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().standardAppearance = scrolled
        UINavigationBar.appearance().compactAppearance = scrolled
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if onboarded {
                    RootView(language: language)
                } else {
                    OnboardingView(languageRaw: $languageRaw) { onboarded = true }
                }
            }
            .environmentObject(favorites)
            .environmentObject(store)
            .tint(.lemhaAccent)
            .preferredColorScheme(.dark)
            .onAppear {
                #if DEBUG
                if let id = UserDefaults.standard.string(forKey: "dbg_openItem") { openedItem = LibraryStore.item(id: id) }
                if UserDefaults.standard.bool(forKey: "dbg_paywall") { store.showPaywall = true }
                #endif
            }
            .onOpenURL { url in
                guard url.scheme == "lemha", url.host == "item" else { return }
                openedItem = LibraryStore.item(id: url.lastPathComponent)
            }
            .sheet(item: $openedItem) { item in
                DetailSheet(item: item, language: language)
                    .environmentObject(favorites)
            }
            .fullScreenCover(isPresented: $store.showPaywall) {
                PaywallView(language: language) { store.showPaywall = false }
                    .environmentObject(store)
            }
            .onChange(of: scenePhase) { _, phase in
                // Picks up a subscription that lapsed or renewed while the app was in the background.
                if phase == .active { Task { await store.refreshEntitlements() } }
            }
            .onChange(of: languageRaw) { _, _ in
                WidgetCenter.shared.reloadAllTimelines()
                if Shared.defaults.bool(forKey: Shared.Key.kehfReminder) { Task { await KehfReminder.schedule(language: language) } }
            }
        }
    }
}

struct RootView: View {
    let language: AppLanguage

    var body: some View {
        #if DEBUG
        if UserDefaults.standard.string(forKey: "dbg_screen") == "widgetEditor" {
            NavigationStack { WidgetEditorView(language: language) }
        } else {
            tabs
        }
        #else
        tabs
        #endif
    }

    // DEBUG screenshot hook: `-dbg_tab 1` opens the Library tab.
    @State private var tab = UserDefaults.standard.integer(forKey: "dbg_tab")

    private var tabs: some View {
        TabView(selection: $tab) {
            TodayView(language: language)
                .tabItem { Label(L10n.t("today", language), systemImage: "sun.max") }
                .tag(0)
            LibraryView(language: language)
                .tabItem { Label(L10n.t("library", language), systemImage: "books.vertical") }
                .tag(1)
            SettingsView(language: language)
                .tabItem { Label(L10n.t("settings", language), systemImage: "gearshape") }
                .tag(2)
        }
        .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
    }
}
