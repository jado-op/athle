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

    nonisolated static func isLeaving(_ note: Notification, _ clientId: String) -> Bool { note.object as? String == clientId }

    /// Deleted already, or no longer in the store.
    static func isGone(_ session: Session) -> Bool { session.isDeleted || session.modelContext == nil }

    private static let waitingKey = "health.leavingSessions"   // clientIds not deleted yet; this phone only
    private static var running: Set<String> = []

    /// The pages close, the workout stops counting for the athlete at once, and its row goes when nothing draws it any more.
    static func removeOnceClosed(_ session: Session, context: ModelContext) {
        let id = session.clientId
        guard !isGone(session), running.insert(id).inserted else { return }
        UserDefaults.standard.set((UserDefaults.standard.stringArray(forKey: waitingKey) ?? []) + [id], forKey: waitingKey)
        NotificationCenter.default.post(name: leaving, object: id)
        // Never both a workout and a practice, not even while the pages close: the plan may be built again right away.
        session.athlete = nil
        try? context.save()
        Task {
            try? await Task.sleep(for: delay)
            running.remove(id)
            finishLeftovers(context: context)
            // The plan and the calendar read the day again without it.
            NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        }
    }

    /// Deletes what is on its way out and no page shows any more. Also when the app opens: it may have been closed before the
    /// pages were.
    static func finishLeftovers(context: ModelContext) {
        let waiting = UserDefaults.standard.stringArray(forKey: waitingKey) ?? []
        let due = waiting.filter { !running.contains($0) }
        guard !due.isEmpty else { return }
        guard let rows = try? context.fetch(FetchDescriptor<Session>(predicate: #Predicate { due.contains($0.clientId) })) else { return }
        for session in rows where !isGone(session) { context.delete(session) }
        do { try context.save() } catch { return }
        let left = waiting.filter { !due.contains($0) }
        if left.isEmpty { UserDefaults.standard.removeObject(forKey: waitingKey) } else { UserDefaults.standard.set(left, forKey: waitingKey) }
    }
}
