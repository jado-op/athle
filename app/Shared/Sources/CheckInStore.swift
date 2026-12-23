import Foundation
import SwiftData

/// §14: `CheckIn` is unique per athlete per day, so a second check-in the
/// same day EDITS the first rather than inserting a new row — corrupting
/// that would corrupt every rolling baseline in §11. Mirrors
/// `SessionLogger`'s shape: a thin `ModelContext` wrapper, pure local
/// writes, fully offline by construction.
@MainActor
public struct CheckInStore {
    private let modelContext: ModelContext

    public init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    @discardableResult
    public func submit(
        athlete: Athlete, sleepQuality: Int, sleepHours: Double? = nil, soreness: Int,
        sorenessAreas: [String] = [], energy: Int, stress: Int,
        now: Date = .now, calendar: Calendar = .current
    ) throws -> CheckIn {
        let today = calendar.startOfDay(for: now)
        CheckInMoment.record(now, calendar: calendar)
        let history = athlete.checkIns
            // One-tap days are the athlete's usual repeated: they'd shrink the
            // spread and make every real dip look bigger.
            // Whole one-tap days repeat the usual; a "Something's different" day stays in
            // (its answered items are real, and the minimum spread guards the rest).
            .filter { $0.date < today && !OneTapCheckIns.isWholeDay($0.date, calendar: calendar) }
            .map {
                CheckInAnswers(
                    date: $0.date, sleepQuality: $0.sleepQuality, soreness: $0.soreness,
                    energy: $0.energy, stress: $0.stress
                )
            }
        let todayAnswers = CheckInAnswers(date: today, sleepQuality: sleepQuality, soreness: soreness, energy: energy, stress: stress)
        // K14: they count towards the seven mornings, never towards the spread.
        let since = calendar.date(byAdding: .day, value: -28, to: now) ?? now
        let oneTap = athlete.checkIns.filter { $0.date < today && $0.date >= since && OneTapCheckIns.isWholeDay($0.date, calendar: calendar) }.count
        let scored = ReadinessEngine.score(today: todayAnswers, history: history, oneTapMornings: oneTap, now: now, calendar: calendar)

        if let existing = athlete.checkIns.first(where: { calendar.isDate($0.date, inSameDayAs: today) }) {
            existing.sleepQuality = sleepQuality
            existing.sleepHours = sleepHours
            existing.soreness = soreness
            existing.sorenessAreas = sorenessAreas
            existing.energy = energy
            existing.stress = stress
            existing.readinessBand = scored?.band
            existing.readinessZ = scored?.z
            existing.syncedAt = nil
            try modelContext.save()
            return existing
        }

        let checkIn = CheckIn(
            date: today, sleepQuality: sleepQuality, sleepHours: sleepHours, soreness: soreness,
            sorenessAreas: sorenessAreas, energy: energy, stress: stress,
            readinessBand: scored?.band, readinessZ: scored?.z, athlete: athlete
        )
        modelContext.insert(checkIn)
        try modelContext.save()
        return checkIn
    }
}

/// When today's check-in was saved on this phone. `CheckIn.date` is the day (midnight), so it can't say the time:
/// Home read it as one and every check-in was "at 12:00 AM" (Project Zero B2).
public enum CheckInMoment {
    static let key = "checkin.moment"

    public static func record(_ now: Date, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) {
        // Changing the answers later in the day keeps the first time.
        guard time(on: now, calendar: calendar, defaults) == nil else { return }
        defaults.set(now.timeIntervalSince1970, forKey: key)
    }

    public static func time(on day: Date, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) -> Date? {
        guard let stored = defaults.object(forKey: key) as? Double else { return nil }
        let moment = Date(timeIntervalSince1970: stored)
        return calendar.isDate(moment, inSameDayAs: day) ? moment : nil
    }
}
