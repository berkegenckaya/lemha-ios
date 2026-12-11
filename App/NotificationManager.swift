import UserNotifications

/// Weekly Friday reminder to read Surat al-Kahf. Local only: nothing leaves the device.
enum KehfReminder {
    private static let id = "kehf.friday"

    /// Asks for permission when needed, then schedules every Friday at 09:00. Returns whether it is scheduled.
    @discardableResult
    static func enable(language: AppLanguage) async -> Bool {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return false }
        await schedule(language: language)
        return true
    }

    static func disable() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    /// Replaces the pending request, so it also serves language changes.
    static func schedule(language: AppLanguage) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])

        let content = UNMutableNotificationContent()
        content.title = L10n.t("kehf.notif.title", language)
        content.body = L10n.t("kehf.notif.body", language)
        content.sound = .default

        // Gregorian weekday 6 is Friday whatever calendar the device uses.
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(calendar: Calendar(identifier: .gregorian), hour: 9, minute: 0, weekday: 6), repeats: true)
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}

/// One local notification two days before a free trial ends, as the paywall promises. Local only.
enum TrialReminder {
    private static let id = "trial.ending"

    /// Asks for permission, then schedules the reminder `trialDays - 2` days from now at the current time of day.
    static func schedule(trialDays: Int, price: String, language: AppLanguage) async {
        guard trialDays > 2 else { return }
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }
        let content = UNMutableNotificationContent()
        content.title = L10n.t("trial.notif.title", language)
        content.body = L10n.t("trial.notif.body", language).replacingOccurrences(of: "%@", with: price)
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(trialDays - 2) * 86_400, repeats: false)
        center.removePendingNotificationRequests(withIdentifiers: [id])
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
