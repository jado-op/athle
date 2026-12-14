import Foundation

/// Phase 2.4 — exercise intelligence. How the main lifts are ranked, which power groups a sport gets first,
/// and what each exercise in a session is for. Everything here is internal: no class or rank is ever shown to
/// the athlete as a score. Audit and rationale: docs/ENGINE-AUDIT.md §13.3–13.5.

/// What an exercise contributes in a session (internal only).
public enum ExposureClass: String, Codable, Sendable, CaseIterable {
    /// The sport's own movement: a competition lift, a drill of the sport.
    case direct
    /// Trains a quality the sport leans on (a rotational throw for a golfer).
    case supporting
    /// General strength or fitness, useful for any athlete.
    case general
    /// Learning a movement: technique first, load later.
    case competence
    /// Warm-up and range before the work.
    case prep
    /// Keeping what was built (in season): same weight, clean reps.
    case maintenance
    /// Cool-down, easy movement.
    case recovery

    /// Classifies one exercise for one session. `weights` are the sport's (and position's, and goals') quality weights.
    public static func of(_ item: CatalogueItem, profile: ExerciseProfile, sport: String?, weights: [String: Double],
                          stage: TrainingStage, intent: TrainingIntent?) -> ExposureClass {
        switch profile.role {
        case "prep", "mobility": return .prep
        case "recovery", "cooldown": return .recovery
        default: break
        }
        if PrimaryRanking.anchorRank(item.slug, sport: sport) != nil { return .direct }
        if profile.role == "skill", item.itemSportSlug != nil, item.itemSportSlug == sport { return .direct }
        let strength = ["primary", "secondary", "accessory", "trunk"].contains(profile.role)
        if intent == .maintain, strength { return .maintenance }
        if stage == .foundation, strength || profile.role == "power" { return .competence }
        let top = item.qualities.max { $0.value != $1.value ? $0.value < $1.value : $0.key > $1.key }?.key
        if let top, (weights[top] ?? 0) >= 0.5 { return .supporting }
        return .general
    }
}

/// Ranks the main lift of a slot after eligibility (safety, equipment, supervision, experience — `SessionBuilder.fits`)
/// has removed everything the athlete may not do. The order, first difference wins:
/// 0. a main lift (role primary) before a smaller exercise of the same group;
/// 1. competence — a new lifter (foundation stage or beginner) gets the plain base movement with the least technique;
/// 2. the sport's own competition lift (powerlifting's squat, bench, deadlift) for everyone else;
/// 3. plain before variant (tempo and constraint versions last): variants are for a reason, not for variety;
/// 4. relevance to the sport and the goals (yesterday's penalty already taken out: a main lift stays put);
/// 5. the slug, so ties never depend on order.
/// Then the choice: foundation, beginners and competition lifts keep the top one; others take the top two in turn,
/// one per four-week block — planned variation, never a daily draw.
public enum PrimaryRanking {
    public struct Candidate: Sendable {
        public let item: CatalogueItem
        public let profile: ExerciseProfile
        public let score: Double
        public init(item: CatalogueItem, profile: ExerciseProfile, score: Double) {
            self.item = item
            self.profile = profile
            self.score = score
        }
    }

    /// The sport's competition lifts, in order. Only sports whose competition *is* a lift.
    static let competitionLifts: [String: [String]] = [
        "powerlifting": ["barbell-back-squat", "bench-press", "barbell-deadlift"],
        "weightlifting": ["barbell-front-squat", "barbell-back-squat"],
    ]

    /// Where the slug sits in the sport's competition lifts, or nil.
    public static func anchorRank(_ slug: String, sport: String?) -> Int? {
        guard let sport, let lifts = competitionLifts[sport] else { return nil }
        return lifts.firstIndex(of: slug)
    }

    static func variantRank(_ item: CatalogueItem) -> Int {
        guard let variant = item.variant else { return 0 }
        return ["tempo", "constraint"].contains(variant.axis) ? 2 : 1
    }

    /// True when `a` ranks before `b`.
    public static func before(_ a: Candidate, _ b: Candidate, sport: String?, learning: Bool) -> Bool {
        // A main lift before a smaller exercise that happens to share its group (a bodyweight squat).
        let pa = a.profile.role == "primary" ? 0 : 1, pb = b.profile.role == "primary" ? 0 : 1
        if pa != pb { return pa < pb }
        if learning {
            let va = a.item.variant == nil ? 0 : 1, vb = b.item.variant == nil ? 0 : 1
            if va != vb { return va < vb }
            if a.profile.technique != b.profile.technique { return a.profile.technique < b.profile.technique }
        } else {
            let ra = anchorRank(a.item.slug, sport: sport) ?? 99, rb = anchorRank(b.item.slug, sport: sport) ?? 99
            if ra != rb { return ra < rb }
        }
        let va = variantRank(a.item), vb = variantRank(b.item)
        if va != vb { return va < vb }
        if a.score != b.score { return a.score > b.score }
        return a.item.slug < b.item.slug
    }

    public static func ranked(_ candidates: [Candidate], sport: String?, learning: Bool) -> [Candidate] {
        candidates.sorted { before($0, $1, sport: sport, learning: learning) }
    }

    /// The lift for this slot in this four-week block.
    public static func choose(_ candidates: [Candidate], sport: String?, stage: TrainingStage,
                              experience: TrainingExperience, block: Int) -> Candidate? {
        let learning = stage == .foundation || experience == .beginner
        let order = ranked(candidates, sport: sport, learning: learning)
        guard let first = order.first else { return nil }
        if learning || anchorRank(first.item.slug, sport: sport) != nil || order.count == 1 { return first }
        return order[abs(block) % 2]
    }

    /// Power groups for this sport: the groups whose quality the sport weighs most come first, in the slots the
    /// listed groups already hold (groups without a quality — Olympic pulls, landings — keep their place).
    /// A golfer's rotational throw before a chest pass; a volleyball middle's vertical jump before a broad jump.
    /// Jumps and throws keep their listed order as kinds, unless the sport weighs no jump quality but a throw (golf).
    public static func powerOrder(_ groups: [String], weights: [String: Double]) -> [String] {
        let quality: [String: String] = [
            // A chest pass has no sport quality of its own: it ranks behind any throw the sport weighs.
            "throw-chest": "chest-pass", "throw-rotational": "rotational-power", "throw-overhead": "overhead-power",
            "jump-vertical": "vertical-power", "jump-horizontal": "horizontal-power", "jump-lateral": "lateral-power",
        ]
        let slots = groups.indices.filter { quality[groups[$0]] != nil }
        guard slots.count > 1 else { return groups }
        func weight(_ group: String) -> Double { weights[quality[group]!] ?? 0 }
        // Stable within a kind: throws among throws, jumps among jumps; equal weights keep the listed order.
        func sortedKind(_ isJump: Bool) -> [String] {
            let kind = slots.map { groups[$0] }.filter { $0.hasPrefix("jump") == isJump }
            return kind.enumerated().sorted { a, b in
                weight(a.element) != weight(b.element) ? weight(a.element) > weight(b.element) : a.offset < b.offset
            }.map(\.element)
        }
        let jumps = sortedKind(true), throws_ = sortedKind(false)
        // The kinds keep their listed order, unless the sport weighs no jump quality and does weigh a throw (golf).
        let jumpsFirst = groups[slots[0]].hasPrefix("jump")
        let throwsLead = !jumps.isEmpty && !throws_.isEmpty && jumps.allSatisfy { weight($0) < 0.3 } && throws_.contains { weight($0) >= 0.5 }
        let sorted = jumpsFirst && !throwsLead ? jumps + throws_ : throws_ + jumps
        var out = groups
        for (slot, group) in zip(slots, sorted) { out[slot] = group }
        return out
    }
}

// MARK: - Power types (part D.21, internal)
//
// "Power" is not one thing: a sprint start, a vertical jump, a rotational throw and a hard stop train
// different qualities and transfer to different sports. The week's accounting names the type of each fast
// exercise from its profile (group first, then the trained quality), so a review can see a golfer's power
// was rotational and a sprinter's was acceleration and max velocity. Never shown to the athlete, never a score.

public enum PowerType: String, CaseIterable, Codable, Sendable {
    case acceleration, maxVelocity, vertical, horizontal, lateral, rotational, upperBodyThrow
    case reactive, deceleration, changeOfDirection, repeatedEffort
    /// Phase 2.6: landing skill (stick and hold) is not braking from speed; a partner's cue is not a planned
    /// cut; an Olympic pull, a swing or a push press is loaded power, not a jump.
    case landing, reactiveAgility, loadedPower

    /// The type an exercise trains, or nil when it isn't fast work.
    public static func of(_ profile: ExerciseProfile) -> PowerType? {
        switch profile.group {
        case "sprint-accel", "sprint-accel-drill", "sprint-accel-resisted": return .acceleration
        case "sprint-maxv", "sprint-mechanics": return .maxVelocity
        case "jump-vertical":
            return profile.trains == .reactive ? .reactive : .vertical
        case "olympic", "hinge-ballistic", "push-vertical-power": return .loadedPower
        case "jump-horizontal": return .horizontal
        case "jump-lateral": return .lateral
        case "throw-rotational": return .rotational
        case "throw-chest", "throw-overhead": return .upperBodyThrow
        case "reactive-hop": return .reactive
        case "landing": return .landing
        case "decel": return .deceleration
        case "cod": return .changeOfDirection
        case "reactive-agility": return .reactiveAgility
        default: break
        }
        switch profile.trains {
        case .acceleration: return .acceleration
        case .maxVelocity: return .maxVelocity
        case .reactive: return .reactive
        case .deceleration: return .deceleration
        case .changeOfDirection: return .changeOfDirection
        case .repeatedSprint: return .repeatedEffort
        default: return nil
        }
    }

    /// The broad quality a type belongs to in the week's accounting (phase 2.6): sprints are speed, jumps,
    /// throws and loaded power are power, landing / braking / cutting is movement control. Never shown.
    public var family: FastFamily {
        switch self {
        case .acceleration, .maxVelocity: .speed
        case .vertical, .horizontal, .lateral, .rotational, .upperBodyThrow, .reactive, .loadedPower: .power
        case .landing, .deceleration, .changeOfDirection, .reactiveAgility: .movement
        case .repeatedEffort: .conditioning
        }
    }
}

public enum FastFamily: String, Codable, Sendable { case speed, power, movement, conditioning }

/// How a fast exercise was met (phase 2.6, part B): a drill in the warm-up prepares the quality, it doesn't
/// develop it — an A-skip is not a max-velocity sprint. Only `direct` exposure counts as training the quality.
public enum FastExposure: String, Codable, Sendable {
    case direct, preparation

    /// Preparation when the exercise sits in the warm-up, is a prep-role item, or belongs to a drill group
    /// (sprint mechanics, acceleration drills) whatever block it was placed in.
    public static func of(_ profile: ExerciseProfile, block: String?) -> FastExposure {
        if block == "prep" || profile.role == "prep" { return .preparation }
        if ["sprint-mechanics", "sprint-accel-drill"].contains(profile.group) { return .preparation }
        return .direct
    }
}
