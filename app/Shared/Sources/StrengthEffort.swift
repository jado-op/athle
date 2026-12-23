import Foundation

/// How hard a strength set should feel, decided once (report text 13, 14; adaptation-final change 5): the exercise card and
/// "Why this one?" read the same value, so they can't say two different things. Repetitions in reserve (Helms et al. 2016),
/// said without the trainer's words.
public enum StrengthEffort: String, Sendable, Equatable, CaseIterable {
    /// 3 or 4 more: the starting level, an easier day, after a break.
    case threeOrFour
    /// 2 or 3 more: knows the basics, or trains regularly but is under 16.
    case twoOrThree
    /// 2 more: trains regularly at 16 or 17, and every smaller lift.
    case two
    /// 1 or 2 more: trains regularly, 18 and older, main lifts only.
    case oneOrTwo

    public static func of(day: TrainingDay, stage: TrainingStage, primary: Bool, easier: Bool) -> StrengthEffort {
        if easier || day.gymComeback { return .threeOrFour }
        switch stage {
        case .foundation: return .threeOrFour
        case .development: return .twoOrThree
        case .performance: return primary && day.age >= 18 ? .oneOrTwo : .two
        }
    }

    /// An easier day: the check-in, a return from illness, or a session the engine made lighter (a taper, short nights).
    public static func isEasier(day: TrainingDay, decision: SessionDecision) -> Bool {
        day.readiness == .belowNormal || day.illnessReturnDay != nil || decision.intent == .reduced
    }

    /// The sentence that is always there.
    public var sentence: String {
        switch self {
        case .threeOrFour: "Stop when you could still do 3 or 4 more."
        case .twoOrThree: "Stop when you could still do 2 or 3 more."
        case .two: "Stop when you could still do 2 more."
        case .oneOrTwo: "Stop when you could still do 1 or 2 more."
        }
    }

    /// The exercise's line: whole sentences, one for each case.
    public func line(loaded: Bool, afterBreak: Bool) -> String {
        guard self == .threeOrFour else { return sentence }
        if afterBreak { return "Easy start after your break. Stop when you could still do 3 or 4 more." }
        return loaded ? "Go light and move well. Stop when you could still do 3 or 4 more." : "Move well. Stop when you could still do 3 or 4 more."
    }
}

public extension TrainingDay {
    /// Back after a break, not somebody who never trained: "back" is only said to people who were here before (F301).
    var isBackFromBreak: Bool { gymComeback && hasTrainedBefore }
}
