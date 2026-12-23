import Foundation

/// "How was today?" (#40, F032 to F041, canon 3.3): which pages the evening has, what of it is already answered, and what
/// stands at its end. Foundation only (harness: `EveningPagesTests`); `ReflectionSheet` draws it.
public struct EveningPages: Sendable, Equatable {
    public enum Step: String, Codable, Sendable, Hashable, CaseIterable { case did, game, practice, ownWorkout, body, nextWeek, note }

    /// A row of "What did you do today?". A workout ATHLE knows is ticked already and isn't one of them.
    public enum Did: String, Codable, Sendable, CaseIterable, Identifiable {
        case practice, game, ownWorkout, nothing
        public var id: String { rawValue }
    }

    /// The day as the app knows it.
    public var practice = false
    public var game = false
    public var workout = false
    /// The athlete told their practice days, or that they train on their own (`PracticeSchedule.isSet`).
    public var practiceDaysKnown = false
    /// Sunday from the first full week on, and next week isn't known to be busy.
    public var asksNextWeek = false
    public var did: Set<Did> = []
    /// A game on the bench has no "one thing for next time".
    public var played = true

    public init() {}

    /// Only when ATHLE can't know: practice days never told, no practice and no game known.
    public var asksDid: Bool { !practiceDaysKnown && !practice && !game }

    public var steps: [Step] {
        // A Sunday nothing happened on asks its one question (Home's card promises exactly that).
        if asksNextWeek, !asksDid, !practice, !game, !workout { return [.nextWeek] }
        var steps: [Step] = asksDid ? [.did] : []
        if game || did.contains(.game) {
            steps.append(.game)
            if played { steps.append(.note) }
        }
        if practice || did.contains(.practice) { steps.append(.practice) }
        if did.contains(.ownWorkout) { steps.append(.ownWorkout) }
        return steps + [.body]
    }

    /// Where a half-answered evening goes on: the first page that wasn't left with Next or Skip.
    public func resume(passed: Set<Step>) -> Step { steps.first { !passed.contains($0) } ?? steps.first ?? .body }

    /// "Nothing" stands alone; anything else takes it away.
    public static func tapped(_ row: Did, in did: Set<Did>) -> Set<Did> {
        if row == .nothing { return did.contains(.nothing) ? [] : [.nothing] }
        return did.symmetricDifference([row]).subtracting([.nothing])
    }

    /// Something that starts later today isn't asked about yet.
    public static func isAhead(startMinute: Int?, nowMinute: Int, isToday: Bool) -> Bool {
        guard isToday, let startMinute, startMinute > 0 else { return false }
        return startMinute > nowMinute
    }
}

/// An evening begun and not finished: every answer is kept with Next and when the page is closed, and it goes on where it
/// stopped. A key of its own beside the finished evenings, so an older version simply doesn't see it.
public struct EveningDraft: Codable, Sendable, Equatable {
    /// YYYY-MM-DD
    public var day: String
    public var passed: [String] = []
    public var did: [String]?
    public var hardness: Int?
    public var body: Int?
    public var practice: Int?
    public var wentWell: [String]?
    public var needsWork: [String]?

    public init(day: String) { self.day = day }

    public var passedSteps: Set<EveningPages.Step> { Set(passed.compactMap(EveningPages.Step.init)) }
    public var didRows: Set<EveningPages.Did> { Set((did ?? []).compactMap(EveningPages.Did.init)) }

    static let key = "mindset.eveningDraft"

    public static func load(day: String, _ defaults: UserDefaults = .standard) -> EveningDraft? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(EveningDraft.self, from: $0) }.flatMap { $0.day == day ? $0 : nil }
    }

    public func save(_ defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }

    public static func clear(day: String, _ defaults: UserDefaults = .standard) {
        if load(day: day, defaults) != nil { defaults.removeObject(forKey: key) }
    }

    /// What tomorrow's plan may read of it (`MindsetStore.yesterdaySignal`).
    public var signal: EveningSignal? { hardness == nil && body == nil ? nil : EveningSignal(hardness: hardness, body: body) }
}

/// "One thing for next time?" (F041): one field, the nine areas behind "Need ideas?", and what went well as a link. Stored
/// under the same English keys as always, only the words on screen are plainer.
public enum EveningNote {
    /// Went well stands open by itself for athletes who finish most evenings, not in their first ten and not at the starting level.
    public static func wentWellOpen(finishedDays: [String], today: String, startingLevel: Bool) -> Bool {
        let earlier = Set(finishedDays).filter { $0 < today }
        guard !startingLevel, earlier.count >= 10 else { return false }
        let since = ReflectionInsight.dayKey(14, before: today)
        return earlier.filter { $0 >= since }.count >= 8
    }

    /// The word on screen for a stored area.
    public static func title(_ area: String, team: Bool) -> String {
        switch area {
        case "Decisions": "Good choices"
        case "Communication": team ? "Talking to teammates" : "Communication"
        case "Recovery": "Rest"
        default: area
        }
    }
}

/// The last page: tomorrow, in one line. "Lighter" only when the saved plan really got shorter tonight (F036).
public enum EveningEnd {
    public struct Day: Sendable, Equatable {
        public var title: String
        public var minutes: Int?
        public var isWorkout: Bool
        public init(title: String, minutes: Int?, isWorkout: Bool) {
            self.title = title
            self.minutes = minutes
            self.isWorkout = isWorkout
        }
    }

    public static func isLighter(before: Day?, after: Day?) -> Bool {
        guard let before, let after, before.isWorkout, after.isWorkout, let was = before.minutes, let now = after.minutes else { return false }
        return now > 0 && now < was
    }

    public static func line(before: Day?, after: Day?) -> String? {
        guard let after else { return nil }
        guard after.isWorkout, let minutes = after.minutes, minutes > 0 else { return tr("Tomorrow: \(after.title).") }
        return isLighter(before: before, after: after) ? tr("Tomorrow is lighter now: \(after.title), \(minutes) min.")
            : tr("Tomorrow: \(after.title), \(minutes) min.")
    }
}
