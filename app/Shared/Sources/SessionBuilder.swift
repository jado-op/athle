import Foundation

// V6 workout engine, part 2: from a decision to a session
// (docs/VERSION-6.md §6–§8). Blocks in a fixed order, few exercises chosen
// for a purpose, doses by role, and a time model that matches real sessions.

/// The parts of a session, in the order they're done.
public enum SessionBlock: String, Codable, Sendable, CaseIterable {
    case prep, power, skill, primaryStrength, secondaryStrength, accessory, conditioning, mobility, cooldown

    public var title: String {
        switch self {
        case .prep: "Warm-up"
        case .power: "Fast strength"
        case .skill: "Your sport"
        case .primaryStrength: "Main lifts"
        case .secondaryStrength: "More strength"
        case .accessory: "Core and injury prevention"
        case .conditioning: "Endurance"
        case .mobility: "Stretching"
        case .cooldown: "Cool-down"
        }
    }

    /// The three parts an athlete sees, everywhere: the preview, the workout and the end page.
    public var part: SessionPart {
        switch self {
        case .prep: .warmUp
        case .cooldown: .coolDown
        case .power, .skill, .primaryStrength, .secondaryStrength, .accessory, .conditioning, .mobility: .workout
        }
    }
}

public enum SessionPart: String, Sendable, CaseIterable {
    case warmUp, workout, coolDown

    public var title: String {
        switch self {
        case .warmUp: "Warm-up"
        case .workout: "Workout"
        case .coolDown: "Cool-down"
        }
    }

    /// "5 exercises" counts the middle part only, on every screen.
    public static func exercises(_ items: [GeneratedPlannedItem]) -> Int {
        items.filter { ($0.block ?? .primaryStrength).part == .workout }.count
    }
}

/// Who the session is for: what they can do and what they own.
public struct AthleteKit: Sendable {
    public var catalogue: Catalogue
    public var sport: SportInfo?
    public var positionSlug: String?
    public var formatSlug: String?
    public var equipment: Set<String>
    public var trainsUnderCoach: Bool
    /// Exercises to leave out when there's another choice (yesterday's).
    public var avoidSlugs: Set<String>
    /// Jump contacts still allowed this week.
    public var contactsLeft: Int
    /// Yesterday held a real jump block: jumps wait for 48 hours (Part 2, A10).
    public var jumpedYesterday = false
    public var seed: String

    public init(catalogue: Catalogue, sport: SportInfo?, positionSlug: String? = nil, formatSlug: String? = nil,
                equipment: Set<String>, trainsUnderCoach: Bool = false, avoidSlugs: Set<String> = [], contactsLeft: Int = 100,
                seed: String = "") {
        self.catalogue = catalogue
        self.sport = sport
        self.positionSlug = positionSlug
        self.formatSlug = formatSlug
        self.equipment = equipment
        self.trainsUnderCoach = trainsUnderCoach
        self.avoidSlugs = avoidSlugs
        self.contactsLeft = contactsLeft
        self.seed = seed
    }
}

/// The no-equipment versions of a few lifts are plain exercises the library also has on its own: the bodyweight version of a
/// bench press is a push-up. Their slugs stay (logged sets point to them); a session never holds both, and a workout without
/// equipment takes the plain one.
public enum ExerciseTwin {
    static let plain: [String: String] = [
        "dumbbell-bench-press-bodyweight": "push-up", "bench-press-bodyweight": "push-up",
        "goblet-squat-bodyweight": "bodyweight-squat", "barbell-front-squat-bodyweight": "bodyweight-squat",
        "trap-bar-deadlift-bodyweight": "bodyweight-squat",
    ]

    /// The plain exercise this entry really is, nil for every other one.
    public static func plainSlug(_ slug: String) -> String? { plain[slug] }

    static func isDouble(_ slug: String, of used: Set<String>) -> Bool {
        let own = plain[slug] ?? slug
        return used.contains { $0 != slug && (plain[$0] ?? $0) == own }
    }
}

public enum SessionBuilder {
    /// A sport's load area ("hip-flexors") as the athlete reads it.
    static func areaWord(_ area: String) -> String {
        switch area {
        case "achilles": AppLanguage.t("Achilles tendon")
        case "ankles": AppLanguage.t("ankles")
        case "elbow", "elbows": AppLanguage.t("elbows")
        case "fingers": AppLanguage.t("fingers")
        case "forearms": AppLanguage.t("forearms")
        case "groin": AppLanguage.t("groin")
        case "hamstrings": AppLanguage.t("hamstrings")
        case "hip-flexors": AppLanguage.t("hip flexors")
        case "hips": AppLanguage.t("hips")
        case "knee", "knees", "front-knee": AppLanguage.t("knees")
        case "lower-back": AppLanguage.t("lower back")
        case "neck": AppLanguage.t("neck")
        case "shins": AppLanguage.t("shins")
        case "shoulder", "shoulders": AppLanguage.t("shoulders")
        case "upper-back": AppLanguage.t("upper back")
        case "wrist", "wrists", "lead-wrist": AppLanguage.t("wrists")
        default: AppLanguage.t(area.replacingOccurrences(of: "-", with: " "))
        }
    }

    /// Groups that protect the areas a sport loads most.
    static let resilienceGroups: [String: [String]] = [
        "hamstrings": ["hamstring-eccentric"], "groin": ["hip-adductor"], "hips": ["hip-adductor", "hip-activation"], "hip-flexors": ["hip-adductor"],
        "knees": ["knee-isometric", "knee-eccentric"], "knee": ["knee-isometric"], "front-knee": ["knee-isometric"],
        "ankles": ["calf-ankle"], "shins": ["calf-ankle"], "achilles": ["calf-ankle"],
        "shoulder": ["shoulder-health"], "shoulders": ["shoulder-health"], "elbow": ["shoulder-health"], "elbows": ["shoulder-health"],
        "upper-back": ["shoulder-health"], "lower-back": ["back-extension", "anti-extension"], "neck": ["neck"],
        "wrists": ["grip"], "wrist": ["grip"], "lead-wrist": ["grip"], "forearms": ["grip"], "fingers": ["grip"],
    ]
    static let trunkGroups = ["anti-rotation", "anti-extension", "anti-lateral", "rotation", "carry"]

    public static func build(_ decision: SessionDecision, day: TrainingDay, kit: AthleteKit) -> GeneratedSession {
        // A reported hard practice yesterday trims the legs' smaller work the same way a full week of leg sets does:
        // the main lift stays, accessories one set lighter, no extra leg work to fill time (phase 2.4).
        var day = day
        if decision.reasons.contains(.hardPracticeYesterday) { day.setsFull.insert(.lower) }
        var state = BuildState(decision: decision, day: day, kit: kit)
        switch decision.sessionType {
        case .gymDevelopment:
            if let focus = decision.gymFocus, let gym = day.gym { state.focusedGym(focus, gym) } else { state.gymDay() }
        case .afterPractice: state.afterPractice()
        case .primer: state.primer()
        case .conditioning: state.conditioningSession()
        case .recovery: state.recovery()
        case .mobility: state.mobility(decision.mobilityPurpose ?? .targeted)
        case .travel: decision.starts(.rightHere) ? state.rightHere() : state.travel()
        case .rest: break
        }
        // Nothing safe to condition with (every option loads what hurts, or the kit is missing): the day becomes the
        // easy movement it really is, never a five-minute "conditioning" that counts as training (phase 2.6).
        if decision.sessionType == .conditioning, state.conditioning == nil {
            var easy = decision
            easy.sessionType = .mobility
            easy.mobilityPurpose = .targeted
            easy.conditioning = nil
            easy.conditioningMinutes = 0
            if !easy.reasons.contains(.noSafeConditioning) { easy.reasons.append(.noSafeConditioning) }
            return build(easy, day: day, kit: kit)
        }
        state.fit()
        // The same for a gym session: a warm-up alone is no "Upper body".
        if [.gymDevelopment, .afterPractice].contains(decision.sessionType), state.conditioning == nil,
           state.picks.allSatisfy({ [.prep, .mobility, .cooldown].contains($0.block) }) {
            var easy = decision
            easy.sessionType = .mobility
            easy.mobilityPurpose = .targeted
            easy.gymFocus = nil
            if !easy.reasons.contains(.nothingToTrain) { easy.reasons.append(.nothingToTrain) }
            return build(easy, day: day, kit: kit)
        }
        return state.session()
    }

    /// Seconds one planned item takes, sets, rest and setup included (`SessionDuration`, no ramp-up).
    public static func seconds(_ item: GeneratedPlannedItem) -> Int { SessionDuration.seconds(item) }

    /// How well an item fits this athlete's day (shared by the builder and the swap picker).
    public static func relevance(_ item: CatalogueItem, weights: [String: Double], day: TrainingDay, kit: AthleteKit) -> Double {
        var score = 0.0
        // Summed in a fixed order: floating-point addition depends on order, and a dictionary's order changes with
        // the process's hash seed — near-tied candidates then swapped places from one launch to the next.
        for q in item.qualities.keys.sorted() { score += (item.qualities[q] ?? 0) * (weights[q] ?? 0.1) }
        if item.itemSportSlug != nil, item.itemSportSlug == kit.sport?.slug { score += 0.2 }
        // Learn the base movement before its variants.
        if item.baseSlug != nil { score -= day.experience == .experienced ? 0.15 : 0.6 }
        if kit.avoidSlugs.contains(item.slug) { score -= 0.6 }
        return score
    }
}

/// What fast upper-body work is for. The sentence belongs to the exercise that was placed, not to the slot: a fast push-up can
/// fill a throw's place (N019).
enum FastWorkReason {
    static let throwing = "Throws make you powerful and spare your legs."
    static let fewThrows = "A few fast throws wake you up and spare your legs."
    static let pushUps = "Fast push-ups train power without tiring your legs."

    static func fitting(_ why: String, slug: String) -> String {
        (why == throwing || why == fewThrows) && slug.contains("push-up") ? pushUps : why
    }
}

private struct BuildState {
    let decision: SessionDecision
    let day: TrainingDay
    let kit: AthleteKit
    var rng: SeededGenerator
    var picks: [(item: CatalogueItem, block: SessionBlock, why: String, quality: String)] = []
    var conditioning: ConditioningPrescription?
    var contactsLeft: Int
    let qualityWeight: [String: Double]
    /// Training stage (docs/TRAINING-RESEARCH.md §1).
    let stage: TrainingStage
    /// Reasons the builder adds to the decision's (an injury-prevention staple, pull balance…).
    var addedReasons: [PlanReason] = []
    /// A jump was left out because the session's landings were used up.
    var landingsLimited = false
    /// The sport's preventable injuries, most important first.
    let risks: [InjuryRisk]

    /// One candidate: the item, its profile and its relevance — worked out once per build.
    struct Candidate {
        let item: CatalogueItem
        let profile: ExerciseProfile
        let score: Double
    }

    /// Everything this athlete may do in this session, best first. Built once
    /// per build: which items fit never changes between picks; only `used`
    /// and the jump budget do.
    let pool: [Candidate]

    init(decision: SessionDecision, day: TrainingDay, kit: AthleteKit) {
        self.decision = decision
        self.day = day
        self.kit = kit
        rng = SeededGenerator(seed: "\(kit.seed)|\(decision.sessionType.rawValue)")
        stage = decision.stage ?? day.stage
        // Per-session landings by stage, a quarter fewer in season — inside the weekly cap.
        let inSeason = day.phase == .inSeason || day.phase == .postSeason
        let sessionCap = inSeason ? stage.sessionLandingCap * 3 / 4 : stage.sessionLandingCap
        // Jump fatigue takes about 48 hours to clear (Thomas 2018; Part 2, A10):
        // the day after a jump block, today's fast work is throws.
        contactsLeft = kit.jumpedYesterday ? 0 : min(kit.contactsLeft, sessionCap)
        risks = InjuryPrevention.risks(sport: kit.sport?.slug, demands: day.demands)
        var weights = kit.sport?.qualityProfile ?? [:]
        if let position = kit.positionSlug, let profile = kit.sport?.positions.first(where: { $0.slug == position })?.qualityProfile {
            for (q, w) in profile { weights[q] = (weights[q] ?? 0) + w }
        }
        for goal in day.goals {
            for (q, c) in Capacity.fromQuality where c == goal { weights[q] = (weights[q] ?? 0) + 0.6 }
        }
        qualityWeight = weights
        var candidates: [Candidate] = []
        for item in kit.catalogue.itemsBySlug.values {
            let profile = item.planProfile
            guard Self.fits(item, profile, decision: decision, day: day, kit: kit) else { continue }
            candidates.append(Candidate(item: item, profile: profile, score: Self.relevance(item, weights: weights, day: day, kit: kit)))
        }
        candidates.sort { (lhs: Candidate, rhs: Candidate) -> Bool in
            lhs.score != rhs.score ? lhs.score > rhs.score : lhs.item.slug < rhs.item.slug
        }
        pool = candidates
        // The sport's drill goes outside only when nothing of the sport (for
        // the position, when it has drills) works on a gym floor; then that
        // drill takes the session's one place outside.
        let sport = kit.sport?.slug
        let own = candidates.filter { $0.profile.role == "skill" && sport != nil && $0.item.itemSportSlug == sport }
        let position = kit.positionSlug
        let forPosition = own.filter { c in position.map { c.item.positions?.contains($0) ?? false } ?? false }
        let relevant = forPosition.isEmpty ? own.filter { $0.item.positions?.isEmpty ?? true } : forPosition
        drillNeedsOutside = !relevant.isEmpty && !relevant.contains { $0.item.venue == .gym }
    }

    /// No drill of the sport works on a gym floor (worked out once per build).
    var drillNeedsOutside = false

    /// The main lifts of the block (`pickAnchor`): marked on the item, not recognised by their words.
    var mainLifts: Set<String> = []

    /// Slugs already in the session (kept in step with `picks`; read for every item on every pick).
    var used: Set<String> = []
    /// Field or track items in a gym session (one at most, power work only).
    var outdoorPicks = 0
    /// The sport-drill fallback: a field or track drill is allowed for this pick.
    var skillMayGoOutside = false
    /// Sets added to a block when the session came out short (§7: more good
    /// sets before more exercises).
    var extraSets: [SessionBlock: Int] = [:]
    /// Builds as a normal week (no `Deload.lighter`): the lighter week is this session with one set fewer (`fit`).
    var ignoreDeload = false

    // MARK: Eligibility

    /// Whether the athlete may get this item in this session at all — the one shared rule
    /// (`ExerciseEligibility`), also read by the swap and add pickers.
    static func fits(_ item: CatalogueItem, _ p: ExerciseProfile, decision: SessionDecision, day: TrainingDay, kit: AthleteKit) -> Bool {
        ExerciseEligibility.allows(item, decision: decision, day: day, kit: kit)
    }

    static func relevance(_ item: CatalogueItem, weights: [String: Double], day: TrainingDay, kit: AthleteKit) -> Double {
        SessionBuilder.relevance(item, weights: weights, day: day, kit: kit)
    }
    /// Picks one exercise matching `filter`, best for the athlete first, with
    /// a little variety among the top few. Returns whether it found one.
    @discardableResult
    mutating func pick(_ block: SessionBlock, why: String, pool poolSize: Int = 3, _ filter: (CatalogueItem, ExerciseProfile) -> Bool) -> Bool {
        // An "explosive" tempo variant is power work, never a strength or trunk exercise.
        let strengthBlock = [.primaryStrength, .secondaryStrength, .accessory].contains(block)
        // Foundation stage: more variety among good choices (diversified
        // practice when young — Güllich 2022, Côté's DMSP).
        let size = stage == .foundation && block != .skill ? max(poolSize, 5) : poolSize
        var matching: [Candidate] = []
        var skippedForLandings = false
        for candidate in pool {
            if matching.count == size { break }
            if used.contains(candidate.item.slug) { continue }
            // The same movement under two entries (a push-up is also the no-equipment version of a bench press): once a session.
            if ExerciseTwin.isDouble(candidate.item.slug, of: used) { continue }
            if strengthBlock, candidate.item.variant?.tempo == "explosive" { continue }
            // Trunk work never fills time (phase 2.4): two trunk exercises a session, except a core focus.
            if candidate.profile.role == "trunk", decision.gymFocus != .core,
               picks.filter({ $0.item.planProfile.role == "trunk" }).count >= 2 { continue }
            guard filter(candidate.item, candidate.profile) else { continue }
            guard placeFits(candidate.item, block) else { continue }
            if Self.landings(candidate.item, candidate.profile, sets: 1) > 0, contactsLeft < Self.landings(candidate.item, candidate.profile, sets: 3) {
                skippedForLandings = true
                continue
            }
            matching.append(candidate)
        }
        if matching.isEmpty, skippedForLandings { landingsLimited = true }
        guard !matching.isEmpty else { return false }
        let item: CatalogueItem
        if block == .primaryStrength, let ranked = primaryChoice(filter) {
            // Main lifts are ranked, not drawn (phase 2.4): the same lift session to session.
            item = ranked
        } else {
            item = matching[Int(rng.next() % UInt64(matching.count))].item
        }
        let best = item.qualities.max { (a: (key: String, value: Double), b: (key: String, value: Double)) -> Bool in
            a.value != b.value ? a.value < b.value : a.key > b.key
        }
        let quality: String = best?.key ?? ""
        let why = FastWorkReason.fitting(why, slug: item.slug)
        if item.venue == .open, indoorSession, block != .prep {
            outdoorPicks += 1
            picks.append((item, block, AppLanguage.t(why) + tr(" On a field or track next to the gym, if you have one."), quality))
        } else {
            picks.append((item, block, why, quality))
        }
        used.insert(item.slug)
        // Charged at the sets it will actually get (power: up to 4).
        contactsLeft -= Self.landings(item, item.planProfile, sets: block == .power ? (decision.sessionType == .primer ? 2 : 4) : 3)
        return true
    }

    /// The main lift for a slot, ranked by `PrimaryRanking` over everything that fits (phase 2.4):
    /// safety, equipment and experience are already settled by `fits`; then competence, the sport's
    /// own lifts, the goal-weighted relevance (yesterday's penalty ignored: continuity), the slug.
    /// Foundation keeps the top lift; others may swap between the top two once per four-week block.
    func primaryChoice(_ filter: (CatalogueItem, ExerciseProfile) -> Bool) -> CatalogueItem? {
        var matching: [PrimaryRanking.Candidate] = []
        for candidate in pool where !used.contains(candidate.item.slug) && !ExerciseTwin.isDouble(candidate.item.slug, of: used) {
            if candidate.item.variant?.tempo == "explosive" { continue }
            guard filter(candidate.item, candidate.profile), placeFits(candidate.item, .primaryStrength) else { continue }
            if Self.landings(candidate.item, candidate.profile, sets: 3) > 0 { continue }
            let score = candidate.score + (kit.avoidSlugs.contains(candidate.item.slug) ? 0.6 : 0)
            matching.append(.init(item: candidate.item, profile: candidate.profile, score: score))
        }
        return PrimaryRanking.choose(matching, sport: kit.sport?.slug, stage: stage, experience: day.experience,
                                     block: GymRequest.block(for: day.date))?.item
    }

    /// Every session type here happens in a gym or at home, except a
    /// conditioning session, which may go outside on a run or ride.
    var indoorSession: Bool { decision.sessionType != .conditioning }

    /// Whether the item can be done where this session happens. A gym
    /// session never sends the athlete onto snow, ice, water or a trail; a
    /// sport's drill there must work on a gym floor (a field or court drill
    /// needs its pitch, goals or hoop); one general sprint or jump may go
    /// outside onto a field or track, nothing more.
    func placeFits(_ item: CatalogueItem, _ block: SessionBlock) -> Bool {
        switch item.venue {
        case .gym: return true
        case .hall: return !indoorSession || item.itemSportSlug == nil
        case .open:
            guard indoorSession else { return true }
            guard decision.sessionType != .travel else { return false }
            // Warm-up drills (skips, crawls) need only a strip of floor.
            if item.itemSportSlug == nil, block == .prep { return true }
            guard outdoorPicks == 0 else { return false }
            if item.itemSportSlug != nil { return block == .skill && skillMayGoOutside }
            return block == .power && !drillNeedsOutside
        case .away: return !indoorSession && item.place == "outdoors"
        }
    }

    /// Jump landings for `sets` sets: plyometric contacts, or the reps of a
    /// jump exercise dosed in reps (countermovement, broad jumps…).
    static func landings(_ item: CatalogueItem, _ profile: ExerciseProfile, sets: Int) -> Int {
        if item.defaultDose.kind == plyometricDoseKind { return (item.defaultDose.contacts ?? 5) * sets }
        if profile.group.hasPrefix("jump"), item.defaultDose.kind == "reps" { return min(item.defaultDose.reps ?? 5, 5) * sets }
        return 0
    }

    @discardableResult
    mutating func pickGroup(_ block: SessionBlock, _ groups: [String], role: String? = nil, why: String, pool: Int = 3) -> Bool {
        let groups = block == .power ? PrimaryRanking.powerOrder(groups, weights: qualityWeight) : groups
        for group in groups {
            if pick(block, why: why, pool: pool, { _, p in p.group == group && (role == nil || p.role == role) }) { return true }
        }
        return false
    }

    var loadAreas: [String] { kit.sport?.commonLoadAreas ?? [] }

    // MARK: Session types

    mutating func prep(count: Int, upperFocus: Bool, fast: Bool) {
        pickGroup(.prep, ["mobility-flow"], why: "Opens hips, hamstrings and upper back in one movement.")
        pickGroup(.prep, ["mobility-hip", "mobility-ankle"], role: "prep", why: "Loosens hips and ankles before the harder work.")
        if upperFocus {
            pickGroup(.prep, ["shoulder-health", "mobility-shoulder"], role: "prep", why: "Wakes up the shoulder blade before pressing and pulling.")
        } else {
            pickGroup(.prep, ["hip-activation"], why: "Switches on the glutes that keep the knees in line.")
        }
        if count >= 4 {
            if fast, !decision.avoids(.highImpact) {
                pickGroup(.prep, ["sprint-mechanics", "sprint-accel-drill"], why: "Rhythm and posture, so your body is ready for fast work.")
            } else {
                pickGroup(.prep, ["crawl", "hip-activation", "shoulder-health"], why: "Gets the whole body working together.")
            }
        }
    }

    /// Phase 2.6 (part G): an upper-body day leads with a throw only when the sport throws, strikes, swings or
    /// presses overhead (its power, overhead or rotational weight 0.5+) or power is a goal — not on every upper day
    /// by default. Phase 2.7 (owner, Q19): the foundation stage alone no longer justifies a throw.
    var upperPowerHasPurpose: Bool {
        if day.goals.contains(.power) { return true }
        if (day.demands.weights[.power] ?? 0) >= 0.5 { return true }
        return (qualityWeight["overhead-power"] ?? 0) >= 0.5 || (qualityWeight["rotational-power"] ?? 0) >= 0.5
    }

    /// Phase 2.7 (owner, Q18): a quick foundation-stage leg or full-body session may carry one small,
    /// low-complexity landing or start drill (technique 1, impact ≤ 2) — only when the session's own targets
    /// hold power, acceleration or deceleration, readiness is normal or better and nothing rules out impact.
    /// The session's time target doesn't move: the fit-to-time pass trims it like any other power item.
    func quickFoundationMovement(focus: GymFocus, gym: GymRequest) -> Bool {
        guard gym.length == .quick || decision.durationTarget <= GymLength.quick.minutes, stage == .foundation, !StarterRules.isLearning(day), day.readiness >= .normal, !decision.avoids(.highImpact) else { return false }
        guard (focus == .lower || focus == .full), decision.legBudget >= 2 else { return false }
        return !decision.primaryTargets.filter({ [.power, .acceleration, .deceleration].contains($0) }).isEmpty
    }

    mutating func powerBlock(count: Int) {
        let targets = decision.primaryTargets
        var placed = 0
        // Foundation stage, or a sport that tears knee ligaments: learn to land
        // before jumping higher (Lloyd & Oliver 2012; Petushek 2019).
        if !decision.avoids(.highImpact), stage == .foundation || (risks.first == .knee && stage != .performance), placed < count,
           pickGroup(.power, ["landing", "decel"], why: "Landing and stopping first: soft, quiet, knees over toes. Every jump is built on it.") {
            placed += 1
        }
        if targets.contains(.acceleration), placed < count,
           pickGroup(.power, ["sprint-accel", "sprint-accel-resisted"], why: "Short sprints while you're fresh. Speed only grows from fast runs.") { placed += 1 }
        if targets.contains(.speed), placed < count,
           pickGroup(.power, ["sprint-maxv"], why: "A few fast runs for top speed. Rest fully in between.") { placed += 1 }
        if (targets.contains(.power) || placed < count), placed < count {
            let lateral = (day.demands.weights[.coordination] ?? 0) >= 0.7
            // Performance stage: the heavier end of power too (loaded jumps,
            // Olympic pulls) — force–velocity work for athletes with a strength base.
            let heavy = stage == .performance && !decision.avoids(.heavyLowerBody) ? ["olympic"] : []
            let groups = decision.avoids(.highImpact)
                ? ["throw-rotational", "throw-overhead", "throw-chest", "hinge-ballistic"]
                : heavy + (lateral ? ["jump-lateral", "jump-vertical", "jump-horizontal"] : ["jump-vertical", "jump-horizontal", "jump-lateral"]) + ["throw-rotational", "throw-overhead"]
            if pickGroup(.power, groups, why: "Fast work goes first, while you're fresh.") { placed += 1 }
        }
        if placed < count, (day.demands.weights[.power] ?? 0) >= 0.5 || (qualityWeight["rotational-power"] ?? 0) > 0.5 {
            pickGroup(.power, ["throw-rotational", "throw-overhead", "throw-chest"], why: FastWorkReason.throwing)
        }
    }

    /// One drill of the athlete's own sport — for their position when there
    /// is one (owner's rule: every session has at least one).
    /// It must work on a gym floor; only when the sport has no such drill
    /// (a goalkeeper's saves need a pitch) may it go outside onto a field
    /// next to the gym — never onto snow, ice, water or a trail.
    mutating func skillBlock(why: String) {
        guard let sport = kit.sport?.slug else { return }
        for outside in [false, true] {
            skillMayGoOutside = outside
            defer { skillMayGoOutside = false }
            if let position = kit.positionSlug,
               pick(.skill, why: "A drill for your position.", { item, profile in
                   profile.role == "skill" && item.itemSportSlug == sport && (item.positions?.contains(position) ?? false)
               }) { return }
        }
        for outside in [false, true] {
            skillMayGoOutside = outside
            defer { skillMayGoOutside = false }
            if pick(.skill, why: why, { item, profile in
                profile.role == "skill" && item.itemSportSlug == sport && (item.positions?.isEmpty ?? true)
            }) { return }
        }
    }

    func lowerGroups(_ pattern: String?) -> [String] {
        pattern == "hinge" ? ["hinge-bilateral", "hinge-hip-extension", "single-leg-hip", "hinge-ballistic"]
            : ["squat-bilateral", "single-leg-knee", "single-leg-lateral"]
    }

    /// Planes alternate day to day: rows as well as pull-downs, overhead as
    /// well as bench (before, the first plane with any candidate always won).
    func upperGroups(_ pattern: String?) -> [String] {
        let odd = (Calendar.current.ordinality(of: .day, in: .era, for: day.date) ?? 0) % 2 == 1
        if pattern == "pull" { return odd ? ["pull-horizontal", "pull-vertical"] : ["pull-vertical", "pull-horizontal"] }
        return odd ? ["push-vertical", "push-horizontal", "push-incline"] : ["push-horizontal", "push-vertical", "push-incline"]
    }

    // MARK: The athlete's own gym session (focus + length)

    /// Picks the anchor for a slot: the same lift for the whole four-week block
    /// (its own seed, and yesterday's penalty ignored), unless it stalled —
    /// then the next lift of the same family, a new angle on the same job.
    @discardableResult
    mutating func pickAnchor(_ slot: GymSlots.Slot, seed: String, stalled reported: Set<String>) -> Bool {
        // A stall swaps the lift only while building (phase 2.4): a new lifter is still learning the
        // movement, and keeping strength has no progression to stall.
        let stalled: Set<String> = stage == .foundation || day.experience == .beginner || decision.intent == .maintain ? [] : reported
        for group in slot.groups {
            var matching: [Candidate] = []
            for candidate in pool where candidate.profile.group == group && !used.contains(candidate.item.slug) {
                if candidate.item.variant?.tempo == "explosive" { continue }
                if Self.landings(candidate.item, candidate.profile, sets: 3) > 0 { continue }
                matching.append(candidate)
            }
            guard !matching.isEmpty else { continue }
            // Ranked (phase 2.4, `PrimaryRanking`): competence, the sport's own lifts, plain before variant,
            // relevance without the "trained yesterday" penalty, the slug.
            let learning = stage == .foundation || day.experience == .beginner
            let ranked = PrimaryRanking.ranked(matching.map {
                PrimaryRanking.Candidate(item: $0.item, profile: $0.profile,
                                         score: $0.score + (kit.avoidSlugs.contains($0.item.slug) ? 0.6 : 0))
            }, sport: kit.sport?.slug, learning: learning)
            matching = ranked.map { Candidate(item: $0.item, profile: $0.profile, score: $0.score) }
            // A new lifter and a competition lift keep the top one; others the top two, one per block.
            let keepsTop = learning || PrimaryRanking.anchorRank(matching[0].item.slug, sport: kit.sport?.slug) != nil
            var choices = Array(matching.prefix(keepsTop ? 1 : 2))
            // Both stalled (a long plateau): keep both rather than leave nothing to pick.
            let fresh = choices.filter { !stalled.contains($0.item.slug) }
            if choices.count > 1, !fresh.isEmpty { choices = fresh }
            var anchorRng = SeededGenerator(seed: "\(seed)|\(group)")
            let item = choices[Int(anchorRng.next() % UInt64(choices.count))].item
            let replaced = matching.prefix(2).contains { stalled.contains($0.item.slug) } && !stalled.contains(item.slug)
            let why = replaced ? AppLanguage.t(slot.why) + " " + AppLanguage.t("A new main lift, because the last one stopped going up.") : slot.why
            let quality = item.qualities.max { $0.value != $1.value ? $0.value < $1.value : $0.key > $1.key }?.key ?? ""
            picks.append((item, slot.block, why, quality))
            used.insert(item.slug)
            mainLifts.insert(item.slug)
            return true
        }
        return false
    }

    /// One rotating accessory from the families, never last session's when
    /// there's another choice.
    @discardableResult
    mutating func pickAccessory(_ groups: [String], avoid: Set<String>, why: String) -> Bool {
        if pick(.accessory, why: why, pool: 4, { item, profile in groups.contains(profile.group) && !avoid.contains(item.slug) }) { return true }
        return pick(.accessory, why: why, pool: 4) { _, profile in groups.contains(profile.group) }
    }

    /// The athlete's own gym session: prep, (power), a drill of their sport,
    /// the anchors of the focus, rotating accessories, and — in the full
    /// version — a conditioning finisher and a cool-down.
    mutating func focusedGym(_ focus: GymFocus, _ gym: GymRequest) {
        // A session held to half an hour (the first two workouts, an unknown season) is built like a half-hour one, whatever was picked.
        let length: GymLength = decision.durationTarget <= GymLength.quick.minutes ? .quick : gym.length
        let learning = StarterRules.isLearning(day)
        let lowerHeavy = (focus == .lower || focus == .full) && decision.legBudget >= 2
        prep(count: length == .quick ? 2 : length == .standard ? 3 : 4, upperFocus: focus == .upper || focus == .core || !lowerHeavy,
             fast: lowerHeavy && length != .quick)
        // Power before strength, while fresh: legs and full body get a jump or
        // sprint; upper body a throw (no landings).
        if length != .quick, !learning, day.readiness >= .normal {
            if lowerHeavy, !decision.primaryTargets.filter({ [.power, .acceleration, .speed].contains($0) }).isEmpty {
                powerBlock(count: length == .full ? 2 : 1)
            } else if focus == .upper, upperPowerHasPurpose {
                pickGroup(.power, ["throw-chest", "throw-overhead", "throw-rotational", "push-vertical-power"], why: "Fast upper-body work first, while you're fresh.")
            }
        }
        if quickFoundationMovement(focus: focus, gym: gym) {
            _ = pick(.power, why: "One easy landing or start drill. Every jump and sprint is built on it.") { _, p in
                ["landing", "decel", "sprint-accel-drill"].contains(p.group) && p.technique <= 1 && p.impact <= 2
            }
        }
        skillBlock(why: "A drill of your sport while you're fresh.")
        // Anchors: quick keeps the first two, longer sessions all of them.
        let pullFirst = day.pullBehind && (focus == .upper || focus == .full)
        let slots = GymSlots.anchors(focus, legBudget: decision.legBudget, pullFirst: pullFirst)
        let anchorCount = length == .quick ? min(2, slots.count) : slots.count
        let seed = "\(gym.anchorSeed)|\(focus.rawValue)"
        for slot in slots.prefix(anchorCount) { pickAnchor(slot, seed: seed, stalled: gym.stalledAnchors) }
        // Accessories: fresh every session, from the focus's families.
        var accessoryCount: Int
        switch length {
        case .quick: accessoryCount = focus == .core ? 2 : 0
        case .standard: accessoryCount = 3
        case .full: accessoryCount = 5
        }
        // The week already holds a lot of hard sets for this focus: anchors stay, extras shrink.
        if !day.setsFull.isDisjoint(with: focus.regions) { accessoryCount = min(accessoryCount, length == .full ? 2 : 1) }
        var families = GymSlots.accessories(focus)
        var offset = Int(rng.next() % UInt64(max(families.count, 1)))
        if pullFirst, focus == .upper {
            // Pulling leads the accessories too, then the usual rotation.
            let pulls = GymSlots.pullFamilies
            families = pulls + families.filter { family in !pulls.contains(family) && !family.contains("pull-vertical") }
            offset = 0
        }
        var added = 0
        for step in 0..<families.count where added < accessoryCount {
            let groups = families[(offset + step) % families.count]
            if groups.allSatisfy({ group in ["hamstring-eccentric", "single-leg-lateral", "calf-ankle", "hip-adductor", "knee-isometric", "knee-eccentric", "hinge-hip-extension", "single-leg-hip"].contains(group) }),
               decision.legBudget < 1 { continue }
            if pickAccessory(groups, avoid: gym.lastAccessories, why: accessoryWhy(groups.first ?? "")) { added += 1 }
        }
        // Every session that isn't core-only still carries one trunk exercise and the sport's injury staple.
        if focus != .core {
            if length != .quick || focus == .full {
                pickGroup(.accessory, ["anti-rotation", "anti-extension", "anti-lateral", "carry"], role: "trunk",
                          why: "A strong core carries the power of your legs into your arms.")
            }
        }
        // The sport's proven prevention work is a fixed part of the region it
        // protects, not a rotating slot (Part 2, A18–A21): Nordics and Copenhagens
        // on leg days, shoulder work on upper days. Low volume is enough
        // (Cuthbert 2020), so even a quick session keeps the first one.
        if !regionStaples(focus, limit: length == .quick ? 1 : 2), length != .quick, focus != .core {
            _ = injuryStaple(rotate: 0)
        }
        if focus == .upper || focus == .full { balancePulling() }
        if length == .full {
            conditioningBlock()
            pickGroup(.cooldown, ["mobility-hip", "mobility-thoracic", "breathing"], why: "A few easy minutes to start recovering.")
        }
    }

    /// The sport's injury staples that belong to today's focus: hamstring and
    /// groin with the legs, shoulder with the upper body. Returns whether any was added.
    mutating func regionStaples(_ focus: GymFocus, limit: Int) -> Bool {
        var wanted: [InjuryRisk] = []
        if focus == .lower || focus == .full, decision.legBudget >= 1 { wanted += risks.filter { $0 == .hamstring || $0 == .groin } }
        if focus == .upper || focus == .full { wanted += risks.filter { $0 == .shoulder } }
        var added = 0
        for risk in wanted where added < limit {
            if picks.contains(where: { risk.groups.contains($0.item.planProfile.group) }) { added += 1; continue }
            if pickGroup(.accessory, risk.groups, why: risk.why) {
                if !addedReasons.contains(.sportInjuryRisk) { addedReasons.append(.sportInjuryRisk) }
                added += 1
            }
        }
        return added > 0
    }

    func accessoryWhy(_ group: String) -> String {
        switch group {
        case "hamstring-eccentric": "Makes the back of your thighs strong. The best-proven way to prevent strains there."
        case "single-leg-lateral": "Sideways strength for cutting and changing direction."
        case "calf-ankle": "Strong calves and ankles for every landing."
        case "hip-adductor": "Inner-thigh strength protects the groin."
        case "knee-isometric", "knee-eccentric": "Knee strength that keeps tendons healthy."
        case "hinge-hip-extension", "single-leg-hip": "Glutes and hamstrings, the engine of sprinting."
        case "push-incline", "push-vertical": "Pushing from another angle, so your shoulders get strong all round."
        case "shoulder-health": "Small shoulder muscles that keep throwing and contact safe."
        case "arm-isolation": "Arms: a little extra for elbows that hold up to the work."
        case "pull-horizontal", "pull-vertical": "More pulling, for a strong upper back."
        case "grip": "Grip strength for holding on, catching and lifting more."
        case "neck": "Neck strength lowers the risk from hits and falls."
        case "rotation": "Rotation with control: throwing, swinging and striking."
        case "carry": "Your whole core works while you walk."
        case "back-extension": "The lower back's own strength, so it holds up."
        case "trunk-flexion": "For your belly muscles, the other half of a strong core."
        case "anti-rotation", "anti-lateral": "Your core from another direction."
        case "balance": "Control on one leg."
        default: "Rotates every session, so the work stays fresh."
        }
    }

    mutating func gymDay() {
        let upperOnly = decision.legBudget < 2
        prep(count: 4, upperFocus: upperOnly, fast: !decision.primaryTargets.filter { [.power, .acceleration, .speed].contains($0) }.isEmpty)
        if !decision.primaryTargets.filter({ [.power, .acceleration, .speed].contains($0) }).isEmpty {
            powerBlock(count: decision.durationTarget >= 55 ? 2 : 1)
        }
        skillBlock(why: "A drill of your sport while you're fresh.")
        // Main strength: one lower pattern and one upper, alternating through the week.
        if !upperOnly {
            if !pickGroup(.primaryStrength, lowerGroups(decision.lowerPattern), role: "primary",
                          why: decision.lowerPattern == "hinge" ? "Strength for the back of your legs. It drives sprints and jumps." : "Leg strength for fast starts, jumps and landings.") {
                pickGroup(.primaryStrength, lowerGroups(decision.lowerPattern), why: "Lower-body strength for your sport.")
            }
        }
        pickGroup(.primaryStrength, upperGroups(decision.upperPattern), role: "primary",
                  why: decision.upperPattern == "pull" ? "Pulling strength balances all the pushing and throwing in sport." : "Upper-body pressing strength.")
        // Secondary: the other patterns.
        if upperOnly {
            pickGroup(.primaryStrength, upperGroups(decision.upperPattern == "pull" ? "push" : "pull"), role: "primary", why: "The other direction, so front and back stay balanced.")
        } else if !decision.avoids(.highVolumeLowerBody) {
            let secondaryLower = decision.lowerPattern == "hinge" ? ["single-leg-knee", "single-leg-lateral"] : ["single-leg-hip", "hinge-hip-extension", "hamstring-eccentric"]
            pickGroup(.secondaryStrength, secondaryLower, why: "One leg at a time, the way you run, turn and land.")
        }
        pickGroup(.secondaryStrength, upperGroups(decision.upperPattern == "pull" ? "push" : "pull"),
                  why: "The other direction, so front and back stay balanced.")
        trunkAndResilience(count: 2)
        if decision.primaryTargets.contains(.balance) || day.goals.first == .balance {
            pickGroup(.accessory, ["balance"], why: "For your balance goal: control on one leg.")
        }
        balancePulling()
        conditioningBlock()
    }

    mutating func trunkAndResilience(count: Int) {
        let offset = Int((Calendar.current.ordinality(of: .day, in: .era, for: day.date) ?? 0) % SessionBuilder.trunkGroups.count)
        let rotated = Array(SessionBuilder.trunkGroups[offset...] + SessionBuilder.trunkGroups[..<offset])
        pickGroup(.accessory, rotated, role: "trunk", why: "A strong core carries the power of your legs into your arms.")
        guard count > 1 else { return }
        // First the sport's proven injury-prevention exercise (Nordics, Copenhagen,
        // landing, shoulder, balance — docs/TRAINING-RESEARCH.md §5): on a gym day the
        // most important one, after practice rotating through the sport's risks.
        if injuryStaple(rotate: decision.sessionType != .gymDevelopment ? offset : 0) { return }
        // The protected area rotates day to day through the sport's load areas,
        // and the reason names the area actually protected.
        let areas = loadAreas.isEmpty ? [] : Array(loadAreas[(offset % loadAreas.count)...] + loadAreas[..<(offset % loadAreas.count)])
        for area in areas {
            let groups = (SessionBuilder.resilienceGroups[area] ?? []).filter { group in !picks.contains { $0.item.planProfile.group == group } }
            if !groups.isEmpty, pickGroup(.accessory, groups, why: tr("Protects your \(SessionBuilder.areaWord(area)), which your sport loads a lot.")) { return }
        }
        pickGroup(.accessory, ["hamstring-eccentric", "shoulder-health", "calf-ankle"], why: "Small exercises that help prevent common injuries.")
    }

    /// One exercise for the sport's preventable injuries, unless the session
    /// already has one for that risk. Returns whether it added one.
    mutating func injuryStaple(rotate: Int) -> Bool {
        guard !risks.isEmpty else { return false }
        let start = rotate % risks.count
        for risk in Array(risks[start...] + risks[..<start]) {
            if picks.contains(where: { risk.groups.contains($0.item.planProfile.group) }) { continue }
            if pickGroup(.accessory, risk.groups, why: risk.why) {
                if !addedReasons.contains(.sportInjuryRisk) { addedReasons.append(.sportInjuryRisk) }
                return true
            }
        }
        return false
    }

    /// More pulling than pressing (shoulder health): when the session's
    /// pressing muscles out-work the upper back, add one pulling accessory.
    mutating func balancePulling() {
        var push = 0, pull = 0
        for pick in picks where ![.prep, .mobility, .cooldown].contains(pick.block) {
            let p = pick.item.planProfile
            let main = Set(p.primaryMuscles)
            if p.isUpper, !main.isDisjoint(with: ["chest", "front-delts", "triceps"]) { push += 1 }
            if p.isUpper, !main.isDisjoint(with: ["lats", "upper-back", "rear-delts", "rotator-cuff"]) { pull += 1 }
        }
        // Up to two pulls: a power throw from the chest can tip it by two.
        for _ in 0..<max(0, min(2, push - pull)) {
            // A real pull: shoulder-health holds push-up plus too, which presses.
            let pulls: Set<String> = ["lats", "upper-back", "rear-delts", "rotator-cuff"]
            let pushes: Set<String> = ["chest", "front-delts", "triceps"]
            guard ["shoulder-health", "pull-horizontal"].contains(where: { group in
                pick(.accessory, why: Self.pullBalanceWhy) { _, p in
                    let main = Set(p.primaryMuscles)
                    return p.group == group && !main.isDisjoint(with: pulls) && main.isDisjoint(with: pushes)
                }
            }) else { break }
            if !addedReasons.contains(.pullBalancesPush) { addedReasons.append(.pullBalancesPush) }
        }
    }

    mutating func conditioningBlock() {
        guard let type = decision.conditioning, decision.conditioningMinutes > 0 else { return }
        let lowImpact = decision.avoids(.highImpact) || decision.legBudget < 2
        let catalogue = kit.catalogue, equipment = kit.equipment, pain = day.painAreas
        let age = day.age, experience = day.experience, coached = kit.trainsUnderCoach, easing = day.easing
        // In the gym the finisher stays inside: bike, rower, rope, a hall shuttle.
        let indoor = indoorSession
        // The same limits as every other exercise (`fits`): equipment, pain, an area easing back in, age, coaching,
        // experience. The easing check was missing here — an easy run on day 2 of a back coming back (SIM-SAFE-PAIN-RETURN).
        let usable: (String) -> Bool = { slug in catalogue.item(slug).map { item in
            PlanGenerator.isEligibleForEquipment(item, available: equipment) && !PainFilter.loads(item, areas: pain)
                && !(PainReturn.stage(for: item, ramp: easing).map { PainReturn.tooHard(item, stage: $0.stage) } ?? false)
                && item.minAge <= age && (coached || !item.isCoached) && experience.allows(item)
                && (!indoor || item.venue == .gym || item.venue == .hall)
        } ?? false }
        guard let rx = ConditioningEngine.prescribe(type, minutes: decision.conditioningMinutes, lowImpact: lowImpact, age: day.age,
                                                    experience: day.experience,
                                                    afterLifting: decision.reasons.contains(.strengthBeforeCardio), usable: usable),
              let item = kit.catalogue.item(rx.itemSlug) else { return }
        conditioning = rx
        picks.append((item, .conditioning, rx.summary, item.qualities.max { $0.value < $1.value }?.key ?? ""))
        used.insert(item.slug)
    }

    mutating func afterPractice() {
        skillBlock(why: "One drill of your sport. A few clean ones are enough.")
        // A strength day after practice (the week's heavy leg dose or its strength-after-practice day)
        // carries a real lower-body main lift: the reason promises it, so the session delivers it.
        let legStrengthDay = decision.reasons.contains(.strengthAfterPractice) || decision.reasons.contains(.weeklyHeavyLegs)
        var lowerMain = false
        // Never two heavy leg days back to back: legs need 48 h or more between heavy sessions.
        let legsRested = (day.recent.daysSinceHeavyLower ?? 9) >= 2
        if legStrengthDay, legsRested, decision.primaryTargets.contains(.strength), decision.legBudget >= 2 {
            // The day's pattern first; when it has no main lift that fits (a beginner's hinge), the other one.
            let why = "This week's main leg lift. Only a few sets, because practice already used your legs."
            lowerMain = pickGroup(.primaryStrength, lowerGroups(decision.lowerPattern), role: "primary", why: why)
                || pickGroup(.primaryStrength, lowerGroups(decision.lowerPattern == "hinge" ? "squat" : "hinge"), role: "primary", why: why)
        }
        if !lowerMain, decision.primaryTargets.contains(.strength), decision.legBudget >= 2 {
            pickGroup(.secondaryStrength, ["single-leg-knee", "single-leg-hip", "hinge-hip-extension"],
                      why: "A little one-leg strength. Only a few sets, because practice already used your legs.")
        }
        if !pickGroup(.primaryStrength, upperGroups(decision.upperPattern), role: "primary", why: "Practice rarely trains the upper body: this is where it gets strong.") {
            pickGroup(.primaryStrength, upperGroups(decision.upperPattern), why: "Upper-body strength practice doesn't give you.")
        }
        pickGroup(.secondaryStrength, upperGroups(decision.upperPattern == "pull" ? "push" : "pull"), why: "The other direction keeps your shoulders balanced.")
        trunkAndResilience(count: 2)
        if decision.legBudget == 1, !loadAreas.contains("hamstrings") {
            pickGroup(.accessory, ["knee-isometric", "calf-ankle"], why: "Gentle strength for knees and ankles. It hardly tires you.")
        }
    }

    mutating func primer() {
        prep(count: 4, upperFocus: false, fast: true)
        // Sprint starts only where the sport sprints; everyone gets a sharp drill of their own sport.
        if (day.demands.weights[.acceleration] ?? 0) >= 0.4 || (day.demands.weights[.speed] ?? 0) >= 0.4 {
            pickGroup(.power, ["sprint-accel"], why: "Two or three short, fast starts, so you feel quick tomorrow.")
        }
        skillBlock(why: "A few sharp reps of your sport's skill to feel ready for tomorrow.")
        pickGroup(.power, ["throw-rotational", "throw-overhead", "throw-chest"], why: FastWorkReason.fewThrows)
        pickGroup(.primaryStrength, upperGroups(decision.upperPattern), why: "Light upper-body strength. It shouldn't tire you.")
        pickGroup(.accessory, ["anti-rotation", "anti-extension"], role: "trunk", why: "Easy core work.")
    }

    mutating func conditioningSession() {
        prep(count: 3, upperFocus: false, fast: decision.conditioning == .repeatedSprint)
        conditioningBlock()
        pickGroup(.cooldown, ["mobility-hip", "mobility-hamstring"], role: "mobility", why: "Easy stretching after your endurance work.")
        pickGroup(.cooldown, ["breathing"], why: "Slow breathing brings the heart rate down.")
    }

    mutating func recovery() {
        conditioningBlock()
        pickGroup(.mobility, ["soft-tissue", "mobility-spine"], why: "Easy movement helps you feel fresher. It isn't training.")
        pickGroup(.mobility, ["mobility-hip"], role: "mobility", why: "Keeps the hips moving after a hard day.")
        pickGroup(.mobility, ["mobility-thoracic", "mobility-hamstring"], why: "Loosens the upper back and hamstrings.")
        pickGroup(.cooldown, ["breathing"], why: "Slow breathing helps your body calm down.")
    }

    mutating func mobility(_ purpose: MobilityPurpose) {
        switch purpose {
        case .preTraining:
            prep(count: 4, upperFocus: loadAreas.contains { ["shoulder", "shoulders", "elbow", "upper-back"].contains($0) }, fast: true)
            pickGroup(.prep, ["sprint-mechanics"], why: "Quick feet before you go.")
        case .targeted:
            for area in loadAreas.prefix(2) {
                let group = ["hamstrings": "mobility-hamstring", "hips": "mobility-hip", "hip-flexors": "mobility-hip", "groin": "mobility-hip",
                             "ankles": "mobility-ankle", "shoulder": "mobility-shoulder", "shoulders": "mobility-shoulder",
                             "upper-back": "mobility-thoracic", "lower-back": "mobility-spine"][area] ?? "mobility-hip"
                pickGroup(.mobility, [group, "mobility-hip"], why: tr("Range for your \(SessionBuilder.areaWord(area)), which your sport loads."))
            }
            pickGroup(.mobility, ["mobility-flow"], why: "Moves everything once.")
            pickGroup(.mobility, ["mobility-thoracic"], why: "Upper-back rotation for throwing, swinging and breathing.")
            pickGroup(.mobility, ["mobility-ankle", "mobility-hip"], why: "Ankle and hip range for squatting and landing.")
        case .recovery:
            pickGroup(.mobility, ["soft-tissue", "mobility-spine"], why: "Easy movement to feel fresher.")
            pickGroup(.mobility, ["mobility-hip"], role: "mobility", why: "Gentle hip range.")
            pickGroup(.mobility, ["mobility-thoracic"], why: "Opens the upper back.")
            pickGroup(.cooldown, ["breathing"], why: "Slow breathing helps your body calm down.")
        case .eveningDownshift:
            pickGroup(.mobility, ["mobility-spine"], why: "Moves the spine gently after a day of sitting and training.")
            pickGroup(.mobility, ["mobility-thoracic"], why: "Opens the chest and upper back.")
            pickGroup(.mobility, ["mobility-hip"], role: "mobility", why: "A long, easy hold for the hips.")
            pickGroup(.cooldown, ["breathing"], why: "Slow breathing before bed helps you fall asleep.")
        }
    }

    /// "Right here" (report change 3): fifteen minutes on any floor, everything counted and standing or lying where the athlete
    /// is. A standing warm-up, then squat, push, glutes, core. No drill of the sport, no jumps, no machine, two sets at most.
    /// A fixed list on purpose: the first workout is the same easy one for everybody, and each slot has a stand-in for when an
    /// area hurts or eases back in (`fits` still decides).
    mutating func rightHere() {
        /// The first of `slugs` this athlete may do.
        func one(_ block: SessionBlock, _ slugs: [String], _ why: String) {
            var found: Candidate?
            for slug in slugs where found == nil && !used.contains(slug) { found = pool.first { $0.item.slug == slug } }
            guard let candidate = found else { return }
            let best = candidate.item.qualities.max { $0.value != $1.value ? $0.value < $1.value : $0.key > $1.key }
            picks.append((candidate.item, block, why, best?.key ?? ""))
            used.insert(candidate.item.slug)
        }
        one(.prep, ["hip-circles-standing", "scapular-wall-slide", "cat-camel"], "Gets your joints moving.")
        one(.primaryStrength, ["bodyweight-squat", "split-squat"], "Leg strength, for running, jumping and landing.")
        one(.primaryStrength, ["push-up"], "Strength for your chest, shoulders and arms.")
        one(.secondaryStrength, ["hip-thrust-bodyweight", "single-leg-glute-bridge"], "Strength for the back of your hips. It helps you sprint.")
        one(.accessory, ["dead-bug", "bird-dog"], "A strong core keeps your back steady.")
        one(.accessory, ["bird-dog", "prone-y-t-w-raise", "side-plank"], "Strength for your back, to balance the push-ups.")
    }

    mutating func travel() {
        pickGroup(.prep, ["mobility-flow"], why: "Loosens up after sitting in a car, bus or plane.")
        skillBlock(why: "A drill of your sport you can do anywhere.")
        pickGroup(.primaryStrength, ["single-leg-knee", "squat-bilateral"], why: "Leg strength with no equipment.")
        // A real push-up, called one (N021, N075), not the bodyweight version of a bench press.
        if !pick(.primaryStrength, why: "Push-ups: upper-body strength anywhere.", { item, _ in item.slug == "push-up" }) {
            pickGroup(.primaryStrength, ["push-horizontal"], why: "Upper-body strength anywhere.")
        }
        pickGroup(.secondaryStrength, ["hinge-hip-extension", "single-leg-hip"], why: "Glutes and hamstrings, no weights needed.")
        pickGroup(.accessory, ["anti-extension", "anti-lateral"], role: "trunk", why: "Core strength on any floor.")
        balancePulling()
    }

    // MARK: Dosing

    func dose(_ item: CatalogueItem, block: SessionBlock) -> (Dose, Int, String?) {
        let youth = day.age < 18
        var dose = item.defaultDose
        // While the season isn't known it counts as one for the sets: the smaller number (`StarterRules`).
        let inSeason = day.phase == .inSeason || day.phase == .postSeason || day.seasonUnknown
        // A session the engine reduced (a taper, the twin easing, the athlete's own lighter ask: intent `.reduced`)
        // asks for the easier effort too, so the intent reaches the prescription, not only the set count.
        let easier = StrengthEffort.isEasier(day: day, decision: decision)
        let profile = item.planProfile
        let quality = profile.trains
        var rest = 60
        var effort: String?
        switch block {
        case .prep, .mobility, .cooldown:
            dose.sets = dose.kind == "distance" ? 2 : 1
            if dose.kind == "reps" { dose.reps = min(dose.reps ?? 8, 10) }
            if dose.kind == "time" { dose.seconds = min(dose.seconds ?? 30, block == .prep ? 30 : 60) }
            if block == .mobility, decision.mobilityPurpose != .preTraining { dose.sets = min(item.defaultDose.sets, 2) }
            rest = block == .prep ? 10 : 15
        case .power:
            // Fast work is dosed by quality (docs/TRAINING-RESEARCH.md §3): few
            // reps at full intent, rest long enough that every rep stays fast.
            dose.sets = decision.sessionType == .primer ? 2 : (inSeason ? 3 : 4)
            if stage == .foundation { dose.sets = min(dose.sets, 3) }
            switch quality {
            case .strengthSpeed:
                if dose.kind == "reps" { dose.reps = min(dose.reps ?? 3, 3) }
                rest = 120
                effort = "Lift fast. Stop when it gets slow."
            case .reactive:
                if dose.kind == plyometricDoseKind { dose.contacts = min(dose.contacts ?? 5, stage == .performance ? 8 : stage == .foundation ? 5 : 6) }
                if dose.kind == "reps" { dose.reps = min(dose.reps ?? 5, 5) }
                rest = 90
                effort = "Off the ground fast."
            case .acceleration, .maxVelocity, .changeOfDirection:
                if dose.kind == "reps" { dose.reps = min(dose.reps ?? 4, 4) }
                if dose.kind == "distance" { dose.metres = min(dose.metres ?? 20, quality == .maxVelocity ? 30 : 20) }
                rest = quality == .maxVelocity ? 150 : 120
                effort = "Run fast. Stop when you get slower."
            case .deceleration:
                if dose.kind == "reps" { dose.reps = min(dose.reps ?? 4, 5) }
                if dose.kind == plyometricDoseKind { dose.contacts = min(dose.contacts ?? 5, 5) }
                rest = 60
                effort = "Land softly. Stand still for 2 seconds."
            default:
                if dose.kind == "reps" { dose.reps = min(dose.reps ?? 5, 5) }
                if dose.kind == plyometricDoseKind { dose.contacts = min(dose.contacts ?? 5, 6) }
                if dose.kind == "distance" { dose.metres = min(dose.metres ?? 20, 20) }
                rest = profile.pattern == "throw" ? 75 : 90
                effort = "Do every one as fast as you can. Stop when they get slower."
            }
        case .skill:
            // A drill of the athlete's own sport: its own dose, a little less in season.
            dose.sets = min(max(1, item.defaultDose.sets), inSeason || easier ? 2 : 3)
            rest = 45
        case .primaryStrength:
            switch day.experience {
            case .beginner: dose.sets = 3; dose.reps = 10; rest = 90
            case .intermediate: dose.sets = 3; dose.reps = 8; rest = 120
            case .experienced: dose.sets = youth ? 3 : 4; dose.reps = youth ? 6 : 5; rest = youth ? 150 : 180
            }
            // Rest by who is lifting (docs/SESSION-CONSTRUCTION-RESEARCH.md §2): trained adults keep more than two
            // minutes on heavy sets (R2, R5); 60–120 s is enough at lighter loads and for the untrained (R2); young
            // teens recover between moderate sets faster than adults (R6). The exact seconds are ours.
            // Phase 2.6 (owner, Q12): 90 s is the foundation default, not a ceiling — a demanding lift (fatigue 4+)
            // keeps its longer rest, and a short session never buys its time with shorter rest (it drops
            // lower-priority work in `fit` instead).
            if stage == .foundation, profile.fatigue < 4 { rest = min(rest, 90) }
            if decision.sessionType == .afterPractice || decision.sessionType == .primer || decision.sessionType == .travel { dose.sets = 2 }
            if inSeason || easier { dose.sets = max(2, dose.sets - 1) }
            // In season: fewer sets, but the reps stay heavy (Rønnestad 2011).
            if inSeason, day.experience != .beginner, quality == .maxStrength, let reps = dose.reps, dose.kind == "reps",
               !(item.defaultDose.load?.hasPrefix("bodyweight") ?? false) {
                dose.reps = max(youth ? 6 : 4, reps - 2)
            }
            effort = strengthEffort(primary: true, easier: easier, loaded: SessionDuration.isLoaded(item))
            if item.planProfile.isLower, decision.avoids(.highVolumeLowerBody) { dose.sets = 2 }
            if item.planProfile.isLower, decision.reasons.contains(.legsShortBeforeGame) {
                dose.sets = min(dose.sets, 2)
                effort = tr("\(day.Event) in two days. Stop when you could still do 3 more.")
            }
            if dose.kind != "reps" { dose.reps = item.defaultDose.reps }
            // Bodyweight lifts: their own (higher) reps — 2 × 8 air squats isn't main strength.
            if item.defaultDose.load?.hasPrefix("bodyweight") ?? false, let own = item.defaultDose.reps {
                dose.reps = max(dose.reps ?? own, own)
            }
        case .secondaryStrength:
            dose.sets = day.experience == .beginner || inSeason || easier || decision.sessionType == .afterPractice ? 2 : 3
            if dose.kind == "reps" { dose.reps = day.experience == .experienced ? 8 : 10 }
            rest = stage == .foundation ? 75 : 90
            effort = strengthEffort(primary: false, easier: easier, loaded: SessionDuration.isLoaded(item))
            if item.planProfile.isLower, decision.reasons.contains(.legsShortBeforeGame) {
                dose.sets = min(dose.sets, 2)
                effort = tr("\(day.Event) in two days. Stop when you could still do 3 more.")
            }
        case .accessory:
            dose.sets = day.experience == .experienced && !inSeason ? 3 : 2
            if dose.kind == "reps" { dose.reps = min(max(dose.reps ?? 10, 8), 15) }
            rest = item.planProfile.role == "trunk" ? 40 : 45
            switch quality {
            case .injuryPrevention where profile.group == "hamstring-eccentric" || profile.group == "knee-eccentric":
                // Eccentric work: few, slow, high-quality reps (in season a small dose keeps the effect).
                if dose.kind == "reps" { dose.reps = min(item.defaultDose.reps ?? 6, 6) }
                dose.sets = inSeason || stage == .foundation ? 2 : 3
                rest = 90
                effort = "Go down slowly. Falling the last bit is fine."
            case .injuryPrevention: effort = "Slow and controlled."
            case .stability: effort = "Stop when you start to shake or sag."
            case .deceleration: effort = "Land softly. Stand still for 2 seconds."
            default: break
            }
        case .conditioning:
            if let rx = conditioning {
                dose = Dose(kind: "time", sets: rx.reps, seconds: rx.workSeconds)
                rest = rx.restSeconds
                effort = rx.effort
            }
        }
        // "Right here": two sets of eight, short rests (nothing is heavy), a hold instead of reps stays a hold.
        if decision.starts(.rightHere), ![.prep, .mobility, .cooldown].contains(block) {
            dose.sets = 2
            if dose.kind == "reps" { dose.reps = StarterRules.rightHereReps }
            if dose.kind == "time" { dose.seconds = min(dose.seconds ?? 20, 20) }
            rest = 45
        }
        if let extra = extraSets[block] { dose.sets = max(extra <= -2 ? min(2, dose.sets) : 1, min(dose.sets + extra, youth ? 3 : 4)) }
        // A region at the week's set ceiling (`WeekBalance`): its smaller work one set lighter.
        if [.secondaryStrength, .accessory].contains(block), dose.sets > 1, quality != .injuryPrevention,
           (profile.isLower && day.setsFull.contains(.lower)) || (profile.isUpper && !profile.isLower && day.setsFull.contains(.upper)) {
            dose.sets -= 1
        }
        if youth, dose.kind == "reps" {
            dose.sets = min(max(dose.sets, 1), 3)
            if let reps = dose.reps { dose.reps = min(max(reps, block == .prep || block == .power ? 1 : 6), 15) }
        }
        // Taper before a tournament or meet: half the sets, the same weights
        // and reps (Bosquet 2007; Part 2, A9). Last, so filling time can't undo it.
        // First sessions back: two sets at most on the strength work.
        if day.gymComeback || StarterRules.isLearning(day), [.primaryStrength, .secondaryStrength, .accessory].contains(block), dose.sets > StarterRules.learningSets {
            dose.sets = StarterRules.learningSets
        }
        if StarterRules.isLearning(day), block == .skill { dose.sets = min(dose.sets, StarterRules.learningSets) }
        if day.tapering, [.primaryStrength, .secondaryStrength, .accessory, .power].contains(block), dose.sets > 1 {
            dose.sets = (dose.sets + 1) / 2
            if dose.kind == plyometricDoseKind, let contacts = dose.contacts { dose.contacts = max(3, contacts / 2) }
        }
        // Easing an area back in after pain (`PainReturn`): its work lighter, last so nothing grows it back.
        if [.primaryStrength, .secondaryStrength, .accessory, .power, .skill].contains(block),
           let eased = PainReturn.stage(for: item, ramp: day.easing) {
            dose.sets = PainReturn.dose(sets: dose.sets, stage: eased.stage)
            effort = PainReturn.effort(area: eased.area, stage: eased.stage)
        }
        return (dose, rest, effort)
    }

    /// How hard a strength set should feel (`StrengthEffort`): by stage, age and today's check-in. Never to failure; no
    /// maximum testing — the effort is felt, not a percentage of a max.
    func strengthEffort(primary: Bool, easier: Bool, loaded: Bool = true) -> String {
        StrengthEffort.of(day: day, stage: stage, primary: primary, easier: easier).line(loaded: loaded, afterBreak: day.isBackFromBreak)
    }

    // MARK: Fitting the time

    /// Inside the fast block: landing skill, then sprints, then the reactive
    /// work, then jumps and throws — the most neurally demanding first.
    static func fastRank(_ profile: ExerciseProfile) -> Int {
        switch profile.trains {
        case .deceleration: 0
        case .acceleration, .maxVelocity, .changeOfDirection: 1
        case .reactive: 2
        case .strengthSpeed: 3
        default: profile.pattern == "throw" ? 5 : 4
        }
    }

    func planned() -> [GeneratedPlannedItem] {
        let order: [SessionBlock] = SessionBlock.allCases
        let sorted = picks.enumerated().sorted { lhs, rhs in
            let l = order.firstIndex(of: lhs.element.block) ?? 0, r = order.firstIndex(of: rhs.element.block) ?? 0
            if l != r { return l < r }
            if lhs.element.block == .power {
                let a = Self.fastRank(lhs.element.item.planProfile), b = Self.fastRank(rhs.element.item.planProfile)
                if a != b { return a < b }
            }
            return lhs.offset < rhs.offset
        }.map(\.element)
        // Trunk work never outweighs the main work (phase 2.4): a trunk exercise gets no more sets than the
        // session's main lift, except on a core focus.
        let mainSets = sorted.filter { $0.block == .primaryStrength }.map { dose($0.item, block: $0.block).0.sets }.max()
        // Ramp-up before a loaded main lift (docs/SESSION-CONSTRUCTION-RESEARCH.md §3: one or two lighter specific
        // sets, the last near the working weight). The time model counts the same sets (`SessionDuration`).
        let firstLoaded = sorted.firstIndex { $0.block == .primaryStrength && SessionDuration.isLoaded($0.item) }
        return sorted.enumerated().map { index, pick in
            var (dose, rest, effort) = dose(pick.item, block: pick.block)
            if let mainSets, decision.gymFocus != .core, pick.item.planProfile.role == "trunk", dose.sets > mainSets {
                dose.sets = max(1, mainSets)
            }
            // The lighter week of the cycle (phase 2.5), applied here and only here: one set fewer on the work (at
            // least one), 40 % fewer jumps; the warm-up, mobility and cool-down stay whole.
            // Phase 2.6 (owner, Q10): one reduction, by one hierarchy — pain return, then a taper, then the first
            // sessions back, then the deload. Work already cut by one of the earlier ones isn't cut again.
            let alreadyReduced = day.tapering || day.gymComeback || PainReturn.stage(for: pick.item, ramp: day.easing) != nil
            if decision.reasons.contains(.deloadWeek), !ignoreDeload, ![.prep, .mobility, .cooldown].contains(pick.block), !alreadyReduced {
                dose = Deload.lighter(dose)
            }
            var item = GeneratedPlannedItem(itemSlug: pick.item.slug, order: index, dose: dose, restSec: rest, rationale: pick.why, quality: pick.quality)
            item.block = pick.block
            item.effort = effort
            item.mainLift = mainLifts.contains(pick.item.slug) ? true : nil
            // Phase 2.6 (owner, Q13): ramp-up sets follow the exercise and its resistance — none before a light,
            // simple loaded move (fatigue 2 or less), one before a moderate one, two before the first demanding
            // lift. A provisional heuristic; never removed to make a session fit (`fit` drops whole exercises).
            if pick.block == .primaryStrength, dose.kind == "reps", SessionDuration.isLoaded(pick.item) {
                let fatigue = pick.item.planProfile.fatigue
                item.rampSets = fatigue <= 2 ? 0 : fatigue >= 4 && index == firstLoaded ? 2 : 1
            }
            return item
        }
    }

    /// The session's time, the one model (`SessionDuration`): work, rest, ramp-up sets, transitions, conditioning.
    func duration(_ items: [GeneratedPlannedItem]) -> SessionDuration {
        SessionDuration.of(items, loaded: { slug in kit.catalogue.item(slug).map(SessionDuration.isLoaded) ?? false },
                           conditioningMinutes: conditioning?.minutes)
    }

    func minutes(_ items: [GeneratedPlannedItem]) -> Int { duration(items).totalMinutes }

    /// Trims to the target (drop the least important first), or — when
    /// there's lots of room — adds an accessory.
    static let pullBalanceWhy = "A bit more pulling than pushing, to balance your shoulders."

    /// The accessory to drop first when the session runs long: the latest
    /// one that isn't keeping pulling level with pressing.
    var trimmableAccessory: Int? {
        picks.lastIndex { $0.block == .accessory && $0.why != Self.pullBalanceWhy } ?? picks.lastIndex { $0.block == .accessory }
    }

    /// A sport item whose own dose is a single timed block of ten minutes or more (steady state, a long tempo).
    static func isLongSportBlock(_ item: CatalogueItem) -> Bool {
        item.defaultDose.kind == "time" && (item.defaultDose.seconds ?? 0) >= 600
    }

    mutating func fit() {
        // Phase 2.7: the lighter week is the athlete's normal session — the same exercises, fitted and grown exactly
        // as a normal week would be — with one set fewer on the work (`planned`). Fitting the lighter doses on their
        // own let a normal week that ran over (trimmed to 3 main sets, fewer exercises) get a lighter week with
        // more exercises and the same 3 sets: more work, not less. Never more exercises than the normal week.
        if decision.reasons.contains(.deloadWeek), !ignoreDeload {
            var normal = self
            normal.ignoreDeload = true
            normal.fit()
            normal.ignoreDeload = false
            self = normal
            return
        }
        let target = decision.durationTarget
        // A new lifter's first three workouts: five exercises after the warm-up, the least important ones go.
        if StarterRules.isLearning(day), [.gymDevelopment, .afterPractice, .travel].contains(decision.sessionType) {
            for _ in 0..<picks.count where picks.filter({ $0.block.part == .workout }).count > StarterRules.learningExercises {
                guard let i = trimmableAccessory ?? picks.lastIndex(where: { $0.block == .secondaryStrength })
                        ?? picks.firstIndex(where: { $0.block == .skill }) ?? picks.lastIndex(where: { $0.block == .power }) else { break }
                picks.remove(at: i)
            }
        }
        var guardCount = 0
        var trimmedHard = false
        // The time there is, is a ceiling (phase 2.5): a session that runs over loses its least important work
        // until it fits; it never runs a few minutes over because they're "close enough".
        while minutes(planned()) > target || runsOver, guardCount < 32 {
            guardCount += 1
            if let i = picks.lastIndex(where: { $0.block == .cooldown }), picks.filter({ $0.block == .cooldown }).count > 1 { picks.remove(at: i); continue }
            // A core session is its trunk work: a long sport drill (a steady erg) goes before the session's own purpose does.
            if decision.gymFocus == .core, let i = picks.firstIndex(where: { $0.block == .skill }) { picks.remove(at: i); continue }
            // Phase 2.7: the same for every session that runs over — a timed sport block of ten minutes or more
            // (a 45-minute steady ride, a 30-minute erg) is the sport's own training, not a drill; it never pushes a
            // strength session past the time there is or crowds out its main work.
            if let i = picks.firstIndex(where: { $0.block == .skill && Self.isLongSportBlock($0.item) }) { picks.remove(at: i); continue }
            if picks.filter({ $0.block == .accessory }).count > 2, let i = trimmableAccessory { picks.remove(at: i); continue }
            if picks.filter({ $0.block == .power }).count > 1, let i = picks.lastIndex(where: { $0.block == .power }) { picks.remove(at: i); continue }
            if picks.filter({ $0.block == .prep }).count > 3, let i = picks.lastIndex(where: { $0.block == .prep }) { picks.remove(at: i); continue }
            if picks.filter({ $0.block == .secondaryStrength }).count > 1, let i = picks.lastIndex(where: { $0.block == .secondaryStrength }) { picks.remove(at: i); continue }
            if picks.filter({ $0.block == .accessory }).count > 1, let i = trimmableAccessory { picks.remove(at: i); continue }
            // Still too long for the time there is (a 20-minute day): fewer
            // sets first, then the smaller strength work, then the fast work.
            if extraSets[.secondaryStrength, default: 0] > -1, picks.contains(where: { $0.block == .secondaryStrength }) { extraSets[.secondaryStrength] = -1; trimmedHard = true; continue }
            if extraSets[.primaryStrength, default: 0] > -1, picks.contains(where: { $0.block == .primaryStrength }) { extraSets[.primaryStrength] = -1; trimmedHard = true; continue }
            if let i = picks.lastIndex(where: { $0.block == .secondaryStrength }) { picks.remove(at: i); trimmedHard = true; continue }
            if let i = picks.lastIndex(where: { $0.block == .power }) { picks.remove(at: i); trimmedHard = true; continue }
            if picks.filter({ $0.block == .prep }).count > 2, let i = picks.lastIndex(where: { $0.block == .prep }) { picks.remove(at: i); trimmedHard = true; continue }
            if let i = trimmableAccessory { picks.remove(at: i); trimmedHard = true; continue }
            // Minutes the athlete said they have are a limit, not a wish: whole exercises go until it fits. Never the last
            // two warm-up moves or the lighter sets before a heavy lift; when that is still too long, the page says so.
            if runsOver, let i = expendable { picks.remove(at: i); trimmedHard = true; continue }
            // A twenty-minute day for somebody who rests long between heavy sets: the drill goes (the day before a game it
            // stays, `expendable`), then one more set of the main lifts (never under two).
            if picks.contains(where: { $0.block == .primaryStrength }) {
                if decision.sessionType != .primer, let i = picks.lastIndex(where: { $0.block == .skill }) { picks.remove(at: i); trimmedHard = true; continue }
                if extraSets[.primaryStrength, default: 0] > -2 { extraSets[.primaryStrength] = -2; trimmedHard = true; continue }
            }
            break
        }
        // Trimmed to fit: never grown back past the time.
        if trimmedHard { return }
        // The first workouts end when their work is done; nothing is added to fill the time.
        if StarterRules.isLearning(day) || decision.starts(.rightHere) { return }
        let fitted = self
        grow()
        if runsOver { self = fitted }
    }

    /// Longer than the minutes the athlete said they have today, to the second.
    var runsOver: Bool {
        guard let told = day.context.minutes else { return false }
        return duration(planned()).totalSeconds > told * 60
    }

    /// The next thing to leave out when nothing smaller is left: the finisher, the sport drill, the second main lift.
    /// The day before a game the sharp drill stays and the light lift goes, unless the drill alone is too long.
    var expendable: Int? {
        let primer = decision.sessionType == .primer
        if ![.conditioning, .recovery].contains(decision.sessionType), let i = picks.lastIndex(where: { $0.block == .conditioning }) { return i }
        if let i = picks.lastIndex(where: { $0.block == .skill }) {
            var sharp = self
            sharp.picks.removeAll { ![.prep, .skill].contains($0.block) }
            if !primer || sharp.runsOver { return i }
        }
        if picks.filter({ $0.block == .primaryStrength }).count > (primer ? 0 : 1) { return picks.lastIndex { $0.block == .primaryStrength } }
        if picks.filter({ $0.block == .mobility }).count > 1 { return picks.lastIndex { $0.block == .mobility } }
        return nil
    }

    /// Fills a session that came out well short of its target with the
    /// next most useful thing for that kind of session — never filler.
    mutating func grow() {
        let target = decision.durationTarget
        func short(_ margin: Int) -> Bool { minutes(planned()) < target - margin }
        // Only a developing session adds volume (Phase 2.3). Keeping strength covers its main patterns
        // at the kept dose — no extra sets, no accessories; a lighter day or a comeback ends when its
        // work is done. At most a couple of minutes of easy range, never filler.
        // A decision from before intents existed reads as develop (unchanged behaviour).
        let intent = decision.intent ?? .develop
        let developing = intent == .develop
        let maintaining = intent == .maintain
        // A lighter week never grows on its own: `fit` builds it as the normal week (`ignoreDeload`, grown here like
        // any normal week), then `planned` takes one set off the work.
        let endsWhenDone = !developing && !(maintaining && decision.sessionType == .gymDevelopment && decision.gymFocus == nil)
        if endsWhenDone, [.gymDevelopment, .afterPractice].contains(decision.sessionType) {
            if short(5) { pickGroup(.cooldown, ["mobility-hip", "mobility-thoracic"], role: "mobility", why: "A few easy minutes to finish.") }
            return
        }
        switch decision.sessionType {
        case .gymDevelopment where decision.gymFocus.map { !day.setsFull.isDisjoint(with: $0.regions) } ?? false:
            // A focus at the week's set ceiling: shorter is the point — only a little easy range to finish.
            if short(5) { pickGroup(.cooldown, ["mobility-hip", "mobility-thoracic"], role: "mobility", why: "A few easy minutes to finish.") }
        case .gymDevelopment where decision.gymFocus != nil:
            // The athlete's own focus: more good sets of the anchors, then one
            // more accessory of the same focus — never another body part.
            if short(8) { extraSets[.primaryStrength] = 1 }
            if short(8) { extraSets[.secondaryStrength] = 1 }
            // One more accessory of the same focus at most — never a loop of them, and none for core
            // on its own (core rides along in every session; a second hour of it is padding).
            if short(8), let focus = decision.gymFocus, focus != .core {
                for groups in GymSlots.accessories(focus) {
                    if pickAccessory(groups, avoid: day.gym?.lastAccessories ?? [], why: accessoryWhy(groups.first ?? "")) { break }
                }
            }
            if short(5) { pickGroup(.cooldown, ["mobility-hip", "mobility-thoracic"], role: "mobility", why: "A few easy minutes to finish.") }
        case .gymDevelopment where !day.setsFull.isEmpty:
            if short(5) { pickGroup(.cooldown, ["mobility-hip", "mobility-thoracic"], role: "mobility", why: "A few easy minutes to finish.") }
        case .gymDevelopment:
            // More good sets of the main work first, then more exercises. Keeping strength: the patterns,
            // not the volume (in season ≤ 2 sets per main lift — intensity kept, volume cut).
            if developing, short(8) { extraSets[.primaryStrength] = 1 }
            if developing, short(8) { extraSets[.secondaryStrength] = 1 }
            if short(10), !decision.avoids(.highVolumeLowerBody), decision.legBudget >= 2,
               !picks.contains(where: { $0.block == .secondaryStrength && $0.item.planProfile.isLower }) {
                pickGroup(.secondaryStrength, ["single-leg-knee", "single-leg-hip", "single-leg-lateral"], why: "One leg at a time, the way you run, turn and land.")
            }
            if developing, short(8) { pickGroup(.accessory, ["carry", "hamstring-eccentric", "shoulder-health", "calf-ankle"], why: "A little extra to help prevent injuries, while there's time.") }
            if short(5) { pickGroup(.cooldown, ["mobility-hip", "mobility-thoracic"], role: "mobility", why: "A few easy minutes to finish.") }
        case .afterPractice where !day.setsFull.isEmpty:
            if short(5) { pickGroup(.cooldown, ["mobility-hip", "mobility-thoracic"], role: "mobility", why: "A few easy minutes to finish.") }
        case .afterPractice:
            if short(6) { pickGroup(.accessory, ["shoulder-health", "grip", "neck"], why: "Small shoulder work for throwing, tackling and falling.") }
            if short(6), decision.legBudget >= 1 { pickGroup(.accessory, ["hamstring-eccentric", "calf-ankle"], why: "A few sets that help protect your thighs and ankles.") }
            if short(6) { pickGroup(.accessory, ["anti-lateral", "anti-extension", "carry"], role: "trunk", why: "A second core exercise, from another direction.") }
            if short(4) { pickGroup(.cooldown, ["mobility-hip", "mobility-thoracic", "breathing"], why: "Easy stretching and slow breathing to finish.") }
            if short(4) { pickGroup(.cooldown, ["breathing", "mobility-spine"], why: "Slow breathing helps your body calm down.") }
        case .primer:
            if short(6) { pickGroup(.cooldown, ["mobility-hip", "mobility-flow"], why: "Easy stretching to finish. Nothing tiring.") }
        case .mobility where decision.mobilityPurpose != .preTraining:
            var guardCount = 0
            while short(3), guardCount < 2 {
                guardCount += 1
                let groups = decision.mobilityPurpose == .preTraining ? ["hip-activation", "sprint-mechanics", "mobility-ankle"]
                    : ["mobility-hamstring", "mobility-ankle", "mobility-shoulder", "mobility-hip", "mobility-spine"]
                if !pickGroup(.mobility, groups, why: "More easy stretching for the parts your sport uses most.") { break }
            }
        default:
            break
        }
    }

    // MARK: Output

    func session() -> GeneratedSession {
        let items = planned()
        let trained = SessionTrains.trained(decision.primaryTargets, by: items, catalogue: kit.catalogue)
        let title: String
        switch decision.sessionType {
        case .mobility: title = decision.mobilityPurpose?.title ?? "Stretching"
        case .conditioning: title = decision.conditioning?.title ?? "Endurance"
        case .gymDevelopment where decision.gymFocus != nil:
            let focus = decision.gymFocus ?? .full
            title = focus == .lower && decision.legBudget < 2 ? "Legs, light" : focus.title
        case .gymDevelopment:
            title = decision.sessionType.title
        case .travel where decision.starts(.rightHere): title = "Full body"
        case .afterPractice where day.practiceWord == "training": title = "After training"
        default: title = decision.sessionType.title
        }
        var session = GeneratedSession(date: day.date, title: title, focusQualities: trained.map(\.rawValue),
                                       estimatedMinutes: decision.sessionType == .rest ? 0 : max(1, minutes(items)), items: items)
        session.duration = decision.sessionType == .rest ? nil : duration(items)
        // What the builder itself decided joins the decision's reasons.
        var built = decision
        // Decided, but nothing the athlete has fits (no bike or rower for a finisher indoors): the session doesn't promise
        // minutes of conditioning that aren't in it, and doesn't explain them (review of 782b74c).
        if built.conditioning != nil, conditioning == nil {
            built.conditioning = nil
            built.conditioningMinutes = 0
            built.reasons.removeAll { [.conditioningGap, .strengthBeforeCardio].contains($0) }
        } else if let conditioning, built.sessionType != .conditioning {
            built.conditioningMinutes = conditioning.minutes
        }
        // Only what survived the time fit.
        let groups = Set(items.compactMap { kit.catalogue.item($0.itemSlug)?.planProfile.group })
        var extra = addedReasons.filter { reason in
            switch reason {
            case .sportInjuryRisk: return risks.contains { !groups.isDisjoint(with: $0.groups) }
            case .pullBalancesPush: return items.contains { $0.rationale.hasPrefix("A bit more pulling than pushing") }
            default: return true
            }
        }
        if landingsLimited { extra.append(kit.jumpedYesterday ? .jumpsYesterday : .landingsCapped) }
        for reason in extra where !built.reasons.contains(reason) { built.reasons.append(reason) }
        session.decision = built
        session.explanation = PlanExplanation.make(decision: built, day: day, items: items, catalogue: kit.catalogue, conditioning: conditioning)
        return session
    }
}
