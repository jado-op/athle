import Foundation

// Phase 2.5, part B: one eligibility for every path that puts an exercise into a workout — the builder, the
// workout editor, the live swap and the live "add". The builder's own `fits` reads `ExerciseEligibility.reasons`,
// so a swap can never pass a rule the generated workout had to pass. Every check runs on the day's *current*
// state (the caller rebuilds the TrainingDay and decision right before presenting and again right before
// applying), never on a cached verdict.

/// Why an exercise isn't for this athlete in this session.
public enum IneligibleReason: String, Codable, Sendable, CaseIterable {
    case otherSport, equipment, needsCoach, tooYoung, experience
    /// Loads an area with open pain (`PainFilter`), or an area still easing back (`PainReturn`).
    case pain, painReturn
    case legBudget, highImpact, maxSprinting, heavyLowerBody, newHardExercise, highImpactUnderThirteen
    /// No movement profile: unknown is never read as safe for a swap.
    case unknownProfile
    /// Needs room the athlete hasn't confirmed: to sprint, land a jump or throw (`TrainingSpace`, owner Q21).
    /// Not person-level safety: the athlete who has the room may still add it on their own.
    case space
    /// Training is held today (`TrainingGate`): only easy movement stays.
    case resting

    /// Person-level safety: holds whatever the session, so it also blocks the athlete's own additions.
    public var isSafety: Bool {
        switch self {
        case .pain, .painReturn, .needsCoach, .tooYoung, .highImpactUnderThirteen, .unknownProfile, .resting: true
        default: false
        }
    }

    /// One calm line for the picker.
    public var sentence: String {
        switch self {
        case .otherSport: "Not part of your sport"
        case .equipment: "Needs equipment you don't have"
        case .needsCoach: "Needs a coach with you"
        case .tooYoung: "Not before you're older"
        case .experience: "Comes after more training experience"
        case .pain: "Loads the area that hurts: leave it out until it's checked"
        case .painReturn: "Too hard for the area easing back after pain"
        case .legBudget, .heavyLowerBody: "Your legs need the rest today"
        case .highImpact: "No hard landings today"
        case .maxSprinting: "No all-out sprinting today"
        case .newHardExercise: "Not a day for a new, technical exercise"
        case .highImpactUnderThirteen: "Not before 13"
        case .resting: "Only easy movement today"
        case .unknownProfile: "ATHLE doesn't know enough about this exercise yet"
        case .space: "Needs room you haven't added yet — Me → Equipment → Room to move"
        }
    }
}

public enum ExerciseEligibility {
    /// Everything that keeps the item out of this session (empty = it may be in it). The single source of truth:
    /// `SessionBuilder` uses it for every pick, the editor and the live workout for every swap and addition.
    public static func reasons(_ item: CatalogueItem, decision: SessionDecision, day: TrainingDay, kit: AthleteKit) -> [IneligibleReason] {
        let p = item.planProfile
        var out: [IneligibleReason] = []
        if !item.fits(sport: kit.sport?.slug, position: kit.positionSlug, format: kit.formatSlug) { out.append(.otherSport) }
        if !PlanGenerator.hasEquipment(item, available: kit.equipment) { out.append(.equipment) }
        if !TrainingSpace.missing(item, available: kit.equipment).isEmpty { out.append(.space) }
        if !kit.trainsUnderCoach, item.isCoached || (StarterRules.noBarOverBodyAlone && StarterRules.isBarOverBody(item) && day.experience == .beginner) {
            out.append(.needsCoach)
        }
        if item.minAge > day.age { out.append(.tooYoung) }
        if !day.experience.allows(item) { out.append(.experience) }
        if PainFilter.loads(item, areas: day.painAreas) { out.append(.pain) }
        // An area easing back in after pain (`PainReturn`): nothing too hard for it yet.
        let easing = day.easing
        if !easing.isEmpty, let eased = PainReturn.stage(for: item, ramp: easing), PainReturn.tooHard(item, stage: eased.stage) {
            out.append(.painReturn)
        }
        let restful = ["prep", "mobility", "recovery"].contains(p.role)
        if !restful {
            let primerStart = decision.sessionType == .primer && p.group == "sprint-accel"
            if p.isLower, p.legLoad > decision.legBudget, p.role != "trunk", !primerStart { out.append(.legBudget) }
            if decision.avoids(.highImpact), p.impact >= 2, !primerStart { out.append(.highImpact) }
            if decision.avoids(.maxSprinting), p.group == "sprint-maxv" { out.append(.maxSprinting) }
            if decision.avoids(.heavyLowerBody), p.isLower, p.fatigue >= 4 { out.append(.heavyLowerBody) }
            if decision.avoids(.newHardExercises) || day.age < 15, p.technique >= 3 { out.append(.newHardExercise) }
        }
        if p.impact >= 3, day.age < 13 { out.append(.highImpactUnderThirteen) }
        return out
    }

    public static func allows(_ item: CatalogueItem, decision: SessionDecision, day: TrainingDay, kit: AthleteKit) -> Bool {
        reasons(item, decision: decision, day: day, kit: kit).isEmpty
    }
}

// MARK: - Substitution

/// How an exercise came to be in a workout (part B §7): what ATHLE prescribed, what the athlete chose instead,
/// and what the athlete added on their own. Logging what was done is always allowed; it never reads as approval.
public enum ItemOrigin: String, Codable, Sendable {
    case prescribed, athleteSwap, athleteAdded
}

/// One replacement the athlete may pick, with why it fits.
public struct SwapOption: Sendable, Equatable {
    public enum Match: Int, Sendable, Comparable {
        /// The catalogue's own substitute, regression or progression of the exercise.
        case listed = 0
        /// Same exercise group (the same family of movement).
        case sameGroup = 1
        /// Same movement and job, another group.
        case samePattern = 2
        public static func < (a: Match, b: Match) -> Bool { a.rawValue < b.rawValue }
    }
    public let slug: String
    public let match: Match
}

/// Why a candidate was not offered as a swap.
public enum SwapRefusal: Equatable, Sendable {
    case ineligible(IneligibleReason)
    /// Trains something else (another role, movement or kind of power).
    case differentPurpose
    /// Harder to learn than what it replaces, for this athlete.
    case moreTechnical
    /// A heavier demand than the session's intent allows (maintain, reduced, returning, deload).
    case moreDemanding
    /// The week's sets for that region are used up.
    case regionFull
    case alreadyInSession
    case unknownExercise

    public var sentence: String {
        switch self {
        case .ineligible(let reason): reason.sentence
        case .differentPurpose: "Trains something different from this exercise"
        case .moreTechnical: "Harder to learn than the exercise it would replace"
        case .moreDemanding: "More demanding than today's session is meant to be"
        case .regionFull: "This week's sets for that area are already done"
        case .alreadyInSession: "Already in this workout"
        case .unknownExercise: "Not in the exercise library"
        }
    }

    public var isSafety: Bool {
        if case .ineligible(let reason) = self { return reason.isSafety }
        return self == .unknownExercise
    }
}

/// The swap list for one exercise: what was offered and, for the dev portal, what was turned down and why.
public struct SwapResult: Sendable {
    public let original: String
    public let options: [SwapOption]
    public let rejected: [(slug: String, refusals: [SwapRefusal])]
}

public enum Substitution {
    /// Movement families that can stand in for each other in a strength slot: a squat for a split squat, never
    /// a squat for a row.
    static func family(_ pattern: String) -> String {
        switch pattern {
        case "squat", "unilateral-lower": "knee"
        case "rotation", "anti-rotation": "rotation"
        default: pattern
        }
    }

    static func strength(_ role: String) -> Bool { role == "primary" || role == "secondary" }

    /// Whether `candidate` does the same job as `original`: the intended adaptation, not just the same muscles.
    static func samePurpose(_ candidate: ExerciseProfile, _ original: ExerciseProfile) -> Bool {
        if strength(original.role) {
            return strength(candidate.role) && family(candidate.pattern) == family(original.pattern)
                && candidate.regions.contains(where: original.regions.contains)
        }
        guard candidate.role == original.role else { return false }
        switch original.role {
        case "power", "speed":
            // Fast work keeps its kind: a rotational throw never becomes a vertical jump or a trunk exercise.
            if let a = PowerType.of(original) { return PowerType.of(candidate) == a }
            return family(candidate.pattern) == family(original.pattern)
        case "trunk":
            return family(candidate.pattern) == family(original.pattern) || candidate.group == original.group
        case "accessory":
            return candidate.regions.contains(where: original.regions.contains)
        default:
            return true
        }
    }

    /// Everything that keeps `candidate` from replacing `original` today. Empty = it may. Called when the list is
    /// shown and again right before the swap is applied, both times with the day's current decision.
    public static func refusals(_ candidate: CatalogueItem?, replacing original: CatalogueItem?, sessionSlugs: Set<String>,
                                decision: SessionDecision, day: TrainingDay, kit: AthleteKit) -> [SwapRefusal] {
        guard let candidate else { return [.unknownExercise] }
        var out = ExerciseEligibility.reasons(candidate, decision: decision, day: day, kit: kit).map(SwapRefusal.ineligible)
        if candidate.profile == nil { out.append(.ineligible(.unknownProfile)) }
        if sessionSlugs.contains(candidate.slug), candidate.slug != original?.slug { out.append(.alreadyInSession) }
        guard let original, let op = original.profile, let cp = candidate.profile else { return out }
        if !samePurpose(cp, op) { out.append(.differentPurpose) }
        // A movement-competence exercise never swaps to a harder-to-learn one; experienced lifters get one step.
        let techniqueRoom = day.experience == .experienced ? 1 : 0
        if cp.technique > op.technique + techniqueRoom { out.append(.moreTechnical) }
        // Maintain, reduced, returning and lighter weeks keep their demand: no heavier stand-in.
        let capped = [TrainingIntent.maintain, .reduced, .returning].contains(decision.intent ?? .develop) || decision.reasons.contains(.deloadWeek)
        if capped, cp.fatigue > op.fatigue || cp.impact > op.impact { out.append(.moreDemanding) }
        // A region at the week's set ceiling takes nothing new from a swap that moves work there.
        let regions: [(String, GymRegion)] = [("lower", .lower), ("upper", .upper)]
        for (word, region) in regions where day.setsFull.contains(region) && cp.regions.contains(word) && !op.regions.contains(word) {
            out.append(.regionFull)
        }
        return out
    }

    /// The swaps for one exercise, best first: the catalogue's own alternatives, then the same group, then the
    /// same movement and job. Only candidates with no refusal are offered; the rest are returned for inspection.
    /// An empty list is a real answer: there is no fitting replacement today (the exercise can be skipped).
    public static func options(for originalSlug: String, sessionSlugs: Set<String>, decision: SessionDecision, day: TrainingDay,
                               kit: AthleteKit, limit: Int = 10) -> SwapResult {
        let catalogue = kit.catalogue
        guard let original = catalogue.item(originalSlug) else { return SwapResult(original: originalSlug, options: [], rejected: []) }
        let op = original.planProfile
        let listed = Set(original.substitutes + original.regressions + original.progressions)
        var offered: [(option: SwapOption, score: Double)] = []
        var rejected: [(slug: String, refusals: [SwapRefusal])] = []
        var weights = kit.sport?.qualityProfile ?? [:]
        for goal in day.goals { for (q, c) in Capacity.fromQuality where c == goal { weights[q] = (weights[q] ?? 0) + 0.6 } }
        for slug in catalogue.itemsBySlug.keys.sorted() where slug != originalSlug {
            guard let item = catalogue.item(slug), item.variant == nil || listed.contains(slug) else { continue }
            let p = item.planProfile
            let match: SwapOption.Match
            if listed.contains(slug) { match = .listed }
            else if p.group == op.group { match = .sameGroup }
            else if item.profile != nil, samePurpose(p, op) { match = .samePattern }
            else { continue }
            let refusals = refusals(item, replacing: original, sessionSlugs: sessionSlugs, decision: decision, day: day, kit: kit)
            if refusals.isEmpty {
                offered.append((SwapOption(slug: slug, match: match), SessionBuilder.relevance(item, weights: weights, day: day, kit: kit)))
            } else {
                rejected.append((slug, refusals))
            }
        }
        offered.sort { a, b in
            if a.option.match != b.option.match { return a.option.match < b.option.match }
            if a.score != b.score { return a.score > b.score }
            return a.option.slug < b.option.slug
        }
        return SwapResult(original: originalSlug, options: offered.prefix(limit).map(\.option), rejected: rejected)
    }

    /// The replacement as it goes into the workout: the original's sets and rest (so a deload, a maintenance
    /// dose or a reduced session stays exactly as reduced), its reps or time when the kind of dose matches, and
    /// the original's place and job in the session.
    public static func replacement(for original: GeneratedPlannedItem, with item: CatalogueItem) -> GeneratedPlannedItem {
        var dose = item.defaultDose.kind == original.dose.kind ? original.dose : item.defaultDose
        dose.sets = original.dose.sets
        if item.defaultDose.kind == original.dose.kind { dose.perSide = item.defaultDose.perSide }
        var swapped = GeneratedPlannedItem(itemSlug: item.slug, order: original.order, dose: dose, restSec: original.restSec,
                                           rationale: original.rationale, quality: item.qualities.max(by: { $0.value != $1.value ? $0.value < $1.value : $0.key > $1.key })?.key ?? original.quality)
        swapped.block = original.block
        swapped.effort = original.effort
        swapped.origin = .athleteSwap
        return swapped
    }

    /// What the athlete may add to today's workout on their own: everything passes except a person-level safety
    /// rule (pain, coach, age, unknown) — the plan never adds those, and pain means stop. Returns the reason when not.
    public static func additionBlocked(_ item: CatalogueItem, decision: SessionDecision, day: TrainingDay, kit: AthleteKit) -> IneligibleReason? {
        var reasons = ExerciseEligibility.reasons(item, decision: decision, day: day, kit: kit)
        if item.profile == nil, !day.painAreas.isEmpty { reasons.append(.unknownProfile) }
        return reasons.first(where: \.isSafety)
    }
}

/// Pain told in the middle of a workout (phase 2.5): the rest of the session leaves that area alone, the same rule
/// the plan uses (`PainFilter`), so the athlete never has to skip each loading exercise by hand.
public enum LivePain {
    /// The positions still open in `queue` (not finished, not the current one) that load `areas`.
    public static func positionsToLeave(_ queue: [GeneratedPlannedItem], catalogue: Catalogue, areas: Set<PainArea>,
                                        open: (Int) -> Bool) -> [Int] {
        guard !areas.isEmpty else { return [] }
        return queue.indices.filter { position in
            guard open(position) else { return false }
            // An exercise ATHLE doesn't know is left out too: with pain, unknown never means safe.
            guard let item = catalogue.item(queue[position].itemSlug) else { return true }
            return PainFilter.loads(item, areas: areas)
        }
    }
}
