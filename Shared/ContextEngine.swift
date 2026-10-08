import Foundation

/// Picks the item for a given moment. Deterministic: the app and the widget
/// always agree, and the same time slot shows the same item all day.
enum ContextEngine {
    enum Slot: Int, CaseIterable {
        case morning, day, evening, night

        var tag: String? {
            switch self {
            case .morning: "morning"
            case .evening, .night: "evening"
            case .day: nil
            }
        }
    }

    static let boundaryHours = [0, 5, 12, 17, 22]

    static func slot(at date: Date, calendar: Calendar = .current) -> Slot {
        switch calendar.component(.hour, from: date) {
        case 5..<12: .morning
        case 12..<17: .day
        case 17..<22: .evening
        default: .night
        }
    }

    /// Weekday numbering depends on the calendar, so Friday is always read from the Gregorian one (Sunday = 1).
    static func isFriday(_ date: Date, calendar: Calendar = .current) -> Bool {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        return gregorian.component(.weekday, from: date) == 6
    }

    static func isRamadan(_ date: Date) -> Bool {
        Calendar(identifier: .islamicUmmAlQura).component(.month, from: date) == 9
    }

    /// Tags that make today special (Friday, Ramadan).
    static func specialTags(at date: Date) -> Set<String> {
        var tags = Set<String>()
        if isFriday(date) { tags.insert("friday") }
        if isRamadan(date) { tags.insert("ramadan") }
        return tags
    }

    static func nextBoundary(after date: Date, calendar: Calendar = .current) -> Date {
        boundaryHours
            .compactMap { calendar.nextDate(after: date, matching: DateComponents(hour: $0, minute: 0), matchingPolicy: .nextTime) }
            .min() ?? date.addingTimeInterval(3600 * 6)
    }

    private static func hash(_ date: Date, _ slot: Slot, calendar: Calendar) -> UInt64 {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        let key = UInt64((c.year ?? 0) * 10_000 + (c.month ?? 0) * 100 + (c.day ?? 0)) * 10 + UInt64(slot.rawValue)
        return (key &* 11_400_714_819_323_198_485) >> 33
    }

    /// - Parameters:
    ///   - need: when set, every slot draws from items tagged with it.
    ///   - maxLength: narrows each pool to items short enough for a small surface (the lock screen).
    ///     When fewer than three fit, the three shortest of the pool are used instead.
    static func item(at date: Date, need: Need? = Shared.activeNeed, in items: [Item] = ContentStore.items,
                     maxLength: (length: (Item) -> Int, limit: Int)? = nil, calendar: Calendar = .current) -> Item {
        let slot = slot(at: date, calendar: calendar)
        let hash = hash(date, slot, calendar: calendar)

        func narrow(_ pool: [Item]) -> [Item] {
            guard let maxLength else { return pool }
            let short = pool.filter { maxLength.length($0) <= maxLength.limit }
            if short.count >= 3 { return short }
            return Array(pool.sorted { maxLength.length($0) < maxLength.length($1) }.prefix(3))
        }

        if let need {
            let pool = narrow(items.filter { $0.tags.contains(need.tag) })
            if !pool.isEmpty { return pool[Int(hash >> 1) % pool.count] }
        }

        let special = specialTags(at: date)
        let allSpecial: Set<String> = ["friday", "ramadan"]

        // Friday/Ramadan items only appear on their own days.
        let base = items.filter { item in
            let own = Set(item.tags).intersection(allSpecial)
            return own.isEmpty || !own.isDisjoint(with: special)
        }

        // On Friday every slot but the night shows a Friday item; on Ramadan days half of them show a Ramadan item.
        let fridayAllDay = special.contains("friday") && slot != .night
        if !special.isEmpty, fridayAllDay || hash % 2 == 0 {
            let pool = narrow(base.filter { !Set($0.tags).isDisjoint(with: special) })
            if !pool.isEmpty { return pool[Int(hash >> 1) % pool.count] }
        }

        var pool = narrow(base)
        if let tag = slot.tag {
            let fitting = narrow(base.filter { $0.tags.contains(tag) || $0.tags.contains("general") })
            if !fitting.isEmpty { pool = fitting }
        }
        return pool.isEmpty ? Item.fallback : pool[Int(hash >> 1) % pool.count]
    }

    /// Short label for why this item is showing: the need, the day, or the time of day.
    static func caption(at date: Date, item: Item, need: Need? = Shared.activeNeed, language: AppLanguage) -> String {
        if let need { return need.label(language) }
        let special = specialTags(at: date)
        if special.contains("ramadan"), item.tags.contains("ramadan") { return L10n.t("ctx.ramadan", language) }
        if special.contains("friday"), item.tags.contains("friday") { return L10n.t("ctx.friday", language) }
        switch slot(at: date) {
        case .morning: return L10n.t("ctx.morning", language)
        case .evening, .night: return L10n.t("ctx.evening", language)
        case .day: return L10n.t("ctx.day", language)
        }
    }
}
