import Foundation

/// One workout of one lift, as far as its standing goes. Read fresh from the logged sets, so an edited or deleted workout
/// counts as it is now.
public struct LiftEntry: Sendable, Equatable {
    public var start: Date
    public var sets: [LoggedSet]
    /// The reps the workout asked for (`LiftTargetStore`); nil: not known (older or edited workouts).
    public var target: Int?
    /// The athlete's own effort answer.
    public var rated: Bool
    /// The plan's own aim that day was to keep strength (`TrainingIntent.maintain`), not a guess from the season.
    public var keeping: Bool
    /// Lighter on purpose: a lighter week, a reduced day, easing back in.
    public var lighter: Bool

    public init(start: Date, sets: [LoggedSet], target: Int? = nil, rated: Bool = false, keeping: Bool = false, lighter: Bool = false) {
        self.start = start; self.sets = sets; self.target = target
        self.rated = rated; self.keeping = keeping; self.lighter = lighter
    }

    var weight: Double { ProgressionEngine.workingWeight(sets) }

    /// Estimated best, as the gym history reads it (`GymHistoryBuilder`).
    var best: Double {
        sets.map { set in
            let reps = Double(set.reps ?? 0), kg = set.weightKg ?? 0
            return kg > 0 ? kg * (1 + reps / 30) : reps
        }.max() ?? 0
    }

    /// Reps missing on a set at the working weight. nil: can't be known (no target, no weight, reps not written down).
    /// Fewer sets than planned isn't this: the athlete stopped, the weight says nothing.
    var missedReps: Bool? {
        guard let target, weight > 0 else { return nil }
        let working = sets.filter { ProgressionEngine.isSameWeight($0.weightKg ?? 0, weight) }.compactMap(\.reps)
        guard !working.isEmpty else { return nil }
        return working.contains { $0 < target }
    }
}

/// Where a lift stands, said only as far as the logs show it. It replaced "stalled", which called a weight held on purpose
/// a problem (Project Zero 3B, Dominik's decision 3). It describes; it changes nothing in the plan.
public enum LiftStanding: Sendable, Equatable {
    /// Too few workouts to say anything.
    case tooEarly(done: Int, needed: Int)
    /// Two weeks or more without it, just now or between the last workouts.
    case interrupted
    /// The plan's own aim was to keep strength in each of the last three workouts.
    case keepingStrength
    case goingUp
    /// Reps were missing in the last two workouts at this weight.
    case missingReps(kg: Double)
    /// New to lifting: steady practice is the point.
    case gettingSteady
    /// No new best lately, and not enough known to say more.
    case repeating
    /// No new best in the last three workouts, all of them rated and none lighter on purpose. Possible, never certain.
    case possiblePlateau

    public static let needed = 4
    static let breakDays = 14

    public static func of(_ entries: [LiftEntry], learning: Bool, today: Date, calendar: Calendar = .current) -> LiftStanding {
        let all = LiftEntry.byDay(entries, calendar: calendar)
        let normal = all.filter { !$0.lighter }
        guard normal.count >= needed, let last = all.last else { return .tooEarly(done: normal.count, needed: needed) }
        func days(_ a: Date, _ b: Date) -> Int {
            calendar.dateComponents([.day], from: calendar.startOfDay(for: a), to: calendar.startOfDay(for: b)).day ?? 0
        }
        let recent = Array(normal.suffix(3))
        let since = all.filter { $0.start >= recent[0].start }
        if days(last.start, today) >= breakDays || zip(since, since.dropFirst()).contains(where: { days($0.start, $1.start) >= breakDays }) {
            return .interrupted
        }
        if let kg = missedTwice(normal) { return .missingReps(kg: kg) }
        if (recent.map(\.best).max() ?? 0) > (normal.dropLast(3).map(\.best).max() ?? 0) + 0.01 { return .goingUp }
        if recent.allSatisfy(\.keeping) { return .keepingStrength }
        if learning { return .gettingSteady }
        if recent.allSatisfy(\.rated), !recent.contains(where: \.keeping), since.count == recent.count { return .possiblePlateau }
        return .repeating
    }

    /// The working weight the last two normal workouts both missed reps at.
    static func missedTwice(_ normal: [LiftEntry]) -> Double? {
        let two = normal.suffix(2)
        guard two.count == 2, let a = two.first, let b = two.last, a.missedReps == true, b.missedReps == true,
              ProgressionEngine.isSameWeight(a.weight, b.weight) else { return nil }
        return b.weight
    }

    public var title: String {
        switch self {
        case .tooEarly: "Too early to say"
        case .interrupted: "Back after a break"
        case .keepingStrength: "Keeping strength"
        case .goingUp: "Going up"
        case .missingReps: "Reps were missing"
        case .gettingSteady: "Getting steady"
        case .repeating: "Repeating the weight"
        case .possiblePlateau: "Maybe a plateau"
        }
    }

    /// One line on what it's read from. `weight` writes a weight in the athlete's unit.
    public func detail(weight: (Double) -> String) -> String {
        switch self {
        case .tooEarly(let done, let needed): tr("\(done) of \(needed) workouts in the last six weeks.")
        case .interrupted: tr("Two weeks or more without this lift. What came before says little about today.")
        case .keepingStrength: tr("Your plan's aim right now. The same weight is what it should look like.")
        case .goingUp: tr("A new best in your last three workouts.")
        case .missingReps(let kg): tr("Twice in a row at \(weight(kg)).")
        case .gettingSteady: tr("Clean, regular practice comes first. More weight can wait.")
        case .repeating: tr("No new best in your last three workouts. There isn't enough logged to say why.")
        case .possiblePlateau: tr("No new best in your last three workouts. ATHLE can't see why: sleep, stress, practice and technique all play a part.")
        }
    }
}

extension LiftEntry {
    /// One day is one workout (T13), oldest first.
    static func byDay(_ entries: [LiftEntry], calendar: Calendar) -> [LiftEntry] {
        Dictionary(grouping: entries.filter { !$0.sets.isEmpty }) { calendar.startOfDay(for: $0.start) }.values.compactMap { day in
            let inOrder = day.sorted { $0.start < $1.start }
            guard var whole = inOrder.last else { return nil }
            whole.sets = inOrder.flatMap(\.sets)
            whole.lighter = inOrder.contains(where: \.lighter)
            return whole
        }.sorted { $0.start < $1.start }
    }
}

/// "What was it?" after reps were missing twice in a row at the same weight. Optional, about one lift, and rare on purpose:
/// never after a single workout, once a week at most, four weeks of quiet for a lift that was asked about.
public enum LiftQuestion {
    public enum Answer: String, Sendable, CaseIterable {
        case tooHeavy, tired, hurt, noTime, wrongLog, other

        public var title: String {
            switch self {
            case .tooHeavy: "Too heavy"
            case .tired: "I was unusually tired"
            case .hurt: "Something hurt"
            case .noTime: "I ran out of time"
            case .wrongLog: "I recorded it incorrectly"
            case .other: "Something else"
            }
        }
    }

    public struct Ask: Sendable, Equatable {
        public let slug: String
        public let kg: Double
        /// The later of the two workouts.
        public let lastDay: Date
    }

    /// Asked while the workout is still fresh.
    static let freshDays = 2
    static let quietDays = 7
    static let liftQuietDays = 28

    /// `held`: pain, illness or a head injury is open. Then the reason is known, or training isn't the topic.
    public static func due(_ lifts: [String: [LiftEntry]], asked: [String: Date], held: Bool, today: Date,
                           calendar: Calendar = .current) -> Ask? {
        guard !held else { return nil }
        func days(_ from: Date) -> Int {
            calendar.dateComponents([.day], from: calendar.startOfDay(for: from), to: calendar.startOfDay(for: today)).day ?? 0
        }
        guard !asked.values.contains(where: { days($0) < quietDays }) else { return nil }
        let asks = lifts.compactMap { slug, entries -> Ask? in
            if let before = asked[slug], days(before) < liftQuietDays { return nil }
            let all = LiftEntry.byDay(entries, calendar: calendar)
            // The newest workout is one of the two: a lighter one since then has already answered it.
            guard let last = all.last, !last.lighter, (0...freshDays).contains(days(last.start)),
                  let kg = LiftStanding.missedTwice(all.filter { !$0.lighter }) else { return nil }
            return Ask(slug: slug, kg: kg, lastDay: last.start)
        }
        return asks.max { ($0.lastDay, $1.slug) < ($1.lastDay, $0.slug) }
    }

    /// The athlete's own next weight: the same or lighter, never heavier than what was missed, never below zero.
    public static func ownWeight(_ kg: Double, missedAt limit: Double) -> Double { min(max(0, kg), limit) }
}
