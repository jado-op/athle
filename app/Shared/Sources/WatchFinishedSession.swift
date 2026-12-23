import Foundation
import SwiftData
#if canImport(HealthKit)
import HealthKit
#endif
#if canImport(WatchConnectivity) && !APP_EXTENSION
import WatchConnectivity
#endif

/// A workout finished on the Watch, sent straight to the iPhone (B217). Before, only the server carried it: the iPhone
/// kept offering the same workout for hours, and without an account it never arrived. The Watch still uploads it
/// itself; every copy carries the same `clientId`, so it exists once on the phone and once on the server.
struct WatchFinishedSession: Codable, Equatable, Sendable {
    struct LoggedSet: Codable, Equatable, Sendable {
        var clientId: String
        var itemSlug: String
        var setIndex: Int
        var reps: Int?
        var weightKg: Double?
        var seconds: Int?
        var distanceM: Double?
        var contacts: Int?
        var side: String?
    }

    /// Whose Watch it was: another athlete's workout is never filed here.
    var athleteId: String
    var clientId: String
    var startedAt: Date
    var endedAt: Date
    var minutes: Int
    var sessionRPE: Int?
    var healthKitWorkoutId: String?
    var sets: [LoggedSet]

    /// The key in the message; an older phone build finds no "day" in it and ignores it.
    static let messageKey = "finishedSession"

    var message: [String: Any]? { (try? JSONEncoder().encode(self)).map { [Self.messageKey: $0] } }

    static func read(_ message: [String: Any]) -> WatchFinishedSession? {
        (message[messageKey] as? Data).flatMap { try? JSONDecoder().decode(WatchFinishedSession.self, from: $0) }
    }
}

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

/// Finished Watch workouts that reached the phone, until its main screen files them (the message can arrive while the
/// app is asleep, before there is a store to write to).
enum WatchSessionInbox {
    /// This phone only: never backed up, gone with log out.
    static let key = "watch.finishedSessions"
    /// The main screen already files what the Watch sends on this name (`WatchCheckInInbox.arrived`).
    static let arrived = Notification.Name("WatchCheckInInbox.arrived")

    static func pending(_ defaults: UserDefaults = .standard) -> [WatchFinishedSession] {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode([WatchFinishedSession].self, from: $0) } ?? []
    }

    static func add(_ session: WatchFinishedSession, _ defaults: UserDefaults = .standard) {
        let all = pending(defaults).filter { $0.clientId != session.clientId } + [session]
        defaults.set(try? JSONEncoder().encode(Array(all.suffix(30))), forKey: key)
        NotificationCenter.default.post(name: arrived, object: nil)
    }

    /// Files what arrived: once per `clientId` (the server or an earlier message may have brought it already), never one
    /// the athlete threw away. True when something was added, so the day is planned again.
    @MainActor
    @discardableResult
    static func file(athlete: Athlete, context: ModelContext, _ defaults: UserDefaults = .standard) -> Bool {
        let all = pending(defaults)
        guard !all.isEmpty, !athlete.isDeleted else { return false }
        var known = Set(athlete.sessions.map(\.clientId)).union(CloudSync.discardedSessionIDs)
        var added = false
        for arrived in all where arrived.athleteId == athlete.id && !known.contains(arrived.clientId) {
            known.insert(arrived.clientId)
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
            added = true
        }
        do { try context.save() } catch { return false }
        // Saved (or not for this athlete): the inbox lets go only now.
        let handled = Set(all.map(\.clientId))
        let left = pending(defaults).filter { !handled.contains($0.clientId) }
        if left.isEmpty { defaults.removeObject(forKey: key) } else { defaults.set(try? JSONEncoder().encode(left), forKey: key) }
        return added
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
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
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
