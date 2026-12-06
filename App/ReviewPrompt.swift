import Foundation
import WidgetKit

/// Decides when to ask for an App Store rating: the first time a Lemha widget is on a screen, after the
/// second favorite, or on the third day the app is opened. At most once per app version (iOS itself
/// also caps the prompt at three times a year).
enum ReviewPrompt {
    private static let defaults = UserDefaults.standard

    /// Call when the Today screen appears. True on the third distinct day of use.
    static func noteActiveDay() -> Bool {
        let today = ContextEngine.dayNumber(Date())
        guard defaults.integer(forKey: "review.lastDay") != today else { return false }
        defaults.set(today, forKey: "review.lastDay")
        let days = defaults.integer(forKey: "review.days") + 1
        defaults.set(days, forKey: "review.days")
        return days >= 3 && claim()
    }

    /// Call after a favorite is added. True once the second one is in.
    static func noteFavoriteAdded(total: Int) -> Bool {
        total >= 2 && claim()
    }

    /// Call when the app becomes active. True the first time a Lemha widget is found on a screen,
    /// which is the moment the app has clearly delivered what it promises.
    static func noteWidgetInstalled() async -> Bool {
        guard !defaults.bool(forKey: "review.widgetSeen") else { return false }
        let widgets: [WidgetInfo] = await withCheckedContinuation { done in
            WidgetCenter.shared.getCurrentConfigurations { result in done.resume(returning: (try? result.get()) ?? []) }
        }
        guard !widgets.isEmpty else { return false }
        defaults.set(true, forKey: "review.widgetSeen")
        return claim()
    }

    private static func claim() -> Bool {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        guard defaults.string(forKey: "review.askedVersion") != version else { return false }
        defaults.set(version, forKey: "review.askedVersion")
        return true
    }
}
