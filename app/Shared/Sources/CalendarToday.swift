import Foundation

/// What the athlete's own calendar changed about today since they last saw it: a coach cancels practice at noon, and the
/// workout is another one at three. The plan follows by itself; this is the one line that says why.
/// The days after today have `PlanChanges`. Kept on this phone only, for one day.
public struct CalendarToday: Codable, Equatable, Sendable {
    public struct Slot: Codable, Hashable, Sendable {
        /// A game (or race, meet…), else a practice.
        public var isGame: Bool
        public var start: Date
        /// No clock time in the calendar.
        public var allDay: Bool

        public init(isGame: Bool, start: Date, allDay: Bool = false) {
            self.isGame = isGame
            self.start = start
            self.allDay = allDay
        }
    }

    public enum Change: Equatable, Sendable {
        case off(Slot), new(Slot), moved(from: Slot, to: Slot)
    }

    public var day: String
    /// Today as the athlete last saw it, per calendar. One connected since isn't in here and changes nothing.
    public var seen: [String: [Slot]]

    public init(day: String, seen: [String: [Slot]]) {
        self.day = day
        self.seen = seen
    }

    /// Oldest first, practice and game apart. What already began is over: nobody needs to hear about it.
    public func changes(to current: [String: [Slot]], now: Date = .now) -> [Change] {
        let both = Set(seen.keys).intersection(current.keys)
        return [false, true].flatMap { game -> [Change] in
            // The same practice in two calendars is one.
            func all(_ days: [String: [Slot]]) -> Set<Slot> { Set(both.flatMap { days[$0] ?? [] }.filter { $0.isGame == game }) }
            func sorted(_ slots: Set<Slot>) -> [Slot] { slots.sorted { $0.start < $1.start } }
            let was = all(seen), now_ = all(current)
            var gone = sorted(was.subtracting(now_)), added = sorted(now_.subtracting(was))
            var found: [Change] = []
            while let from = gone.first, let to = added.first {
                gone.removeFirst()
                added.removeFirst()
                if Self.ahead(from, now) || Self.ahead(to, now) { found.append(.moved(from: from, to: to)) }
            }
            return found + gone.filter { Self.ahead($0, now) }.map { .off($0) } + added.filter { Self.ahead($0, now) }.map { .new($0) }
        }
    }

    private static func ahead(_ slot: Slot, _ now: Date) -> Bool { slot.allDay || slot.start > now }

    /// "Practice at 4:00 PM is off today". `practice` and `event` are the sport's own words, with a capital.
    public static func line(_ change: Change, practice: String, event: String, time: (Date) -> String) -> String {
        func word(_ slot: Slot) -> String { slot.isGame ? event : practice }
        switch change {
        case .off(let slot):
            return slot.allDay ? tr("\(word(slot)) is off today") : tr("\(word(slot)) at \(time(slot.start)) is off today")
        case .new(let slot):
            return slot.allDay ? tr("New today: \(word(slot))") : tr("New today: \(word(slot)) at \(time(slot.start))")
        case .moved(let from, let to):
            if to.allDay { return tr("\(word(to)) has no time yet today") }
            return from.allDay ? tr("\(word(to)) is at \(time(to.start)) today")
                : tr("\(word(to)) is at \(time(to.start)) today, not \(time(from.start))")
        }
    }
}
