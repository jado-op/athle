import Foundation
import SwiftData

extension Session {
    /// Logged sets per exercise.
    var setsPerExercise: [String: Int] { Dictionary(grouping: sets, by: \.itemSlug).mapValues(\.count) }
}

/// M5: starting, logging and finishing a session is pure local SwiftData
/// writes — instant and fully offline by construction (§3: "the UI never
/// blocks on the network... an athlete who is offline for a fortnight loses
/// nothing"). Syncing (`SyncQueue`) is a separate, later step, never a
/// precondition for any of this to work.
@MainActor
public struct SessionLogger {
    private let modelContext: ModelContext

    public init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    @discardableResult
    public func startSession(
        athlete: Athlete, source: SessionSource = .phone, plannedSession: PlannedSession? = nil
    ) throws -> Session {
        let session = Session(startedAt: .now, source: source, athlete: athlete, plannedSession: plannedSession)
        modelContext.insert(session)
        try modelContext.save()
        return session
    }

    @discardableResult
    public func logSet(
        session: Session, itemSlug: String, setIndex: Int, reps: Int? = nil, weightKg: Double? = nil,
        seconds: Int? = nil, distanceM: Double? = nil, contacts: Int? = nil, side: String? = nil
    ) throws -> SetLog {
        let set = SetLog(
            itemSlug: itemSlug, setIndex: setIndex, reps: reps, weightKg: weightKg, seconds: seconds,
            distanceM: distanceM, contacts: contacts, side: side, session: session
        )
        modelContext.insert(set)
        // Long breaks between sets aren't training time (`finishSession`).
        WorkoutClockStore.save(.logging(WorkoutClockStore.load(sessionID: session.clientId), sessionID: session.clientId,
                                        start: session.startedAt, at: .now, seconds: seconds, distanceM: distanceM))
        // Changed since its last upload: send it again (the server upserts by clientId).
        session.syncedAt = nil
        try modelContext.save()
        // Push-ups in a workout go into the push-up counter too (owner, 2026-12-01).
        PushUpStore.addWorkoutSet(id: set.clientId, slug: itemSlug, reps: reps, setIndex: setIndex, date: .now)
        return set
    }

    /// "Undo" right after a set: it's gone from the session as if never logged.
    public func removeSet(_ set: SetLog, from session: Session) throws {
        PushUpStore.removeWorkoutSet(id: set.clientId)
        modelContext.delete(set)
        session.syncedAt = nil
        try modelContext.save()
    }

    /// How long a workout left open can still be carried on, across midnight too.
    public static let keptOpen: TimeInterval = 6 * 3600

    /// Workouts left open (a crash, a force-quit, a dead phone), after six
    /// hours: without a set they're removed (never "training"); with sets
    /// they're closed as they were, so the work counts and gets backed up.
    /// The workout on screen right now (LiveSessionView): never removed as abandoned.
    public static var openOnScreen: PersistentIdentifier?

    public func removeAbandoned(now: Date = .now) {
        let cutoff = now.addingTimeInterval(-Self.keptOpen)
        let descriptor = FetchDescriptor<Session>(predicate: #Predicate { $0.endedAt == nil && $0.startedAt < cutoff })
        guard let open = try? modelContext.fetch(descriptor) else { return }
        for session in open where session.persistentModelID != Self.openOnScreen {
            if session.sets.isEmpty { modelContext.delete(session) } else { try? close(session) }
        }
        try? modelContext.save()
    }

    /// Finish was tapped and then the app was closed on the effort question, or every set was done and Finish forgotten:
    /// that workout is over, not open. Filed as it was then, without a rating (the athlete can still give
    /// one). Returns what it ended: Apple Health doesn't have it yet.
    @discardableResult
    public func endFinished() -> [Session] {
        let descriptor = FetchDescriptor<Session>(predicate: #Predicate { $0.endedAt == nil })
        guard let open = try? modelContext.fetch(descriptor) else { return [] }
        var ended: [Session] = []
        for session in open where session.persistentModelID != Self.openOnScreen && !session.sets.isEmpty {
            guard OpenWorkoutStore.load(sessionID: session.clientId)?.isOver(logged: session.setsPerExercise) == true else { continue }
            if (try? close(session)) != nil { ended.append(session) }
        }
        return ended
    }

    /// One Apple Health workout per session, never a duplicate: `saveWorkout` returns the existing id if one is stored.
    public func writeToHealth(_ session: Session, sportSlug: String?) async {
        let id = await HealthKitManager.shared.saveWorkout(start: session.startedAt, end: session.endedAt ?? .now,
                                                           sportSlug: sportSlug, existingId: session.healthKitWorkoutId)
        guard !session.isDeleted, session.modelContext != nil else { return }
        guard let id, session.healthKitWorkoutId == nil else { return }
        session.healthKitWorkoutId = id
        session.syncedAt = nil
        try? modelContext.save()
    }

    /// Closes a workout without the effort question, as long as it really was. Only when this phone kept no times for it
    /// (an older version, another phone): about three minutes a set, at most 90 minutes.
    public func close(_ session: Session) throws {
        var length = Double(min(90, max(5, session.sets.count * 3))) * 60
        if let kept = OpenWorkoutStore.load(sessionID: session.clientId) {
            length = max(60, kept.length(start: session.startedAt,
                                         away: WorkoutClockStore.away(sessionID: session.clientId, closed: kept.awaySeconds, now: kept.end)))
        }
        OpenWorkoutStore.clear()
        session.endedAt = session.startedAt.addingTimeInterval(length)
        session.minutes = Int(length / 60)
        session.syncedAt = nil
        try modelContext.save()
    }

    /// §15: "It ends with the single RPE question and nothing else."
    /// `minutes` is derived from the actual elapsed wall-clock time rather
    /// than asked for, since the athlete already told the app when they
    /// started.
    /// `sessionRPE` nil: the athlete didn't rate it — kept as unknown, never filled in. `awaySeconds`: how long the
    /// app was closed in between (`OpenWorkout`); a workout carried on hours later isn't hours long. The same for an
    /// app that stayed open: more than half an hour without a set is a break (`WorkoutClock`).
    public func finishSession(_ session: Session, sessionRPE: Int?, awaySeconds: Double = 0, now: Date = .now) throws {
        let active = OpenWorkout.activeSeconds(start: session.startedAt, now: now,
                                               away: WorkoutClockStore.away(sessionID: session.clientId, closed: awaySeconds, now: now))
        // The end follows the active time, as `close` does, so Health gets the workout's real length too.
        session.endedAt = session.startedAt.addingTimeInterval(active)
        // 0 on the scale is rest; a finished workout is at least 1 (the server's range).
        session.sessionRPE = sessionRPE.map { min(10, max(1, $0)) }
        session.minutes = Int(active / 60)
        session.syncedAt = nil
        try modelContext.save()
    }
}
