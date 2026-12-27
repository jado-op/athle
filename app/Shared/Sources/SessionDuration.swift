import Foundation

/// How long a session takes, and where the time goes (phase 2.5). The one duration model: the builder fits a
/// session to it, the plan shows it, the dev portal inspects it. Every number is a timing assumption, not a study
/// result (docs/SESSION-CONSTRUCTION-RESEARCH.md §7); the real-world timing protocol in docs/ENGINE-AUDIT.md says how
/// to check them against stopwatch times.
///
/// - Work: reps × tempo (4 s on the main lifts, 3 s elsewhere), timed sets as written, both sides when per side.
/// - Rest: the prescribed rest between sets (none after the last set).
/// - Ramp-up: before a loaded main lift, one or two lighter specific sets (§3, W7/W10: studies used 1–2; the count
///   is a heuristic) — two before the first loaded main lift, one before each later one.
/// - Transitions: moving, setting up and loading between exercises, and switching sides.
/// - Conditioning: the conditioning block's own minutes.
public struct SessionDuration: Sendable, Equatable, Codable {
    public var prepSeconds: Int = 0
    public var workSeconds: Int = 0
    public var restSeconds: Int = 0
    public var rampSeconds: Int = 0
    public var transitionSeconds: Int = 0
    public var conditioningSeconds: Int = 0
    /// Ramp-up sets counted (not logged, not prescribed as work).
    public var rampSets: Int = 0

    public init() {}

    public var totalSeconds: Int { prepSeconds + workSeconds + restSeconds + rampSeconds + transitionSeconds + conditioningSeconds }
    public var totalMinutes: Int { Int((Double(totalSeconds) / 60).rounded()) }

    /// Seconds per rep: the main lifts are slower (controlled lowering, a pause to brace).
    static func tempo(_ block: SessionBlock?) -> Int { block == .primaryStrength || block == .secondaryStrength ? 4 : 3 }
    /// Turning round for the second side.
    static let sideSwitch = 10
    /// One ramp-up set: a few lighter reps plus loading the bar.
    static let rampSet = 75
    /// Moving to and setting up the next exercise.
    static func setup(_ block: SessionBlock?) -> Int {
        switch block {
        case .prep, .mobility, .cooldown: 15
        case .primaryStrength, .secondaryStrength: 75
        default: 45
        }
    }

    /// Equipment that means a real load to ramp up to.
    public static let loadingEquipment: Set<String> = ["barbell", "dumbbell", "kettlebell", "trap-bar", "cable-machine",
                                                       "lat-pulldown", "landmine", "weight-plate"]
    public static func isLoaded(_ item: CatalogueItem) -> Bool {
        !Set(item.equipment).isDisjoint(with: loadingEquipment) && !(item.defaultDose.load?.hasPrefix("bodyweight") ?? false)
    }

    /// One set's work.
    static func work(_ item: GeneratedPlannedItem) -> Int {
        let dose = item.dose
        let sides = dose.perSide == true ? 2 : 1
        switch dose.kind {
        case "reps": return (dose.reps ?? 8) * tempo(item.block) * sides
        case "time": return (dose.seconds ?? 30) * sides
        case "distance": return Int((dose.metres ?? 20) / 4) + 15
        case plyometricDoseKind: return (dose.contacts ?? 5) * 2 * sides
        default: return 30
        }
    }

    /// The breakdown of a planned session. `loaded` says whether an item takes ramp-up sets (the catalogue's
    /// equipment); `conditioningMinutes` is the conditioning block's own length.
    public static func of(_ items: [GeneratedPlannedItem], loaded: (String) -> Bool, conditioningMinutes: Int?) -> SessionDuration {
        var d = SessionDuration()
        var loadedMainLifts = 0
        for item in items {
            if item.block == .conditioning {
                d.conditioningSeconds += (conditioningMinutes ?? 10) * 60
                continue
            }
            let dose = item.dose
            let sets = max(1, dose.sets)
            let work = sets * self.work(item)
            if [.prep, .mobility, .cooldown].contains(item.block) { d.prepSeconds += work } else { d.workSeconds += work }
            d.restSeconds += max(0, sets - 1) * item.restSec
            d.transitionSeconds += setup(item.block) + (dose.perSide == true ? sets * sideSwitch : 0)
            if item.block == .primaryStrength, dose.kind == "reps", loaded(item.itemSlug) {
                let ramps = item.rampSets ?? (loadedMainLifts == 0 ? 2 : 1)
                d.rampSets += ramps
                d.rampSeconds += ramps * rampSet
                loadedMainLifts += 1
            }
        }
        return d
    }

    /// What each item takes inside its session, ramp-up included: together exactly the session's time.
    public static func parts(_ items: [GeneratedPlannedItem], loaded: (String) -> Bool, conditioningMinutes: Int?) -> [Int] {
        var before = 0
        return items.indices.map { index in
            let until = of(Array(items[...index]), loaded: loaded, conditioningMinutes: conditioningMinutes).totalSeconds
            defer { before = until }
            return until - before
        }
    }

    /// Seconds one item takes on its own (no ramp-up): for lists that time a single exercise.
    public static func seconds(_ item: GeneratedPlannedItem) -> Int {
        SessionDuration.of([item], loaded: { _ in false }, conditioningMinutes: nil).totalSeconds
    }
}
