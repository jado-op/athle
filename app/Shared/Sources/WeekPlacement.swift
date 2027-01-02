import Foundation

// Where the week's gym days go, and exam weeks (Foundation-only, so the
// engine harness and the developer portal's simulator run the same code as
// the app's `WeeklyPlan`).

public enum WeekPlacement {
    /// A cancelled practice pulls the week's gym session onto its day, but only a day that can really hold it: when pain,
    /// no gym or the game next door leave just easy movement there, the easy movement stays and the gym days go back to
    /// where they were. Otherwise eight minutes of mobility used up the week's strength session.
    /// `easy`: what was built on the pulled days that couldn't hold it. `usual`: the week without those pulls.
    public static func giveBack(_ usual: GeneratedWeek, easy: [GeneratedSession], calendar: Calendar = .current) -> GeneratedWeek {
        let added = easy.filter { extra in !usual.sessions.contains { calendar.isDate($0.date, inSameDayAs: extra.date) } }.map { extra in
            // Not one of the week's gym sessions any more.
            var extra = extra
            extra.slot = nil
            return extra
        }
        return GeneratedWeek(phase: usual.phase, weekStart: usual.weekStart, sessions: (usual.sessions + added).sorted { $0.date < $1.date })
    }

    /// Nothing but easy movement (or nothing): not the gym session the week had in mind.
    public static func isEasy(_ session: GeneratedSession) -> Bool {
        session.decision.map { [.mobility, .recovery, .rest].contains($0.sessionType) } ?? false
    }

    /// The same, for a schedule that changes week to week (a team calendar).
    /// `preferredDays` — days a practice was cancelled — get a gym session
    /// first: the gym day moves there.
    ///
    /// Where a gym day goes, best first (owner, 2026-11-27): a free day away
    /// from games; then a practice day two or more days from a game (the
    /// strength session follows practice, Part 2 A4); only then the day before
    /// or after a game, which would become a primer or recovery anyway. A team
    /// that practises Mon–Thu and plays Saturday used to get only those two —
    /// no real strength session all season.
    public static func align(_ week: GeneratedWeek?, isPracticeDay: (Date) -> Bool, preferredDays: [Date],
                             gameDays: [Date], isDryLandDay: (Date) -> Bool = { _ in false },
                             isHardPracticeDay: (Date) -> Bool = { _ in false },
                             calendar: Calendar = .current) -> GeneratedWeek? {
        placed(week, isPracticeDay: isPracticeDay, preferredDays: preferredDays, gameDays: gameDays,
               isDryLandDay: isDryLandDay, isHardPracticeDay: isHardPracticeDay, calendar: calendar).week
    }

    /// The team's own lifts count toward the week's gym days: with two of them, two fewer are added. Never more than planned,
    /// never for a number of gym days the athlete chose.
    public static func afterTeamLifts(_ lifts: Int, in week: GeneratedWeek) -> GeneratedWeek {
        guard lifts > 0 else { return week }
        return GeneratedWeek(phase: week.phase, weekStart: week.weekStart, sessions: Array(week.sessions.prefix(max(0, week.sessions.count - lifts))))
    }

    /// A gym session the week couldn't keep, and why (internal: the simulation's development accounting).
    public struct Removed: Equatable, Sendable {
        public var date: Date
        public var reason: String
    }

    /// `align`, telling which sessions it removed.
    public static func placed(_ week: GeneratedWeek?, isPracticeDay: (Date) -> Bool, preferredDays: [Date],
                              gameDays: [Date], isDryLandDay: (Date) -> Bool = { _ in false },
                              isHardPracticeDay: (Date) -> Bool = { _ in false },
                              calendar: Calendar = .current) -> (week: GeneratedWeek?, removed: [Removed]) {
        guard let week, !week.sessions.isEmpty else { return (week, []) }
        let days = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: week.weekStart) }
        let preferred = Set(preferredDays.map { calendar.startOfDay(for: $0) })
        guard days.contains(where: isPracticeDay) || !preferred.isEmpty else { return (week, []) }
        let games = Set(gameDays.map { calendar.startOfDay(for: $0) })
        func nextToGame(_ day: Date) -> Bool {
            let start = calendar.startOfDay(for: day)
            return games.contains { abs(calendar.dateComponents([.day], from: $0, to: start).day ?? 9) == 1 }
        }
        let open = days.filter { !games.contains(calendar.startOfDay(for: $0)) && !isDryLandDay($0) }
        let freeAway = open.filter { !isPracticeDay($0) && !nextToGame($0) }
        let practiceAway = open.filter { isPracticeDay($0) && !nextToGame($0) }
        let freeNext = open.filter { !isPracticeDay($0) && nextToGame($0) }
        let pool = freeAway + practiceAway + freeNext
        guard !pool.isEmpty else { return (week, []) }
        let count = min(week.sessions.count, pool.count)
        // Cancelled practices first, then the best kind of day, spread out within it.
        var chosen = Array(pool.filter { preferred.contains(calendar.startOfDay(for: $0)) }.prefix(count))
        // Within practice days, a hard practice comes last: the session after it would be the
        // day's second hard thing (practice intensity is part of the day's content).
        let practiceEasy = practiceAway.filter { !isHardPracticeDay($0) }
        let practiceHard = practiceAway.filter(isHardPracticeDay)
        for tier in [freeAway, practiceEasy, practiceHard, freeNext] where chosen.count < count {
            let left = tier.filter { !chosen.contains($0) }
            let need = min(count - chosen.count, left.count)
            guard need > 0 else { continue }
            chosen += (0..<need).map { left[($0 * left.count) / need] }
        }
        chosen.sort()
        let kept = keepADayOff(chosen, practiceAway: practiceAway, preferred: preferred, days: days,
                               isPracticeDay: isPracticeDay, isHardPracticeDay: isHardPracticeDay, games: games, calendar: calendar)
        chosen = kept.days
        let sessions = week.sessions.prefix(chosen.count).enumerated().map { index, session in
            GeneratedSession(date: chosen[index], title: session.title, focusQualities: session.focusQualities,
                             estimatedMinutes: session.estimatedMinutes, items: session.items, slot: session.slot)
        }
        return (GeneratedWeek(phase: week.phase, weekStart: week.weekStart, sessions: Array(sessions)), kept.removed)
    }

    /// The gym days of the week the athlete joins in (F311). The plan starts on the day they join, whatever weekday that is and
    /// whatever day the phone's week begins with: the joining day itself unless it holds practice or a game, a game is
    /// tomorrow, or it was `StarterRules.lastStartHour` or later. After it, free days away from games, a day apart; at most one
    /// workout per two days left. Past days are never chosen. `isNew`: a new lifter never gets a workout after practice in
    /// this week; others may, when no free day is left.
    public static func joinWeek(_ week: GeneratedWeek, joined: Date, isNew: Bool, isPracticeDay: (Date) -> Bool, gameDays: [Date],
                                calendar: Calendar = .current) -> GeneratedWeek {
        let joinDay = calendar.startOfDay(for: joined)
        let late = calendar.component(.hour, from: joined) >= StarterRules.lastStartHour
        let start = late ? calendar.date(byAdding: .day, value: 1, to: joinDay) ?? joinDay : joinDay
        let days = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: week.weekStart) }
            .map { calendar.startOfDay(for: $0) }.filter { $0 >= start }
        let games = Set(gameDays.map { calendar.startOfDay(for: $0) })
        func nextToGame(_ day: Date) -> Bool {
            [-1, 1].contains { step in calendar.date(byAdding: .day, value: step, to: day).map(games.contains) ?? false }
        }
        let open = days.filter { !games.contains($0) }
        let free = open.filter { !isPracticeDay($0) && !nextToGame($0) }
        let afterPractice = isNew ? [] : open.filter { isPracticeDay($0) && !nextToGame($0) }
        let count = min(week.sessions.count, (days.count + 1) / 2)
        var chosen: [Date] = []
        for tier in [free, afterPractice] {
            for day in tier where chosen.count < count {
                let apart = chosen.allSatisfy { abs(calendar.dateComponents([.day], from: $0, to: day).day ?? 0) >= 2 }
                if apart { chosen.append(day) }
            }
        }
        chosen.sort()
        let sessions = zip(chosen, week.sessions).map { day, session in
            GeneratedSession(date: day, title: session.title, focusQualities: session.focusQualities,
                             estimatedMinutes: session.estimatedMinutes, items: session.items, slot: session.slot)
        }
        return GeneratedWeek(phase: week.phase, weekStart: week.weekStart, sessions: sessions)
    }

    /// Why a session left the week: practice, games and gym days would fill all seven days
    /// and no suitable practice day could take it.
    public static let noDayOffLeft = "NO_DAY_OFF_LEFT"

    /// Seven training days would make the last one a seventh demanding day (the
    /// rest rule), losing the session. When practice, games and the gym days
    /// chosen would fill the whole week, the latest free-day gym session moves
    /// after a practice that is two or more days from a game and not a hard one
    /// — the session is kept and the week keeps its day off. With no such
    /// practice, the session is removed (`noDayOffLeft`): the athlete's own
    /// schedule leaves no room, nothing is added elsewhere in its place, and
    /// the week isn't shown with a session the rest rule would cancel.
    /// A cancelled practice's day is never moved.
    static func keepADayOff(_ chosen: [Date], practiceAway: [Date], preferred: Set<Date>, days: [Date],
                            isPracticeDay: (Date) -> Bool, isHardPracticeDay: (Date) -> Bool = { _ in false },
                            games: Set<Date>, calendar: Calendar) -> (days: [Date], removed: [Removed]) {
        func busy(_ day: Date) -> Bool {
            isPracticeDay(day) || games.contains(calendar.startOfDay(for: day)) || chosen.contains(day)
        }
        guard days.allSatisfy(busy) else { return (chosen, []) }
        guard let free = chosen.last(where: { !isPracticeDay($0) && !preferred.contains(calendar.startOfDay(for: $0)) })
        else { return (chosen, []) }
        let rest = chosen.filter { $0 != free }
        guard let target = practiceAway.filter({ !chosen.contains($0) && !isHardPracticeDay($0) })
                .max(by: { a, b in distance(a, rest, calendar) < distance(b, rest, calendar) })
        else { return (rest, [Removed(date: free, reason: noDayOffLeft)]) }
        return ((rest + [target]).sorted(), [])
    }

    /// Days to the nearest other gym day: a moved session goes where the week is emptiest.
    private static func distance(_ day: Date, _ chosen: [Date], _ calendar: Calendar) -> Int {
        chosen.map { abs(calendar.dateComponents([.day], from: $0, to: day).day ?? 0) }.min() ?? 7
    }
}

// MARK: - Exam weeks

/// Exam weeks get fewer, shorter gym sessions: at most two, one set less of
/// everything. Enough to keep what was built, with time and sleep left for
/// studying.
public enum ExamWeek {
    /// Two sessions at most, as far apart as the week allows (the engine's own
    /// sessions are already shorter in an exam week: `examOrLongDay`).
    public static func fewer(_ week: GeneratedWeek) -> GeneratedWeek {
        guard week.sessions.count > 2 else { return week }
        return GeneratedWeek(phase: week.phase, weekStart: week.weekStart,
                             sessions: [week.sessions[0], week.sessions[week.sessions.count - 1]])
    }

    public static func lighten(_ week: GeneratedWeek) -> GeneratedWeek {
        guard !week.sessions.isEmpty else { return week }
        let kept = fewer(week).sessions
        let lighter = kept.map { session in
            GeneratedSession(
                date: session.date, title: session.title, focusQualities: session.focusQualities,
                estimatedMinutes: max(15, Int((Double(session.estimatedMinutes) * 0.7).rounded())),
                items: session.items.map { item in
                    var dose = item.dose
                    dose.sets = max(1, dose.sets - 1)
                    return GeneratedPlannedItem(itemSlug: item.itemSlug, order: item.order, dose: dose, restSec: item.restSec,
                                                rationale: item.rationale, quality: item.quality)
                },
                slot: session.slot
            )
        }
        return GeneratedWeek(phase: week.phase, weekStart: week.weekStart, sessions: lighter)
    }
}

/// Which days count toward "days trained in a row" (the rest rule), and the
/// rule itself — one definition for the daily safety gate (`SCHED-REST-07`),
/// the session planner and the simulator (owner, 2026-12-13).
///
/// Counting: **completed** days only, from yesterday back, across week
/// boundaries; today's own session is never part of the count. A day is
/// demanding when anything demanding happened on it: practice (logged, or on
/// the schedule and not reported skipped or sick), a game, an outside workout,
/// or an ATHLE session with real work. A day ends the run only when nothing
/// demanding is known for it — mobility after a hard practice leaves the day a
/// practice day. Five completed demanding days in a row: a sixth may be
/// planned. Six: no seventh is prescribed.
public enum TrainingStreak {
    /// Completed demanding days in a row after which today gets no added training.
    public static let maxInARow = 6

    public static func restNeeded(completedInARow: Int) -> Bool { completedInARow >= maxInARow }

    /// Completed demanding days in a row before `today` (yesterday back), up to `limit`.
    public static func completedInARow(before today: Date, calendar: Calendar, limit: Int = 14,
                                       demanding: (Date) -> Bool) -> Int {
        completedInARow(limit: limit) { back in
            calendar.date(byAdding: .day, value: -back, to: calendar.startOfDay(for: today)).map(demanding) ?? false
        }
    }

    /// The same count by days back (1 = yesterday): the simulation's days are numbers.
    public static func completedInARow(limit: Int = 14, demandingDaysBack: (Int) -> Bool) -> Int {
        var count = 0
        for back in 1...max(1, limit) {
            guard demandingDaysBack(back) else { break }
            count += 1
        }
        return count
    }

    public static let restfulRoles: Set<String> = ["prep", "mobility", "recovery"]

    /// An easy flush is short: past this, easy conditioning is training again.
    public static let flushMinutes = 30

    /// Judged by what the exercise is (its plan profile), never by a session's name.
    public static func isRestful(_ profile: ExerciseProfile, minutes: Int? = nil) -> Bool {
        if restfulRoles.contains(profile.role) { return true }
        let easyFlush = profile.role == "conditioning" && profile.fatigue <= 1 && profile.impact == 0
        return easyFlush && (minutes ?? 0) <= flushMinutes
    }

    /// Whether a logged session makes its day a training day.
    /// `profiles`: the plan profile of each logged set's exercise (nil = unknown);
    /// `minutes`: the session's length. An unknown exercise or a session without
    /// sets (a Health or told workout) counts; the athlete's effort rating is
    /// never used — a low rating doesn't undo demanding content.
    public static func counts(_ profiles: [ExerciseProfile?], minutes: Int? = nil) -> Bool {
        guard !profiles.isEmpty else { return true }
        return !profiles.allSatisfy { $0.map { isRestful($0, minutes: minutes) } ?? false }
    }
}
