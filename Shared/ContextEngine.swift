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

    /// Tag of the short HadeethEnc hadiths in pool.json.
    static let hadeethTag = "hadeethenc"

    /// Themes that join the Ramadan selection without being limited to Ramadan like `ramadan` items are.
    static let ramadanThemes: Set<String> = ["quran", "vigil", "charity"]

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

    static func isRamadanItem(_ item: Item) -> Bool {
        item.tags.contains("ramadan") || !ramadanThemes.isDisjoint(with: item.tags)
    }

    static func nextBoundary(after date: Date, calendar: Calendar = .current) -> Date {
        boundaryHours
            .compactMap { calendar.nextDate(after: date, matching: DateComponents(hour: $0, minute: 0), matchingPolicy: .nextTime) }
            .min() ?? date.addingTimeInterval(3600 * 6)
    }

    /// Days since 1 January 2000 for the local date, so a date maps to the same number in every time zone.
    static func dayNumber(_ date: Date, calendar: Calendar = .current) -> Int {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = calendar.timeZone
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        let c = local.dateComponents([.year, .month, .day], from: date)
        guard let day = utc.date(from: DateComponents(year: c.year, month: c.month, day: c.day)),
              let start = utc.date(from: DateComponents(year: 2000, month: 1, day: 1)) else { return 0 }
        return Int((day.timeIntervalSince(start) / 86_400).rounded())
    }

    /// A fixed shuffle of `0..<n` for one seed (SplitMix64 + Fisher–Yates), identical on every device.
    private static func shuffled(_ n: Int, seed: UInt64) -> [Int] {
        var state = seed
        func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
        var order = Array(0..<n)
        for i in stride(from: n - 1, to: 0, by: -1) { order.swapAt(i, Int(next() % UInt64(i + 1))) }
        return order
    }

    /// Walks a shuffled copy of the pool one step per turn, so an item only comes back after the
    /// whole pool has been shown. Consecutive turns of the same stream never repeat an item.
    private static func pick(_ pool: [Item], turn: Int, stream: UInt64) -> Item {
        let n = pool.count
        guard n > 1 else { return pool[0] }
        let turn = max(turn, 0)
        let cycle = turn / n
        func order(_ cycle: Int) -> [Int] { shuffled(n, seed: UInt64(cycle) &* 1_000_003 &+ stream) }
        var current = order(cycle)
        if cycle > 0, current[0] == order(cycle - 1)[n - 1] { current.swapAt(0, 1) }
        return pool[current[turn % n]]
    }

    /// - Parameters:
    ///   - need: when set, every slot draws from items tagged with it.
    ///   - maxLength: narrows each pool to items short enough for a small surface (the lock screen).
    ///     When fewer than three fit, the three shortest of the pool are used instead.
    ///   - kind: limits the pool to one kind of text (widget content picker); ignored if nothing matches.
    static func item(at date: Date, need: Need? = Shared.activeNeed, kind: ContentKind = .mix, in items: [Item] = ContentStore.items,
                     maxLength: (length: (Item) -> Int, limit: Int)? = nil, calendar: Calendar = .current) -> Item {
        let kindItems = kind == .mix ? items : items.filter(kind.matches)
        let items = kindItems.isEmpty ? items : kindItems
        let slot = slot(at: date, calendar: calendar)
        let day = dayNumber(date, calendar: calendar)

        func fitting(_ pool: [Item]) -> [Item] {
            guard let maxLength else { return pool }
            return pool.filter { maxLength.length($0) <= maxLength.limit }
        }
        func narrow(_ pool: [Item]) -> [Item] {
            guard let maxLength else { return pool }
            let short = fitting(pool)
            if short.count >= 3 { return short }
            return Array(pool.sorted { maxLength.length($0) < maxLength.length($1) }.prefix(3))
        }

        if let need {
            let pool = narrow(items.filter { $0.tags.contains(need.tag) })
            if !pool.isEmpty { return pick(pool, turn: day * 4 + slot.rawValue, stream: 1) }
        }

        let special = specialTags(at: date)
        let allSpecial: Set<String> = ["friday", "ramadan"]

        // Friday/Ramadan items only appear on their own days.
        let base = items.filter { item in
            let own = Set(item.tags).intersection(allSpecial)
            return own.isEmpty || !own.isDisjoint(with: special)
        }

        // Special pools only take items that fit the surface: when none do (long Kahf verses on the
        // lock screen), the slot falls back to the regular pool instead of showing cut-off text.
        if special.contains("friday"), slot != .night {
            // Morning, day and evening of each Friday show Friday items.
            let pool = fitting(base.filter { $0.tags.contains("friday") })
            if !pool.isEmpty { return pick(pool, turn: (day / 7) * 3 + slot.rawValue, stream: 2) }
        } else if special.contains("ramadan"), slot == .morning || slot == .evening {
            // Suhur and iftar time during Ramadan.
            let pool = fitting(base.filter(isRamadanItem))
            if !pool.isEmpty { return pick(pool, turn: day * 2 + (slot == .morning ? 0 : 1), stream: 3) }
        }

        switch slot.tag {
        case let tag?:
            var pool = narrow(base.filter { $0.tags.contains(tag) || $0.tags.contains("general") })
            if pool.isEmpty { pool = narrow(base) }
            // The evening pool serves both the evening and the night slot.
            let turn = tag == "evening" ? day * 2 + (slot == .night ? 1 : 0) : day
            return pool.isEmpty ? Item.fallback : pick(pool, turn: turn, stream: tag == "evening" ? 4 : 5)
        case nil:
            // Daytime leaves out what the morning and evening pools draw from, so an item doesn't show twice a day.
            let daytime = base.filter { Set($0.tags).isDisjoint(with: ["morning", "evening", "general"]) }
            // Every other day the daytime slot shows a hadith from the HadeethEnc pool, so the few hundred
            // short hadiths don't crowd out the verses. Only full fits: when fewer than three fit, verses stay.
            let hadiths = fitting(daytime.filter { $0.tags.contains(hadeethTag) })
            if day % 2 == 1, hadiths.count >= 3 {
                return pick(hadiths, turn: day / 2, stream: 7)
            }
            var pool = narrow(daytime.filter { !$0.tags.contains(hadeethTag) })
            if pool.isEmpty { pool = narrow(base) }
            return pool.isEmpty ? Item.fallback : pick(pool, turn: day, stream: 6)
        }
    }

    /// Short label for why this item is showing: the need, the day, or the time of day.
    static func caption(at date: Date, item: Item, need: Need? = Shared.activeNeed, language: AppLanguage) -> String {
        if let need { return need.label(language) }
        let special = specialTags(at: date)
        if special.contains("ramadan"), isRamadanItem(item) { return L10n.t("ctx.ramadan", language) }
        if special.contains("friday"), item.tags.contains("friday") { return L10n.t("ctx.friday", language) }
        switch slot(at: date) {
        case .morning: return L10n.t("ctx.morning", language)
        case .evening, .night: return L10n.t("ctx.evening", language)
        case .day: return L10n.t("ctx.day", language)
        }
    }
}
