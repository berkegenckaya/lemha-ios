import Foundation

/// Decides when to ask for an App Store rating: after the third favorite or on the fifth day the app
/// is opened, at most once per app version (iOS itself also caps the prompt at three times a year).
enum ReviewPrompt {
    private static let defaults = UserDefaults.standard

    /// Call when the Today screen appears. True on the fifth distinct day of use.
    static func noteActiveDay() -> Bool {
        let today = ContextEngine.dayNumber(Date())
        guard defaults.integer(forKey: "review.lastDay") != today else { return false }
        defaults.set(today, forKey: "review.lastDay")
        let days = defaults.integer(forKey: "review.days") + 1
        defaults.set(days, forKey: "review.days")
        return days >= 5 && claim()
    }

    /// Call after a favorite is added. True once the third one is in.
    static func noteFavoriteAdded(total: Int) -> Bool {
        total >= 3 && claim()
    }

    private static func claim() -> Bool {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        guard defaults.string(forKey: "review.askedVersion") != version else { return false }
        defaults.set(version, forKey: "review.askedVersion")
        return true
    }
}
