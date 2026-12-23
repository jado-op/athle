import Foundation

/// What counts as a workout, everywhere (N010): a finished one, or an open one with at least one saved set. A workout
/// that was only opened is no training: it starts no streak and is in no count, no week and no letter.
extension Session {
    public var countsAsWorkout: Bool { endedAt != nil || !sets.isEmpty }
}

extension Athlete {
    /// The athlete's workouts without the ones that were only opened.
    public var countedSessions: [Session] { sessions.filter(\.countsAsWorkout) }
}
