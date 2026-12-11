import SwiftUI
import WidgetKit

struct LemhaEntry: TimelineEntry {
    let date: Date
    let look: WidgetLook

    static func make(at date: Date) -> LemhaEntry { LemhaEntry(date: date, look: .make(at: date)) }
}

struct LemhaProvider: TimelineProvider {
    func placeholder(in context: Context) -> LemhaEntry {
        LemhaEntry(date: .now, look: WidgetLook(item: .fallback, lockItem: .fallback, caption: "", language: Shared.language,
                                                theme: .cream, homeArabic: true, textSize: .medium))
    }

    func getSnapshot(in context: Context, completion: @escaping (LemhaEntry) -> Void) {
        completion(.make(at: Shared.now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LemhaEntry>) -> Void) {
        #if DEBUG
        // A pinned debug date lies in the future, which WidgetKit won't show; render it as "now" instead.
        if Shared.now.timeIntervalSinceNow.magnitude > 60 {
            completion(Timeline(entries: [LemhaEntry(date: .now, look: .make(at: Shared.now))], policy: .never))
            return
        }
        #endif
        // A subscription that looks lapsed may have renewed while the app was closed: ask StoreKit first.
        if let expiry = Entitlements.storedExpiry, expiry <= Date() {
            Task {
                let state = await Entitlements.current()
                Entitlements.save(active: state.active, until: state.until)
                completion(timeline())
            }
        } else {
            completion(timeline())
        }
    }

    private func timeline() -> Timeline<LemhaEntry> {
        var entries = [LemhaEntry.make(at: Shared.now)]
        var cursor = Shared.now
        for _ in 0..<6 {
            cursor = ContextEngine.nextBoundary(after: cursor)
            entries.append(.make(at: cursor))
        }
        // Entries are built with today's Premium state, so stop at a subscription's expiry and rebuild there.
        if let expiry = Entitlements.storedExpiry, expiry < cursor {
            return Timeline(entries: entries.filter { $0.date < expiry }, policy: .after(expiry))
        }
        return Timeline(entries: entries, policy: .after(cursor))
    }
}

struct LemhaWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: LemhaEntry

    private var look: WidgetLook { entry.look }

    private var isLockScreen: Bool {
        [.accessoryCircular, .accessoryRectangular, .accessoryInline].contains(family)
    }

    var body: some View {
        let shown = isLockScreen || family == .systemSmall ? look.lockItem : look.item
        content
            .widgetURL(URL(string: "lemha://item/\(shown.id)"))
            .containerBackground(for: .widget) {
                if isLockScreen { Color.clear } else { WidgetBackground(look: look) }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryInline:
            Text(look.arabicOnly ? look.lockItem.arabic : look.lockItem.display(look.language))

        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Text("ل")
                    .font(.arabic(24, bold: true))
                    .overlay(alignment: .topLeading) {
                        Circle().frame(width: 5, height: 5).offset(x: -6, y: 8)
                    }
                    .widgetAccentable()
            }

        case .accessoryRectangular:
            LockRectangularLayout(look: look)

        case .systemMedium:
            HomeMediumLayout(look: look)

        default:
            HomeSmallLayout(look: look)
        }
    }
}

struct LemhaWidget: Widget {
    let kind = "LemhaWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LemhaProvider()) { entry in
            LemhaWidgetView(entry: entry)
        }
        .configurationDisplayName("Lemha")
        .description("Ayet ve hadis · Verse & hadith · آية وحديث")
        .supportedFamilies([.accessoryRectangular, .accessoryInline, .accessoryCircular, .systemSmall, .systemMedium])
    }
}

@main
struct LemhaWidgetBundle: WidgetBundle {
    var body: some Widget { LemhaWidget() }
}

private func previewLook(_ id: String, theme: WidgetTheme = .cream, homeArabic: Bool = true) -> WidgetLook {
    let item = ContentStore.item(id: id) ?? .fallback
    return WidgetLook(item: item, lockItem: item, caption: "Sabah için", language: .tr, theme: theme,
                      homeArabic: homeArabic, textSize: .medium)
}

#Preview(as: .accessoryRectangular) {
    LemhaWidget()
} timeline: {
    LemhaEntry(date: .now, look: previewLook("q94_6"))
    LemhaEntry(date: .now, look: previewLook("b6114"))
}

#Preview(as: .systemMedium) {
    LemhaWidget()
} timeline: {
    LemhaEntry(date: .now, look: previewLook("q13_28", theme: .night))
    LemhaEntry(date: .now, look: previewLook("b6114", theme: .sand, homeArabic: false))
}
