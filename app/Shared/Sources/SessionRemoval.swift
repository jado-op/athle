import Foundation
import SwiftData

/// A workout that goes away while pages about it are open ("Yes, this was practice", "Not training"): the pages leave
/// first, then it is deleted. A page must never draw a deleted model; SwiftData can stop the app on that (B089).
@MainActor
enum SessionRemoval {
    /// `object`: the session's `clientId`. Every page showing that workout closes itself.
    static let leaving = Notification.Name("SessionRemoval.leaving")
    /// Two sheets and a pushed page need this long to go.
    private static let delay: Duration = .milliseconds(900)

    static func isLeaving(_ note: Notification, _ clientId: String) -> Bool { note.object as? String == clientId }

    /// Deleted already, or no longer in the store.
    static func isGone(_ session: Session) -> Bool { session.isDeleted || session.modelContext == nil }

    static func removeOnceClosed(_ session: Session, context: ModelContext) {
        NotificationCenter.default.post(name: leaving, object: session.clientId)
        Task {
            try? await Task.sleep(for: delay)
            guard !isGone(session) else { return }
            context.delete(session)
            try? context.save()
            // The plan and the calendar read the day again without it.
            NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        }
    }
}
