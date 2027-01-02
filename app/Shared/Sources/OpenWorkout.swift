import Foundation

/// The workout in progress, kept on this phone until it is finished or discarded, so an app that was closed (or a phone
/// that died) carries on with the workout as it was: exercises swapped, added, reordered, given more sets or left out.
/// Logged sets are saved on their own; before this, the rest of the workout lived only on the screen and a resumed
/// session could lose it (Project Zero C8). Also what makes the minutes true: time away isn't training.
public struct OpenWorkout: Codable, Equatable, Sendable {
    /// The session's `clientId`.
    public var sessionID: String
    public var title: String
    public var items: [GeneratedPlannedItem]
    /// Positions in `items` the athlete left out.
    public var skipped: [Int]
    public var decision: SessionDecision?
    /// The last moment the workout was on screen or a set was logged.
    public var lastActive: Date
    /// Seconds the app was gone, over every interruption so far.
    public var awaySeconds: Double
    /// The athlete tapped Finish. Only the effort question was left, and that one needs no answer: nothing to carry on with.
    public var finishedAt: Date?

    public init(sessionID: String, title: String = "", items: [GeneratedPlannedItem] = [], skipped: [Int] = [],
                decision: SessionDecision? = nil, lastActive: Date, awaySeconds: Double = 0, finishedAt: Date? = nil) {
        self.sessionID = sessionID
        self.title = title
        self.items = items
        self.skipped = skipped
        self.decision = decision
        self.lastActive = lastActive
        self.awaySeconds = awaySeconds
        self.finishedAt = finishedAt
    }

    /// When the workout ended, as far as this phone knows: at Finish, else when it was last on screen or a set was logged.
    public var end: Date { finishedAt ?? lastActive }

    /// The positions whose sets are all logged; `logged`: sets per exercise. The same exercise twice needs its sets twice.
    public func donePositions(logged: [String: Int]) -> Set<Int> {
        var left = logged, done: Set<Int> = []
        for (position, item) in items.enumerated() where !skipped.contains(position) {
            let count = left[item.itemSlug, default: 0], sets = max(item.dose.sets, 1)
            if count >= sets { done.insert(position); left[item.itemSlug] = count - sets }
        }
        return done
    }

    /// Nothing to carry on with: Finish was tapped, or every set is logged and only that tap is missing. With something
    /// skipped or left out it stays open, because the athlete may want to come back for it.
    public func isOver(logged: [String: Int]) -> Bool {
        finishedAt != nil || (!items.isEmpty && donePositions(logged: logged).count == items.count)
    }

    /// Its real length in seconds, for a workout nobody is coming back to. `away`: closed time and breaks up to `end`.
    public func length(start: Date, away: Double) -> Double { Self.activeSeconds(start: start, now: end, away: away) }

    /// Coming back at `now`: the time since it was last on screen joins the time away.
    public func resumed(at now: Date) -> OpenWorkout {
        var next = self
        next.awaySeconds += max(0, now.timeIntervalSince(lastActive))
        next.lastActive = now
        return next
    }

    /// Seconds really spent on the workout by `now`.
    public static func activeSeconds(start: Date, now: Date, away: Double) -> Double {
        max(0, now.timeIntervalSince(start) - max(0, away))
    }

    /// The rest of the workout, for the live screen: nil when nothing was planned or added.
    public func planned(on date: Date) -> GeneratedSession? {
        guard !items.isEmpty else { return nil }
        return GeneratedSession(date: date, title: title, focusQualities: [], estimatedMinutes: 0, items: items, decision: decision)
    }
}

public enum OpenWorkoutStore {
    /// This phone's own bookkeeping: never backed up (`CloudSync` carries only its listed groups).
    static let key = "openWorkout.v1"

    public static func load(sessionID: String, _ defaults: UserDefaults = .standard) -> OpenWorkout? {
        guard let data = defaults.data(forKey: key), let open = try? JSONDecoder().decode(OpenWorkout.self, from: data),
              open.sessionID == sessionID else { return nil }
        return open
    }

    public static func save(_ open: OpenWorkout, _ defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(open), forKey: key)
    }

    public static func clear(_ defaults: UserDefaults = .standard) { defaults.removeObject(forKey: key) }
}

/// Where a finished gym workout's effort number came from. Until this build the question opened on 6 (or on a heart-rate
/// guess), so an earlier 6 may be an answer nobody gave. Nothing is rewritten; a rule that needs the athlete's own answer
/// (a new lifter's step up) doesn't count such a 6.
public enum EffortProvenance {
    static let sinceKey = "progress.effortAskedOpenlySince"
    static let oldPreset = 6

    /// Called when the question is shown without a preset for the first time.
    public static func markOpenQuestion(_ now: Date = .now, _ defaults: UserDefaults = .standard) {
        guard defaults.object(forKey: sinceKey) == nil else { return }
        defaults.set(now.timeIntervalSince1970, forKey: sinceKey)
    }

    /// The rating when it is surely the athlete's own.
    public static func ownAnswer(_ rpe: Int?, sessionStart: Date, _ defaults: UserDefaults = .standard) -> Int? {
        guard rpe == oldPreset else { return rpe }
        let since = defaults.object(forKey: sinceKey) as? Double ?? .infinity
        return sessionStart.timeIntervalSince1970 >= since ? rpe : nil
    }
}
