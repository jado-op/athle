import Foundation

/// Reported pain decides what's trained today: nothing that loads a sore
/// area (§2: no session for that body area until the athlete clears it).
/// Leg pain takes out squats, lunges, jumps and sprints; each one is
/// swapped for an exercise with the same purpose that leaves the area
/// alone, or left out when there is none. Never a diagnosis.
public enum PainFilter {
    /// A muscle counts as loaded from this share of the work.
    static let threshold = 0.3

    static let quads: Set<String> = ["rectus-femoris", "vastus-lateralis", "vastus-medialis"]
    static let hamstrings: Set<String> = ["biceps-femoris", "semitendinosus", "semimembranosus"]
    static let calves: Set<String> = ["gastrocnemius", "soleus", "tibialis-anterior", "peroneals", "foot-intrinsics"]
    static let hips: Set<String> = ["gluteus-maximus", "gluteus-medius", "gluteus-minimus", "adductors", "iliopsoas",
                                    "deep-hip-rotators", "tensor-fasciae-latae"]

    /// The muscles each area covers.
    public static func muscles(for area: PainArea) -> Set<String> {
        switch area {
        case .leg: quads.union(hamstrings).union(calves).union(["adductors"])
        case .knee: quads.union(hamstrings).union(["gastrocnemius"])
        case .ankle: calves
        case .hip: hips.union(["rectus-femoris"])
        case .back: ["erector-spinae", "quadratus-lumborum", "multifidus", "latissimus-dorsi", "rhomboids",
                     "trapezius-middle", "trapezius-lower", "teres-major"]
        case .shoulder: ["deltoid-anterior", "deltoid-lateral", "deltoid-posterior", "infraspinatus", "teres-minor", "teres-major",
                         "serratus-anterior", "pectoralis-major", "pectoralis-minor", "trapezius-upper"]
        case .chest: ["pectoralis-major", "pectoralis-minor", "serratus-anterior", "deltoid-anterior"]
        case .core: ["rectus-abdominis", "obliques-external", "obliques-internal", "transverse-abdominis", "quadratus-lumborum"]
        case .arm: ["biceps-brachii", "triceps-brachii", "brachialis", "brachioradialis", "forearm-flexors", "forearm-extensors"]
        case .neck: ["neck-extensors", "sternocleidomastoid", "trapezius-upper", "levator-scapulae"]
        // Not a muscle group: handled by `isUnplaced` (only gentle mobility).
        case .head, .other: []
        }
    }

    /// Pain we can't place on a muscle group (a head knock, "somewhere else"):
    /// only mobility and breathing stay, nothing loaded.
    static func isUnplaced(_ area: PainArea) -> Bool {
        area == .head || area == .other
    }

    /// Pain in the lower body rules out jumping and running on it too.
    static func isLowerBody(_ area: PainArea) -> Bool {
        [.leg, .knee, .ankle, .hip].contains(area)
    }

    /// Whether the item loads any of these areas.
    public static func loads(_ item: CatalogueItem, areas: Set<PainArea>) -> Bool {
        guard !areas.isEmpty else { return false }
        if areas.contains(where: isUnplaced) {
            // Only easy mobility and breathing: no load, no jumps, no sprints.
            let gentle = (item.qualities["hip-mobility"] ?? 0) >= 0.7 || item.slug.contains("breathing") || item.slug.contains("stretch")
            return !gentle || item.defaultDose.kind == plyometricDoseKind
        }
        let sore = areas.reduce(into: Set<String>()) { $0.formUnion(muscles(for: $1)) }
        if item.muscles.contains(where: { sore.contains($0.key) && $0.value >= threshold }) { return true }
        if areas.contains(where: isLowerBody), ["contacts", "distance"].contains(item.defaultDose.kind) { return true }
        return areas.contains { loadsJoint(item, area: $0) }
    }

    // MARK: Joints (docs/ENGINE-AUDIT.md, phase 2 §1)
    //
    // A muscle list doesn't say everything a movement asks of a joint: a band-assisted
    // pull-up is "lats and biceps" but hangs the whole body from the shoulders; a goblet
    // squat holds a weight in the hands; a plank rests on the shoulders. So on top of the
    // muscles, an exercise loads a painful area when its movement pattern moves or holds
    // that joint, when the hands hold an external load (upper areas), or when the body
    // rests on the arms. Deliberately broad: while pain is open the conservative rule
    // stays until a qualified professional has reviewed a narrower one — this is a
    // software rule, not a clinical judgement.

    /// Equipment held in the hands or across the shoulders.
    static let heldLoad: Set<String> = ["barbell", "dumbbell", "kettlebell", "trap-bar", "med-ball", "landmine",
                                        "cable-machine", "weight-plate", "sled", "lat-pulldown", "pull-up-bar"]
    /// Words in a slug or pose that put the body's weight on the arms.
    static let onArms = ["plank", "push-up", "crawl", "bear-", "burpee", "climber", "dip", "pike", "handstand",
                         "wheelbarrow", "inchworm", "get-up"]
    static let lowerPatterns: Set<String> = ["squat", "hinge", "unilateral-lower", "jump", "sprint", "deceleration",
                                             "change-of-direction", "locomotion", "balance"]

    /// Positions that put the body's weight on a bent leg, whatever the exercise is for (N074): a deep squat held as a
    /// stretch still sits on the knee, though its muscles say "adductors" and its pattern says "mobility". Read from the
    /// slug and the pose the figure takes, so a new stretch in the same position is caught without a new rule.
    static let bentLegLoad: [(word: String, areas: Set<PainArea>)] = [
        ("squat", [.knee, .ankle, .hip, .leg]), ("lunge", [.knee, .ankle, .hip, .leg]),
        // One leg forward and bent under the body; the shin turned under it; the front knee pushed over the toes; kneeling back.
        ("worlds-greatest-stretch", [.knee, .ankle, .hip, .leg]), ("pigeon", [.knee, .hip]),
        ("knee-to-wall", [.knee, .ankle]), ("couch-stretch", [.knee, .hip, .leg]),
    ]

    static func holdsBentLeg(_ item: CatalogueItem, area: PainArea) -> Bool {
        let words = "\(item.slug) \(item.startPose) \(item.endPose)"
        return bentLegLoad.contains { $0.areas.contains(area) && words.contains($0.word) }
    }

    /// Every movement pattern the joint rules below know (the packs' `profile.pattern`). A pattern outside this
    /// list is unknown, and unknown is never read as safe.
    static let knownPatterns: Set<String> = ["skill", "sprint", "locomotion", "change-of-direction", "jump", "deceleration",
                                             "throw", "hinge", "squat", "unilateral-lower", "push", "pull", "isolation",
                                             "anti-rotation", "carry", "conditioning", "balance", "mobility", "rotation", "breathing"]

    /// Whether the movement loads the joint of this area beyond what its muscles say.
    ///
    /// Unknown joint involvement is never taken as evidence that an item is safe (owner, 2026-12-13): an item
    /// without a profile, with a pattern the rules don't know, or a sport skill drill (697 drills whose profile
    /// says "skill" — practice of the sport itself, standing, running, throwing or swinging, with no joint
    /// breakdown) counts as loading every placed painful area. While pain is open, sport practice is the athlete's
    /// "stop and get checked", not a drill in the gym.
    static func loadsJoint(_ item: CatalogueItem, area: PainArea) -> Bool {
        if area == .head || area == .other { return false }
        guard let profile = item.profile else { return true }
        let pattern = profile.pattern
        // Before the role exceptions below: a stretch in a loaded position is still a loaded position (N074).
        if holdsBentLeg(item, area: area) { return true }
        if pattern == "skill" || profile.role == "skill" || !knownPatterns.contains(pattern) { return true }
        let words = "\(item.slug) \(item.startPose) \(item.endPose)"
        let restsOnArms = onArms.contains { words.contains($0) }
        let held = !heldLoad.isDisjoint(with: item.equipment)
        let upperWork = profile.regions.contains("upper") && profile.role != "mobility" && profile.role != "recovery"
        let lowerWork = profile.regions.contains("lower") && profile.role != "mobility" && profile.role != "recovery"
        let armsHoldBand = !Set(["band", "cable-machine"]).isDisjoint(with: item.equipment)
            && ["rotation", "anti-rotation", "pull", "push"].contains(pattern)
        switch area {
        case .shoulder:
            return ["push", "pull", "throw", "carry"].contains(pattern) || upperWork || restsOnArms || held || armsHoldBand
        case .arm:
            return ["push", "pull", "throw", "carry"].contains(pattern) || upperWork || restsOnArms || held || armsHoldBand
                || (item.qualities["grip"] ?? 0) >= threshold
        case .chest:
            return ["push", "throw"].contains(pattern) || restsOnArms || (held && upperWork)
        case .neck:
            // A bar across the back, a load in the hands, overhead work and hard landings.
            return ["carry", "throw"].contains(pattern) || item.equipment.contains("barbell") || held && upperWork
                || item.slug.contains("overhead") || item.slug.contains("shrug") || profile.impact >= 2
        case .back:
            return ["hinge", "carry", "rotation", "throw"].contains(pattern) || (pattern == "squat" && held)
                || item.equipment.contains("barbell") || profile.impact >= 2
        case .core:
            return ["rotation", "anti-rotation", "throw", "carry"].contains(pattern) || profile.role == "trunk"
        case .hip, .leg:
            return lowerPatterns.contains(pattern) || profile.impact >= 1 || (pattern == "conditioning" && lowerWork)
        case .knee:
            return lowerPatterns.subtracting(["hinge"]).contains(pattern) || profile.impact >= 1
                || (pattern == "conditioning" && lowerWork)
        case .ankle:
            return lowerPatterns.subtracting(["hinge"]).contains(pattern) || profile.impact >= 1 || pattern == "carry"
                || (pattern == "conditioning" && lowerWork)
        case .head, .other:
            return false
        }
    }

    /// Today's session without anything that loads a sore area: swapped
    /// (via `replace`) where there's a fitting alternative, left out where not.
    public static func apply(to session: GeneratedSession, areas: Set<PainArea>, catalogue: Catalogue,
                             replace: (GeneratedPlannedItem, GeneratedSession) -> GeneratedPlannedItem?) -> GeneratedSession {
        guard !areas.isEmpty else { return session }
        var items: [GeneratedPlannedItem] = []
        for item in session.items {
            guard let catalogueItem = catalogue.item(item.itemSlug), loads(catalogueItem, areas: areas) else {
                items.append(item)
                continue
            }
            let current = GeneratedSession(date: session.date, title: session.title, focusQualities: session.focusQualities,
                                           estimatedMinutes: session.estimatedMinutes, items: items + session.items.filter { $0.order > item.order })
            if let swap = replace(item, current), let swapItem = catalogue.item(swap.itemSlug), !loads(swapItem, areas: areas) {
                items.append(swap)
            }
        }
        let ordered = items.enumerated().map { index, item in
            GeneratedPlannedItem(itemSlug: item.itemSlug, order: index, dose: item.dose, restSec: item.restSec,
                                 rationale: item.rationale, quality: item.quality)
        }
        let minutes = ordered.reduce(0) { $0 + PlanGenerator.estimatedMinutes(dose: $1.dose, restSec: $1.restSec) }
        var safe = GeneratedSession(date: session.date, title: session.title, focusQualities: session.focusQualities,
                                    estimatedMinutes: minutes, items: ordered)
        safe.slot = session.slot
        return safe
    }
}

/// Today's workouts with today's pain taken into account — the one place
/// Home, Workout, the Watch and the widget get them from.
@MainActor
enum TodaysPain {
    /// Today's pain, else the open follow-up (pain said last night or on an
    /// earlier day, not yet said gone): its areas stay out of the workout.
    static func areas(now: Date = .now) -> Set<PainArea> {
        // Both: today's pain never hides a knee still open from Monday.
        Set(PainStore.report(on: now)?.areas ?? []).union(PainFollowUp.pending(on: now)?.areas ?? [])
    }

    static func apply(_ session: GeneratedSession, athlete: Athlete, catalogue: Catalogue) -> GeneratedSession {
        let areas = areas()
        guard !areas.isEmpty else { return session }
        let input = WeeklyPlan.input(for: athlete, catalogue: catalogue, painAreas: areas)
        return PainFilter.apply(to: session, areas: areas, catalogue: catalogue) { item, current in
            input.flatMap { PlanGenerator.replacement(for: item, in: current, input: $0, turn: 0) }
        }
    }
}
