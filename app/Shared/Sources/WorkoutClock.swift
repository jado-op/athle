import Foundation

/// The breaks inside a workout, measured from its sets (B080): the app can stay alive in the background, or open on the
/// bench, for hours without ever being closed, and that time isn't training. More than half an hour without a set is a
/// break; the last five minutes of it count as rest.
public struct WorkoutClock: Codable, Equatable, Sendable {
    public static let longestPause = 30.0 * 60
    public static let countedRest = 5.0 * 60

    /// The session's `clientId`.
    public var sessionID: String
    /// When the last set was saved.
    public var lastSet: Date
    /// Seconds of breaks between sets so far.
    public var idleSeconds: Double

    public init(sessionID: String, lastSet: Date, idleSeconds: Double = 0) {
        self.sessionID = sessionID
        self.lastSet = lastSet
        self.idleSeconds = idleSeconds
    }

    /// The break in a stretch without a set; `worked`: seconds the set itself took (a 45-minute run is no break).
    static func idle(from: Date, to: Date, worked: Double = 0) -> Double {
        let quiet = to.timeIntervalSince(from) - max(0, worked)
        return quiet > longestPause ? quiet - countedRest : 0
    }

    /// A set was saved at `date`. A long distance without a time may have taken any time: nothing is taken off.
    public static func logging(_ clock: WorkoutClock?, sessionID: String, start: Date, at date: Date, seconds: Int?, distanceM: Double?) -> WorkoutClock {
        let before = clock?.sessionID == sessionID ? clock : nil
        let untimedDistance = seconds == nil && (distanceM ?? 0) >= 1000
        let idle = untimedDistance ? 0 : idle(from: before?.lastSet ?? start, to: date, worked: Double(seconds ?? 0))
        return WorkoutClock(sessionID: sessionID, lastSet: date, idleSeconds: (before?.idleSeconds ?? 0) + idle)
    }

    /// Every break up to `now`, the open one after the last set included.
    public func idle(at now: Date) -> Double { idleSeconds + Self.idle(from: lastSet, to: now) }
}

public enum WorkoutClockStore {
    /// This phone's own bookkeeping, never backed up.
    static let key = "openWorkout.clock.v1"

    public static func load(sessionID: String, _ defaults: UserDefaults = .standard) -> WorkoutClock? {
        guard let data = defaults.data(forKey: key), let clock = try? JSONDecoder().decode(WorkoutClock.self, from: data),
              clock.sessionID == sessionID else { return nil }
        return clock
    }

    public static func save(_ clock: WorkoutClock, _ defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(clock), forKey: key)
    }

    /// Seconds that weren't training: the breaks between sets and the time the app was closed usually overlap, so the
    /// longer of the two, never both.
    public static func away(sessionID: String, closed: Double, now: Date = .now, _ defaults: UserDefaults = .standard) -> Double {
        max(closed, load(sessionID: sessionID, defaults)?.idle(at: now) ?? 0)
    }
}
