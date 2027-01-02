import Foundation
import SwiftData
#if canImport(HealthKit)
import HealthKit
#endif
#if canImport(WatchConnectivity) && !APP_EXTENSION
import WatchConnectivity
#endif

extension WatchFinishedSession {
    /// Nil while the workout is still open or has no set.
    init?(_ session: Session) {
        guard let athlete = session.athlete, let endedAt = session.endedAt, !session.sets.isEmpty else { return nil }
        self.init(athleteId: athlete.id, clientId: session.clientId, startedAt: session.startedAt, endedAt: endedAt,
                  minutes: session.minutes, sessionRPE: session.sessionRPE, healthKitWorkoutId: session.healthKitWorkoutId,
                  sets: session.sets.map {
                      LoggedSet(clientId: $0.clientId, itemSlug: $0.itemSlug, setIndex: $0.setIndex, reps: $0.reps, weightKg: $0.weightKg,
                                seconds: $0.seconds, distanceM: $0.distanceM, contacts: $0.contacts, side: $0.side)
                  })
    }
}

extension WatchSessionInbox {
    /// Files what arrived: once per `clientId` (the server or an earlier message may have brought it already), never one
    /// the athlete threw away. True when something was added, so the day is planned again.
    @MainActor
    @discardableResult
    static func file(athlete: Athlete, context: ModelContext, _ defaults: UserDefaults = .standard) -> Bool {
        let all = pending(defaults)
        guard !all.isEmpty, !athlete.isDeleted else { return false }
        let athletes = Set(WatchPain.athletes(defaults) ?? []).union([athlete.id])
        let fresh = toFile(all, athletes: athletes, known: Set(athlete.sessions.map(\.clientId)).union(CloudSync.discardedSessionIDs))
        for arrived in fresh {
            let session = Session(startedAt: arrived.startedAt, endedAt: arrived.endedAt, sessionRPE: arrived.sessionRPE,
                                  minutes: arrived.minutes, source: .watch, healthKitWorkoutId: arrived.healthKitWorkoutId,
                                  clientId: arrived.clientId, athlete: athlete)
            context.insert(session)
            for set in arrived.sets {
                context.insert(SetLog(itemSlug: set.itemSlug, setIndex: set.setIndex, reps: set.reps, weightKg: set.weightKg,
                                      seconds: set.seconds, distanceM: set.distanceM, contacts: set.contacts, side: set.side,
                                      clientId: set.clientId, session: session))
                PushUpStore.addWorkoutSet(id: set.clientId, slug: set.itemSlug, reps: set.reps, setIndex: set.setIndex, date: arrived.startedAt, defaults)
            }
        }
        // The server's copy of a workout came first: it has no push-ups for the counter, the Watch's own message does.
        let added = Set(fresh.map(\.clientId))
        for arrived in all where athletes.contains(arrived.athleteId) && !added.contains(arrived.clientId) {
            guard let here = athlete.sessions.first(where: { $0.clientId == arrived.clientId }) else { continue }
            let theirs = Set(arrived.sets.map(\.clientId))
            // As the workout says now: it may have been corrected here already.
            for set in here.sets where theirs.contains(set.clientId) {
                PushUpStore.addWorkoutSet(id: set.clientId, slug: set.itemSlug, reps: set.reps, setIndex: set.setIndex, date: arrived.startedAt, defaults)
            }
        }
        do { try context.save() } catch { return false }
        // Saved (or not for this athlete): the inbox lets go only now.
        remove(all, defaults)
        return !fresh.isEmpty
    }
}

#if os(watchOS) && canImport(WatchConnectivity) && !APP_EXTENSION
/// The Watch's side: every finished workout goes to the phone once. The system keeps the message until the phone is
/// there, so it also arrives when the phone was off or asleep.
@MainActor
enum WatchSessionSender {
    private static let sentKey = "watch.sentSessions"

    /// Call when a workout ends and when the app opens (a workout that ended without a connection).
    static func send(context: ModelContext, now: Date = .now) {
        // The last athlete's rows while this Watch lets go of them (`WatchClear`): they only go up to their own account.
        guard !WatchClear.isClearing, WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        let since = now.addingTimeInterval(-3 * 86_400)
        let descriptor = FetchDescriptor<Session>(predicate: #Predicate { $0.endedAt != nil && $0.startedAt > since })
        var sent = UserDefaults.standard.stringArray(forKey: sentKey) ?? []
        for session in (try? context.fetch(descriptor)) ?? [] where !sent.contains(session.clientId) {
            guard let message = WatchFinishedSession(session)?.message else { continue }
            WCSession.default.transferUserInfo(message)
            sent.append(session.clientId)
        }
        UserDefaults.standard.set(Array(sent.suffix(60)), forKey: sentKey)
    }
}
#endif

#if canImport(HealthKit)
/// "Track an activity" on the Watch (practice, a run, a ride…) is only a Health workout, written by the app's own
/// bundle, and the app never imports its own workouts (they are logged already). This mark says: this one isn't (B216).
enum WatchTracked {
    static let key = "athle.tracked"
    static let activityKey = "athle.activity"

    static func metadata(activity: String) -> [String: Any] { [key: true, activityKey: activity] }

    /// Whether the app reads this Health workout: every other source's, and the ones tracked on the Watch without a plan.
    static func isImported(_ workout: HKWorkout, ownBundle: String) -> Bool {
        !workout.sourceRevision.source.bundleIdentifier.hasPrefix(ownBundle) || workout.metadata?[key] as? Bool == true
    }
}
#endif
