import Foundation

/// "Did legs today, 1 hour", and the day already has a workout from the watch (B209): the same one, another one, or a
/// question. Foundation only (harness); `HealthWorkoutInbox` gathers the day's workouts.
public enum ToldMatch {
    /// A workout from the watch that day, already answered.
    public struct Candidate: Equatable, Sendable {
        public var id: String
        /// "Strength training", "Run"
        public var activity: String
        public var minutes: Int
        public var regions: Set<GymRegion>
        public var cardio: Bool
        public init(id: String, activity: String, minutes: Int, regions: Set<GymRegion>, cardio: Bool) {
            self.id = id
            self.activity = activity
            self.minutes = minutes
            self.regions = regions
            self.cardio = cardio
        }
    }

    public enum Decision: Equatable, Sendable {
        /// The one workout of that day, told again: its answer grows.
        case same(String)
        /// Nothing from the watch that day.
        case new
        /// Several, or one that clearly differs: the athlete says which.
        case ask([String])
    }

    public static func decide(_ day: [Candidate], regions: Set<GymRegion>, cardio: Bool, minutes: Int?) -> Decision {
        guard !day.isEmpty else { return .new }
        guard day.count == 1, let one = day.first, fits(one, regions: regions, cardio: cardio, minutes: minutes) else { return .ask(day.map(\.id)) }
        return .same(one.id)
    }

    /// The same kind of training or a shared part of the body, and not half or twice as long.
    static func fits(_ one: Candidate, regions: Set<GymRegion>, cardio: Bool, minutes: Int?) -> Bool {
        if let minutes, minutes > 0, one.minutes > 0, Double(max(minutes, one.minutes)) > 2 * Double(min(minutes, one.minutes)) { return false }
        // Nothing said about what it was ("I worked out"): the one workout of the day is meant.
        if regions.isEmpty, !cardio { return true }
        let wasCardio = one.cardio || WorkoutTagging.kind(ofActivity: one.activity) == .cardio
        if cardio, wasCardio { return true }
        if regions.isEmpty || wasCardio { return false }
        return one.regions.isEmpty || !one.regions.isDisjoint(with: regions)
    }
}
