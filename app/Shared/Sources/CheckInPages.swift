import Foundation

/// The morning check-in on three pages (#40, F055, canon 3.3): the words of its rows and what it says at the end.
/// Foundation only (harness: `CheckInPagesTests`). The values are the ones every earlier version stored; only the words
/// are new.
public enum CheckInWords {
    public static let sleepHours = [
        CheckInOption("Under 6 h", 5.5), CheckInOption("6–7 h", 6.5), CheckInOption("7–8 h", 7.5),
        CheckInOption("8–9 h", 8.5), CheckInOption("9 h +", 9.5), CheckInOption("Not sure", 0),
    ]
    public static let sleepQuality = [CheckInOption("Badly", 1), CheckInOption("OK", 3), CheckInOption("Good", 4), CheckInOption("Great", 5)]
    public static let energy = [CheckInOption("Low", 1), CheckInOption("OK", 3), CheckInOption("Good", 4), CheckInOption("Great", 5)]
    /// 5 is the most sore.
    public static let soreness = [CheckInOption("None", 1), CheckInOption("A little", 2), CheckInOption("Sore", 3), CheckInOption("Very sore", 5)]
    /// 5 is the most stressed.
    public static let stress = [CheckInOption("Calm", 1), CheckInOption("A bit", 2), CheckInOption("Stressed", 4), CheckInOption("Very stressed", 5)]
}

/// What the check-in's last page says: the first true line from the top, so nobody who is sick reads "Train as planned"
/// (B067). Only what the athlete said or a watch measured is ever named; an answer filled in as the usual is nil here.
public struct CheckInResult: Sendable, Equatable {
    public enum Kind: Sendable, Equatable { case held, pain, unsure, easingBack, veryLow, lower, day, asPlanned }

    public struct Said: Sendable, Equatable {
        /// Measured, or the band the athlete tapped (nil: neither).
        public var hours: Double?
        public var quality: Int?
        public var energy: Int?
        public var soreness: Int?
        public var stress: Int?
        /// A usual to compare with exists (from the fourth answered morning).
        public var hasUsual: Bool

        public init(hours: Double? = nil, quality: Int? = nil, energy: Int? = nil, soreness: Int? = nil, stress: Int? = nil, hasUsual: Bool = false) {
            self.hours = hours
            self.quality = quality
            self.energy = energy
            self.soreness = soreness
            self.stress = stress
            self.hasUsual = hasUsual
        }
    }

    public struct Workout: Sendable, Equatable {
        public var title: String
        public var minutes: Int
        /// Its length before the check-in, only when that was another one.
        public var was: Int?
    }

    public let kind: Kind
    /// Both already in the athlete's language.
    public let title: String
    public let line: String
    /// nil: nothing to open, the page only has Done.
    public let workout: Workout?

    /// `readiness`: the engine's own word for the day with its reason. `belowUsual`: the check-in is under the athlete's own line.
    public static func make(_ f: DayFacts, said: Said, readiness: (level: TodayReadiness, reason: String)?, belowUsual: Bool,
                            minutesBefore: Int?) -> CheckInResult {
        for state in [NowCard.State.paused, .sick, .strongPain] {
            if let card = NowCard.card(state, f) { return CheckInResult(kind: .held, title: card.title, line: card.line, workout: nil) }
        }
        let workout = NowCard.pending(f).map { now in
            Workout(title: AppLanguage.t(now.title), minutes: now.minutes, was: minutesBefore == now.minutes ? nil : minutesBefore)
        }
        func result(_ kind: Kind, _ title: String, _ line: String) -> CheckInResult {
            CheckInResult(kind: kind, title: title, line: line, workout: workout)
        }
        func day() -> CheckInResult {
            let card = NowCard.decide(f)
            return result(.day, card.title, card.line)
        }
        if f.pain.any {
            guard workout != nil else { return day() }
            return result(.pain, tr("Your workout leaves out what hurts"), tr("Stop anything that hurts."))
        }
        if f.illness == .unsure { return result(.unsure, tr("Light today"), tr("Tell a coach, athletic trainer or parent how you feel.")) }
        if f.isJustBack, let card = NowCard.card(.easyDays, f) { return result(.easingBack, card.title, card.line) }
        if f.cantTrain || f.workoutDone { return day() }

        switch readiness?.level {
        case .recovery?:
            let reasons = low(said)
            return result(.veryLow, tr("Take it easy today"), reasons.isEmpty ? lower(said, readiness?.reason, belowUsual) : reasons.joined(separator: " · "))
        case .reduced?:
            return result(.lower, tr("Go lighter today"), lower(said, readiness?.reason, belowUsual))
        default:
            break
        }
        // A game, practice still ahead, or no workout: the day in Home's own words.
        let practiceAhead = f.practice.map { !$0.answered && ($0.start ?? NowCard.evening) > f.minute } ?? false
        if !f.games.isEmpty || practiceAhead || workout == nil { return day() }
        return result(.asPlanned, tr("Train as planned"), tr("Your answers fit the plan."))
    }

    /// What was low, in the athlete's own answers.
    static func low(_ said: Said) -> [String] {
        var list: [String] = []
        if let hours = said.hours, hours < 6 { list.append(tr("Short sleep")) } else if let quality = said.quality, quality <= 1 { list.append(tr("Bad sleep")) }
        if let energy = said.energy, energy <= 1 { list.append(tr("Low energy")) }
        if let soreness = said.soreness, soreness >= 5 { list.append(tr("Very sore muscles")) }
        if let stress = said.stress, stress >= 5 { list.append(tr("A lot of stress")) }
        return list
    }

    private static func lower(_ said: Said, _ reason: String?, _ belowUsual: Bool) -> String {
        if let soreness = said.soreness, soreness >= 5 { return tr("You said you're very sore.") }
        if let energy = said.energy, energy <= 1 {
            return said.hasUsual && belowUsual ? tr("You feel lower than your usual.") : tr("You said you feel low.")
        }
        if let hours = said.hours, hours < 6 { return tr("You slept less than 6 hours.") }
        if let quality = said.quality, quality <= 1 { return tr("You said you slept badly.") }
        if let stress = said.stress, stress >= 5 { return tr("You said you're very stressed.") }
        if belowUsual { return tr("You feel lower than your usual.") }
        return reason.map { AppLanguage.t($0) } ?? ""
    }

    /// The word a coach reads for this morning ("Ready", "Steady", "Go easy"), so the athlete knows which one it is.
    public static func coachWord(_ band: ReadinessBand?) -> String? {
        switch band {
        case .green?: "Ready"
        case .amber?: "Steady"
        case .red?: "Go easy"
        case nil: nil
        }
    }
}

/// "What's different?" (F060): the rows that are open, and when Save may go on.
public enum CheckInDifferent: String, CaseIterable, Identifiable, Sendable {
    case sleep, energy, soreness, stress
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .sleep: "Sleep"
        case .energy: "Energy"
        case .soreness: "Sore muscles"
        case .stress: "Stress"
        }
    }

    /// Its name among the saved answers (`OneTapCheckIns.itemNames`).
    public var answerName: String {
        switch self {
        case .sleep: "sleepQuality"
        case .energy: "energy"
        case .soreness: "soreness"
        case .stress: "mood"
        }
    }

    /// A legs follow-up already said how sore the athlete is.
    public static func shown(legsAsked: Bool) -> [CheckInDifferent] { allCases.filter { !($0 == .soreness && legsAsked) } }

    /// With a body sign Energy is open and can't be closed: the athlete is asked, nothing is assumed.
    public static func open(_ picked: Set<CheckInDifferent>, heartSign: Bool) -> Set<CheckInDifferent> {
        heartSign ? picked.union([.energy]) : picked
    }
}
