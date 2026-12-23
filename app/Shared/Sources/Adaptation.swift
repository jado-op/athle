import Foundation

/// What the app shows more or less of, from what the athlete has done — never from age or days since installing (#40,
/// F303, adaptation-final 2.13, workout-final 2.1). Built in one place (`AdaptationBuilder`), so no page counts for
/// itself. It isn't part of `TrainingDay`, the plan, the Watch or the widgets: help changes, training doesn't.
/// Foundation only (harness: `AdaptationTests`).
public struct Adaptation: Sendable, Equatable {
    public var detail: DetailLevel = .short
    /// Finished ATHLE workouts: watch, told and only opened ones don't count.
    public var finishedWorkouts = 0
    /// Answered mornings (one-tap ones too).
    public var mornings = 0
    /// "I train regularly" with the starting level's help over, which is from 14 on.
    public var trainsRegularly = false
    /// Between signing in and the first read of the backup nothing is known, and unknown is not new.
    public var known = true

    public init(detail: DetailLevel = .short, finishedWorkouts: Int = 0, mornings: Int = 0, trainsRegularly: Bool = false, known: Bool = true) {
        self.detail = detail
        self.finishedWorkouts = finishedWorkouts
        self.mornings = mornings
        self.trainsRegularly = trainsRegularly
        self.known = known
    }

    /// `answered`: the athlete said how long they have trained. Without an answer ten finished workouts count as regular,
    /// for the help only, never for the load.
    public static func regular(experience: TrainingExperience, answered: Bool, age: Int, finishedWorkouts: Int) -> Bool {
        guard age >= 14 else { return false }
        return answered ? experience == .experienced : finishedWorkouts >= 10
    }

    /// "8 times" instead of "8 reps", with the sentence under it.
    public var newToWorkouts: Bool { known && !trainsRegularly && finishedWorkouts < 3 }
    /// "Something hurts? Stop and tap here." for everyone's first workouts; then the short label. The button never leaves.
    public var longPainLabel: Bool { known && finishedWorkouts < Hints.longPainLabelWorkouts }

    /// The short button's words in a workout.
    public var painLabel: String { longPainLabel ? "Something hurts? Stop and tap here." : "Something hurts?" }
}
