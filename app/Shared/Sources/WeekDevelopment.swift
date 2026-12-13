import Foundation

// MARK: - Weekly development accounting (internal, Phase 2.2c)
//
// For each physical quality, what the week owes it: develop it, keep it, leave it to the
// sport, set it aside for now, hold it back for recovery or safety, or not know. This is
// an engineering view for the simulation and expert review — never shown to the athlete,
// never a score, never a reason to add training: a quality marked "development required"
// with no exposure is a question for review, not an instruction to fill the calendar.
//
// It reads only what the engine already decides with: the season phase, the sport's demands
// table (`SportDemands`: capacity weights, what practice already covers), the week's practice
// days, and the week's restrictions. No new numbers: the 0.5 weight line is the same one
// `SportDemands.weights` uses for "matters for this sport", and the conditioning rule is
// `SportDemands.conditioningMinutes` itself.

/// The qualities the week is accounted for.
public enum DevelopmentQuality: String, CaseIterable, Codable, Sendable {
    case strength, power, speed, aerobic, repeatedEffort, mobility, movementControl

    /// How much the sport needs it: the highest weight among the capacities it stands for.
    func weight(_ demands: SportDemands) -> Double {
        let capacities: [Capacity] = switch self {
        case .strength: [.strength, .upperStrength]
        case .power: [.power]
        case .speed: [.acceleration, .speed]
        case .aerobic: [.aerobic]
        case .repeatedEffort: [.repeatedEffort]
        case .mobility: [.mobility]
        case .movementControl: [.coordination, .balance, .trunk, .deceleration]
        }
        return capacities.map { demands.weights[$0] ?? 0 }.max() ?? 0
    }
}

/// What the week owes a quality.
public enum DevelopmentStatus: String, Codable, Sendable {
    case developmentRequired = "development required"
    case maintenanceAppropriate = "maintenance appropriate"
    case addressedThroughSport = "addressed through sport"
    case temporarilyDeprioritized = "temporarily deprioritized"
    case restrictedByRecoveryOrSafety = "restricted by recovery or safety"
    case insufficientInformation = "insufficient information"
}

/// What is known about the week.
public struct WeekDevelopmentFacts: Sendable {
    public var phase: SeasonPhase?
    public var demands: SportDemands?
    public var practiceDays: Int
    /// Qualities held back this week by pain, illness, a head injury or a return after pain.
    public var restricted: Set<DevelopmentQuality>
    /// A taper before a key event, an exam week or a deload week.
    public var lighterWeek: Bool

    public init(phase: SeasonPhase?, demands: SportDemands?, practiceDays: Int,
                restricted: Set<DevelopmentQuality> = [], lighterWeek: Bool = false) {
        self.phase = phase
        self.demands = demands
        self.practiceDays = practiceDays
        self.restricted = restricted
        self.lighterWeek = lighterWeek
    }
}

public enum WeekDevelopment {
    /// The line above which a capacity "matters for this sport" (as in `SportDemands.weights`).
    static let mattersWeight = 0.5

    /// Safety first, then what the week is for, then what the sport already gives.
    public static func status(_ quality: DevelopmentQuality, _ facts: WeekDevelopmentFacts) -> DevelopmentStatus {
        guard let phase = facts.phase, let demands = facts.demands else { return .insufficientInformation }
        if facts.restricted.contains(quality) { return .restrictedByRecoveryOrSafety }
        if quality == .aerobic || quality == .repeatedEffort, facts.practiceDays > 0,
           demands.conditioningMinutes(practiceDays: facts.practiceDays, phase: phase) == 0 {
            return .addressedThroughSport
        }
        if facts.lighterWeek, quality != .mobility, quality != .movementControl { return .temporarilyDeprioritized }
        if quality.weight(demands) < mattersWeight { return .maintenanceAppropriate }
        switch phase {
        case .offSeason, .preSeason: return .developmentRequired
        case .inSeason, .postSeason: return .maintenanceAppropriate
        }
    }

    public static func statuses(_ facts: WeekDevelopmentFacts) -> [DevelopmentQuality: DevelopmentStatus] {
        Dictionary(uniqueKeysWithValues: DevelopmentQuality.allCases.map { ($0, status($0, facts)) })
    }

    /// What pain areas and illness hold back (the engine's own rules: lower-body pain takes out
    /// leg strength, jumps and sprints; illness or a head injury takes out everything but easy mobility).
    /// Upper-body pain only narrows strength work, so it doesn't mark the whole quality restricted.
    public static func restricted(lowerBodyPain: Bool, illnessOrHead: Bool) -> Set<DevelopmentQuality> {
        if illnessOrHead { return Set(DevelopmentQuality.allCases).subtracting([.mobility]) }
        return lowerBodyPain ? [.strength, .power, .speed] : []
    }
}
