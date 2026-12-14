import Foundation

// Phase 2.7 (owner, Q21): environment eligibility. Some exercises need more than a patch of floor — room to sprint,
// room to land a jump, somewhere to throw a med ball. The athlete confirms what their place has (Me → Equipment →
// "Room to move"); the confirmations are kept as three tags in the athlete's equipment list, so every path that
// already reads the equipment (the builder, the editor, swaps, live additions, the Watch's phone-built workouts,
// the simulator) reads them too. Unknown is never read as available: no confirmation, no such exercise.
// Partner and supervision were already rules of their own: the `partner` equipment tag and coached lifts
// (`IneligibleReason.needsCoach`).

/// A kind of room an exercise may need.
public enum TrainingSpace: String, CaseIterable, Codable, Sendable {
    /// About 20 m of clear, flat running room (sprints, change-of-direction drills, field and track work).
    case run = "space-run"
    /// A clear floor that doesn't slip and room overhead to land a jump.
    case jump = "space-jump"
    /// A solid wall or open space to throw a med ball against or into.
    case throwing = "space-throw"

    /// The equipment tag the confirmation is stored as.
    public var tag: String { rawValue }

    public var title: String {
        switch self {
        case .run: "Room to sprint"
        case .jump: "Room to jump"
        case .throwing: "Room to throw"
        }
    }

    /// One line on what counts, for the chooser.
    public var detail: String {
        switch self {
        case .run: "About 20 m of clear, flat ground: a field, track, hall or quiet path."
        case .jump: "A floor that doesn't slip and enough height above you to land a jump."
        case .throwing: "A solid wall or open space to throw a med ball."
        }
    }

    /// The tags of every space; the equipment chooser shows them in their own group.
    public static let tags: Set<String> = Set(allCases.map(\.tag))

    /// What room the item needs. Warm-up, mobility, recovery and conditioning items need none (a warm-up skip
    /// needs a strip of floor; a conditioning session goes outside by itself); a sport's own drills keep their
    /// venue rule in the builder.
    public static func needs(_ item: CatalogueItem) -> Set<TrainingSpace> {
        let p = item.planProfile
        if ["prep", "mobility", "recovery", "conditioning", "skill"].contains(p.role) { return [] }
        var out: Set<TrainingSpace> = []
        if p.pattern == "sprint" || p.pattern == "change-of-direction" { out.insert(.run) }
        if item.venue == .open, p.pattern != "throw" { out.insert(.run) }
        if (p.pattern == "jump" || p.pattern == "deceleration"), p.impact >= 2 { out.insert(.jump) }
        if item.defaultDose.kind == plyometricDoseKind, p.impact >= 2 { out.insert(.jump) }
        if p.pattern == "throw" { out.insert(.throwing) }
        return out
    }

    /// What the item needs that the athlete hasn't confirmed (empty: it fits the place).
    public static func missing(_ item: CatalogueItem, available: Set<String>) -> Set<TrainingSpace> {
        needs(item).filter { !available.contains($0.tag) }
    }
}
