#if canImport(ActivityKit) && os(iOS)
import ActivityKit
import Foundation

/// The running workout on the Lock Screen and in the Dynamic Island: the
/// exercise, the set, and the rest countdown. Local only (no push updates).
public struct WorkoutActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        public var exercise: String
        public var detail: String
        /// When rest ends; nil while working.
        public var restEndsAt: Date?
        public var setsDone: Int
        public var setsTotal: Int
        /// The set after the rest ("Set 3 of 4 · 8 reps · 60 kg"), handed over at its start: the phone may be locked when the
        /// rest ends. Nil while working, and from versions before it.
        public var next: String?

        public init(exercise: String, detail: String, restEndsAt: Date?, setsDone: Int, setsTotal: Int, next: String? = nil) {
            self.exercise = exercise
            self.detail = detail
            self.restEndsAt = restEndsAt
            self.setsDone = setsDone
            self.setsTotal = setsTotal
            self.next = next
        }

        /// What to do now: once the rest is over, the next set.
        public func line(resting: Bool) -> String { resting ? detail : next ?? detail }

        public var progress: Double { setsTotal == 0 ? 0 : min(1, Double(setsDone) / Double(setsTotal)) }
    }

    public var title: String

    public init(title: String) {
        self.title = title
    }
}

#if !APP_EXTENSION
@MainActor
enum WorkoutActivity {
    private static var current: Activity<WorkoutActivityAttributes>?

    static func show(title: String, state: WorkoutActivityAttributes.ContentState) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        // The system draws it again when it goes stale: at the end of the rest that turns "Rest" into the next set without the
        // app running; otherwise it goes grey if nothing updates it for two hours.
        let content = ActivityContent(state: state, staleDate: state.restEndsAt ?? Date.now.addingTimeInterval(2 * 3600))
        if let current {
            Task { await current.update(content) }
        } else {
            current = try? Activity.request(attributes: WorkoutActivityAttributes(title: title), content: content, pushType: nil)
        }
    }

    /// At launch: a workout left on the Lock Screen by a crash or force-quit goes.
    static func endLeftovers() {
        guard current == nil else { return }
        for activity in Activity<WorkoutActivityAttributes>.activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }

    static func end() {
        guard let activity = current else { return }
        current = nil
        Task { await activity.end(nil, dismissalPolicy: .immediate) }
    }
}
#endif
#endif
