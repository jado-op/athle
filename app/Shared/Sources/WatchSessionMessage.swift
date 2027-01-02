import Foundation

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

    /// What of it is filed now, each workout once: this athlete's (`athletes`: every id they have had on this phone, signing
    /// in gives a guest a new one), and neither here already (`known`: the server's copy came first) nor thrown away.
    static func toFile(_ pending: [WatchFinishedSession], athletes: Set<String>, known: Set<String>) -> [WatchFinishedSession] {
        var seen = known
        return pending.filter { athletes.contains($0.athleteId) && seen.insert($0.clientId).inserted }
    }

    /// Lets go of what was filed, or belongs to nobody here. One that arrived meanwhile stays.
    static func remove(_ handled: [WatchFinishedSession], _ defaults: UserDefaults = .standard) {
        let ids = Set(handled.map(\.clientId))
        let left = pending(defaults).filter { !ids.contains($0.clientId) }
        if left.isEmpty { defaults.removeObject(forKey: key) } else { defaults.set(try? JSONEncoder().encode(left), forKey: key) }
    }
}
