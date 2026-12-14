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
    /// The sport's practice is expected to give it (the sport's table, the practice days) — nobody confirmed
    /// it happened. Phase 2.6 renamed this from "addressed through sport", which claimed more than was known.
    case addressedThroughSport = "expected through sport"
    /// The athlete reported it this week (a practice with sprints, jumping or contact work told through Tell
    /// or the evening) — a report, never a measurement.
    case confirmedThroughSport = "confirmed through sport"
    /// The quality matters, but no session this week could train it safely and sensibly (no free day, no
    /// space or kit, every opportunity restricted). Said apart from "development required" so a gap is visible
    /// without being mistaken for a session that forgot it.
    case noAppropriateOpportunity = "no appropriate opportunity"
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
    /// Qualities the athlete reported their sport gave this week (sprints, jumps) — phase 2.6.
    public var confirmed: Set<DevelopmentQuality> = []
    /// Sessions this week that could develop a quality (a gym development day that wasn't restricted); nil when
    /// not known yet (the planner looks ahead, the simulation looks back).
    public var opportunities: Int?

    public init(phase: SeasonPhase?, demands: SportDemands?, practiceDays: Int,
                restricted: Set<DevelopmentQuality> = [], lighterWeek: Bool = false) {
        self.phase = phase
        self.demands = demands
        self.practiceDays = practiceDays
        self.restricted = restricted
        self.lighterWeek = lighterWeek
    }

    public init(phase: SeasonPhase?, demands: SportDemands?, practiceDays: Int,
                restricted: Set<DevelopmentQuality> = [], lighterWeek: Bool = false, confirmed: Set<DevelopmentQuality>) {
        self.init(phase: phase, demands: demands, practiceDays: practiceDays, restricted: restricted, lighterWeek: lighterWeek)
        self.confirmed = confirmed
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
        // Speed and power from the sport (phase 2.6, part J): a reported practice with sprints or jumps
        // confirms it; a sport that weighs the quality, with two or more leg-heavy practices this week, is
        // expected to give it. Accounting only — the planner reads neither, so nothing is taken away from a
        // gym session because practice was assumed to cover it.
        if quality == .speed || quality == .power {
            if facts.confirmed.contains(quality) { return .confirmedThroughSport }
            if facts.practiceDays >= 2, demands.practiceLegLoad >= 3, quality.weight(demands) >= mattersWeight,
               phase == .inSeason || phase == .preSeason {
                return .addressedThroughSport
            }
        }
        if facts.lighterWeek, quality != .mobility, quality != .movementControl { return .temporarilyDeprioritized }
        if quality.weight(demands) < mattersWeight { return .maintenanceAppropriate }
        switch phase {
        case .offSeason, .preSeason: return facts.opportunities == 0 ? .noAppropriateOpportunity : .developmentRequired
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

// MARK: - Session intent and purpose (Phase 2.3)
//
// The accounting above says what the week owes each quality; a session's intent and purpose say what
// one session is for, so the builder knows when it's done. Decided once, in `SessionPlanner.decide`
// (one brain), and read by the builder (no filling the time with extras), the live workout's
// progression (maintenance keeps the weight) and the simulation. Never shown as a score.

/// Why a session exists, in development terms.
public enum TrainingIntent: String, Sendable, Codable, CaseIterable {
    /// The athlete has room to build a quality over the coming weeks.
    case develop
    /// Keep what's there while sport and competition take the space (in season, around games).
    case maintain
    /// Circumstances call for less today: a taper, a below-normal day, the twin easing, the athlete's own lighter ask.
    case reduced
    /// Coming back step by step: after pain, illness or a long gap. Every existing clearance rule still decides.
    case returning
    /// No training purpose: rest, recovery movement, preparation.
    case none
}

/// The session's one main objective. It may serve others too, but this one decides what is picked,
/// in which order, how much — and what is left out.
public enum SessionPurpose: String, Sendable, Codable, CaseIterable {
    case developStrength, maintainStrength, developPower, movementControl
    case aerobicDevelopment, repeatedEffort, prepare, recoveryMovement, none
}

public extension WeekDevelopmentFacts {
    /// The facts as the planner knows them on one day: the last 7 days' practice, today's restrictions.
    /// (The simulation builds the same facts for a whole calendar week from its own record.)
    init(day: TrainingDay) {
        let lowerPain = day.painAreas.contains { PainFilter.isLowerBody($0) }
        let ill = (day.illnessReturnDay.map { $0 <= 2 } ?? false) || day.painAreas.contains(.head)
        self.init(phase: day.phase, demands: day.demands,
                  practiceDays: day.recent.conditioningPracticeDays + (day.practice.map { $0 != .light } == true ? 1 : 0),
                  restricted: WeekDevelopment.restricted(lowerBodyPain: lowerPain, illnessOrHead: ill),
                  lighterWeek: day.tapering || day.examOrLongDay,
                  confirmed: day.context.recentSprinting ? [.speed] : [])
    }
}

public extension WeekDevelopment {
    /// The session's intent, from what the planner already decided. Safety and recovery reasons win.
    static func intent(type: SessionType, reasons: [PlanReason], day: TrainingDay) -> TrainingIntent {
        switch type {
        case .rest, .mobility, .recovery, .primer: return .none
        default: break
        }
        if reasons.contains(where: { [.painReturn, .firstSessionsBack, .returnAfterIllness].contains($0) }) { return .returning }
        if day.readiness < .normal || reasons.contains(where: {
            [.taper, .twinShortSleep, .twinFlatDays, .twinLoadSpike, .choseGymMadeLighter, .examOrLongDay, .choseLight].contains($0)
        }) { return .reduced }
        // A beginner has nothing built yet to keep: low-dose development continues in season
        // (AAP 2020; Lesinski 2016 — youth gain strength from low volumes). Experienced athletes keep
        // what they built while the season takes the space (Rønnestad 2011, Cuthbert 2021 — adult data).
        let seasonal = day.phase == .inSeason || day.phase == .postSeason
        if day.experience != .beginner,
           seasonal || reasons.contains(where: { [.weeklyHeavyLegs, .legsShortBeforeGame, .askedAfterPractice].contains($0) }) {
            return .maintain
        }
        if type == .travel { return .maintain }
        return .develop
    }

    /// The session's main objective.
    static func purpose(type: SessionType, intent: TrainingIntent, primary: [Capacity], focus: GymFocus?,
                        conditioning: ConditioningType?) -> SessionPurpose {
        switch type {
        case .rest: return .none
        case .mobility, .recovery: return .recoveryMovement
        case .primer: return .prepare
        case .conditioning:
            switch conditioning {
            case .repeatedSprint?, .anaerobic?: return .repeatedEffort
            default: return .aerobicDevelopment
            }
        default: break
        }
        if focus == .core { return .movementControl }
        let strength = primary.contains(.strength) || primary.contains(.upperStrength)
        if !strength, primary.contains(where: { [.power, .acceleration, .speed].contains($0) }) { return .developPower }
        if !strength, primary.contains(where: { [.trunk, .balance, .coordination, .resilience].contains($0) }) { return .movementControl }
        return intent == .maintain ? .maintainStrength : .developStrength
    }
}
