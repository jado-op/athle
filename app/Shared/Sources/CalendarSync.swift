import CryptoKit
import Foundation
import SwiftData

/// Keeps the connected calendars current: reads the ones on this phone every time the app comes up, downloads the linked
/// ones (at most every half hour, or right away after a change), and turns their games into the
/// app's games — with the real start time and home/away — so the plan
/// tapers before them like any game added by hand. Practices and exams are
/// read straight from the download by `PracticeSchedule` and `ScheduleStore`.
@MainActor
enum CalendarSync {
    /// For linked calendars. It was three hours: practice cancelled at two was still on at four.
    static let refreshInterval: TimeInterval = 30 * 60

    /// Returns whether the schedule is another one now; every screen and the plan hear about it then.
    /// `phoneOnly`: just the calendars on this phone. They need no network, so they don't wait for it.
    @discardableResult
    static func refresh(athlete: Athlete, context: ModelContext, force: Bool = false, phoneOnly: Bool = false,
                        session: URLSession = .shared, now: Date = .now) async -> Bool {
        let feeds = ScheduleStore.feeds
        var schedule = ScheduleStore.imported
        // Calendars that were disconnected leave nothing behind.
        let connected = Set(feeds.map(\.id))
        let removedAny = schedule.byFeed.keys.contains { !connected.contains($0) }
        schedule.byFeed = schedule.byFeed.filter { connected.contains($0.key) }
        guard !feeds.isEmpty else {
            if removedAny || !schedule.byFeed.isEmpty { ScheduleStore.imported = ImportedSchedule() }
            applyGames(ImportedSchedule(), athlete: athlete, context: context, now: now)
            return false
        }
        let missing = feeds.contains { schedule.byFeed[$0.id] == nil }
        let fresh = schedule.fetchedAt.map { now.timeIntervalSince($0) < refreshInterval } ?? false
        let linksDue = !phoneOnly && (force || missing || removedAny || !fresh)
        let due = feeds.filter { PhoneCalendars.isPhone($0) || linksDue }
        guard !due.isEmpty else { return false }

        var fetched: [String: [ScheduleEvent]] = [:]
        for feed in due {
            // A calendar that can't be reached keeps its last download.
            if let events = try? await feed.fetchEvents(session: session, now: now) { fetched[feed.id] = events }
        }
        guard !athlete.isDeleted else { return false }
        // B161: the awaits above can take long; a calendar connected or disconnected meanwhile must win, so
        // start again from what is stored now and only add downloads for feeds that are still connected.
        let currentFeeds = ScheduleStore.feeds
        let stillConnected = Set(currentFeeds.map(\.id))
        schedule = ScheduleStore.imported
        schedule.byFeed = schedule.byFeed.filter { stillConnected.contains($0.key) }
        let before = ScheduleStore.imported
        for (id, events) in fetched where stillConnected.contains(id) { schedule.byFeed[id] = events }
        // The age of the linked ones, when there are any: reading the phone's own calendar doesn't make a link newer.
        let links = Set(currentFeeds.filter { !PhoneCalendars.isPhone($0) }.map(\.id))
        if links.isEmpty ? !fetched.isEmpty : fetched.keys.contains(where: links.contains) { schedule.fetchedAt = now }
        let changed = schedule.byFeed != before.byFeed
        if changed { rememberToday(before, schedule, athlete: athlete, now: now) }
        if schedule != before { ScheduleStore.imported = schedule }
        applyGames(schedule, athlete: athlete, context: context, now: now)
        // The plan right away, not after everything else that waits for the network.
        if changed { NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil) }
        return changed
    }

    // MARK: What changed about today

    static let todayKey = "week.calendarToday"
    /// The athlete closed the line about today.
    static let todayWasSeen = Notification.Name("ATHLE.calendarTodayWasSeen")

    private static func today(_ schedule: ImportedSchedule, now: Date, calendar: Calendar) -> [String: [CalendarToday.Slot]] {
        schedule.byFeed.mapValues { events in
            events.filter { !$0.cancelled && ($0.kind == .practice || $0.kind == .game) && calendar.isDate($0.start, inSameDayAs: now) }
                .map { .init(isGame: $0.kind == .game, start: $0.start, allDay: $0.allDay) }
        }
    }

    private static func savedToday(now: Date, calendar: Calendar) -> CalendarToday? {
        UserDefaults.standard.data(forKey: todayKey).flatMap { try? JSONDecoder().decode(CalendarToday.self, from: $0) }
            .flatMap { $0.day == DayKey.of(now, calendar: calendar) ? $0 : nil }
    }

    private static func saveToday(_ today: CalendarToday) {
        UserDefaults.standard.set(try? JSONEncoder().encode(today), forKey: todayKey)
    }

    /// Before a new reading replaces the last one: how today looked until now. The day's first look stays until the athlete has
    /// seen the change, so a practice that is off and on again is no change.
    static func rememberToday(_ before: ImportedSchedule, _ after: ImportedSchedule, athlete: Athlete, now: Date, calendar: Calendar = .current) {
        // Last read days ago: no picture of today the athlete could remember.
        let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: now)) ?? now
        let known = before.fetchedAt.map { $0 >= yesterday } ?? false
        var kept = savedToday(now: now, calendar: calendar) ?? CalendarToday(day: DayKey.of(now, calendar: calendar), seen: [:])
        let old = today(known ? before : after, now: now, calendar: calendar), new = today(after, now: now, calendar: calendar)
        // A game the athlete had put in themselves isn't news when the calendar brings it too.
        let ownGame = athlete.competitions.contains {
            !$0.isDeleted && !isFromCalendar($0.id) && calendar.isDate($0.date, inSameDayAs: now)
        }
        for (id, slots) in old {
            var seen = kept.seen[id] ?? slots
            if ownGame, !seen.contains(where: \.isGame), !slots.contains(where: \.isGame) { seen += (new[id] ?? []).filter(\.isGame) }
            kept.seen[id] = seen
        }
        saveToday(kept)
    }

    /// What Home and the Workout page say about today, as long as the plan agrees: the athlete's own word about the day goes before the calendar's.
    static func todayChanges(athlete: Athlete, now: Date = .now, calendar: Calendar = .current) -> [CalendarToday.Change] {
        guard let kept = savedToday(now: now, calendar: calendar) else { return [] }
        let key = DayKey.of(now, calendar: calendar)
        let practiceIsOn = PracticeSchedule.hasPractice(on: now, calendar: calendar), ownWord = PracticeOverride.hasPractice(on: key) != nil
        let games = athlete.competitions.filter { !$0.isDeleted && calendar.isDate($0.date, inSameDayAs: now) }
        return kept.changes(to: today(ScheduleStore.imported, now: now, calendar: calendar), now: now).filter { change in
            switch change {
            case .off(let slot): slot.isGame ? games.isEmpty : !practiceIsOn && !ownWord
            case .new(let slot), .moved(_, let slot):
                slot.isGame ? games.contains { slot.allDay || $0.date == slot.start } : practiceIsOn && !ownWord
            }
        }
    }

    static func todayLines(athlete: Athlete, words: SportLanguage, now: Date = .now) -> [String] {
        todayChanges(athlete: athlete, now: now).map {
            CalendarToday.line($0, practice: words.Practice, event: words.Event) { $0.formatted(date: .omitted, time: .shortened) }
        }
    }

    /// Read: the day as it is now is what the next change is compared with.
    static func todaySeen(now: Date = .now, calendar: Calendar = .current) {
        guard savedToday(now: now, calendar: calendar) != nil else { return }
        saveToday(CalendarToday(day: DayKey.of(now, calendar: calendar), seen: today(ScheduleStore.imported, now: now, calendar: calendar)))
        NotificationCenter.default.post(name: todayWasSeen, object: nil)
    }

    /// Imported games become `Competition`s with ids made from the event,
    /// so re-importing (or importing on a second phone) never duplicates
    /// one. A game that disappears from the calendar or gets cancelled is
    /// removed; past games are left alone.
    static func applyGames(_ schedule: ImportedSchedule, athlete: Athlete, context: ModelContext, now: Date = .now,
                           calendar: Calendar = .current) {
        // B151: a connected calendar with no download yet (new phone, failed first fetch) must not delete its games,
        // whoever calls this (a refresh, or a calendar connected on the schedule page).
        let removeMissing = !ScheduleStore.feeds.contains { schedule.byFeed[$0.id] == nil }
        let today = calendar.startOfDay(for: now)
        let sportSlug = athlete.activeSport?.sportSlug ?? athlete.sports.first?.sportSlug ?? ""
        let hidden = ScheduleStore.hiddenGameIDs, edited = ScheduleStore.editedGameIDs
        var wanted: [String: ScheduleEvent] = [:]
        for game in schedule.games where game.start >= today {
            let id = competitionID(for: game)
            if !hidden.contains(id) { wanted[id] = game }
        }
        // B158: the same game from two calendars (same start and kind) is one game. The one already in the app stays;
        // a second copy hands over its answers and goes.
        let known = Set(athlete.competitions.map(\.id))
        var firstByStart: [String: String] = [:]
        // Hidden in one calendar = hidden: its copy in another one doesn't bring it back.
        let hiddenStarts = Set(schedule.events.filter { $0.kind == .game && hidden.contains(competitionID(for: $0)) }
            .map { "\($0.start.timeIntervalSinceReferenceDate)|\($0.competitionKind)" })
        for (id, game) in wanted.sorted(by: { (known.contains($0.key) ? 0 : 1, $0.key) < (known.contains($1.key) ? 0 : 1, $1.key) }) {
            let key = "\(game.start.timeIntervalSinceReferenceDate)|\(game.competitionKind)"
            if hiddenStarts.contains(key) { wanted[id] = nil; continue }
            guard let kept = firstByStart[key] else { firstByStart[key] = id; continue }
            wanted[id] = nil
            if let copy = athlete.competitions.first(where: { $0.id == id }) {
                CompetitionMerge.moveAnswers(from: id, to: kept)
                context.delete(copy)
            }
        }
        if removeMissing {
            for competition in athlete.competitions where !competition.isDeleted && competition.id.hasPrefix(idPrefix) && competition.date >= today && wanted[competition.id] == nil {
                let stays = athlete.competitions.contains {
                    (wanted[$0.id] != nil || !$0.id.hasPrefix(idPrefix)) && calendar.isDate($0.date, inSameDayAs: competition.date)
                }
                if !stays, !wanted.values.contains(where: { calendar.isDate($0.start, inSameDayAs: competition.date) }) {
                    DayChoiceStore.gameRemoved(on: competition.date, calendar: calendar)
                }
                context.delete(competition)
            }
        }
        // Earliest first, so a game added by hand joins the day's first calendar game.
        for (id, game) in wanted.sorted(by: { ($0.value.start, $0.key) < ($1.value.start, $1.key) }) {
            let kind = CompetitionKind(rawValue: game.competitionKind) ?? .game
            let notes = [game.title, game.location].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
            if let existing = athlete.competitions.first(where: { $0.id == id }) {
                guard !edited.contains(id) else { continue }
                if existing.date != game.start {
                    if !calendar.isDate(existing.date, inSameDayAs: game.start) {
                        // Moved to another day: both days' answers follow, like a game the athlete moves.
                        let old = existing.date
                        if !athlete.competitions.contains(where: { $0.id != id && calendar.isDate($0.date, inSameDayAs: old) }) {
                            DayChoiceStore.gameRemoved(on: old, calendar: calendar)
                        }
                        DayChoiceStore.gameAdded(on: game.start, calendar: calendar)
                    }
                    existing.date = game.start
                }
                if existing.kind != kind { existing.kind = kind }
                if existing.isHome == game.isAway { existing.isHome = !game.isAway }
                if existing.notes != notes { existing.notes = notes }
            } else {
                // B158: a game added by hand on that day is this one: the calendar's replaces it and keeps its answers. A meet
                // added by hand is saved as the sport's usual event, the calendar says "meet": the same thing. A calendar's game
                // the athlete had moved first ("moved-") is the same one too, and goes before one added by hand.
                let copies = athlete.competitions.filter {
                    !$0.isDeleted && !$0.id.hasPrefix(idPrefix) && calendar.isDate($0.date, inSameDayAs: game.start)
                        && ($0.kind == kind || ($0.kind != .tournament && kind != .tournament))
                }
                let manual = copies.first { $0.id.hasPrefix(movedPrefix) } ?? copies.first
                if let manual { CompetitionMerge.moveAnswers(from: manual.id, to: id) }
                context.insert(Competition(id: id, sportSlug: sportSlug, date: game.start, kind: kind,
                                           isHome: !game.isAway, notes: notes, athlete: athlete))
                if let manual { context.delete(manual) }
                else { DayChoiceStore.gameAdded(on: game.start, calendar: calendar) }
            }
        }
        try? context.save()
    }

    static let idPrefix = "cal-"
    /// A calendar's competition the athlete moved to another day before the calendar did.
    static let movedPrefix = "moved-"

    /// From a calendar, or moved from one.
    static func isFromCalendar(_ id: String) -> Bool { id.hasPrefix(idPrefix) || id.hasPrefix(movedPrefix) }

    static func competitionID(for event: ScheduleEvent) -> String {
        idPrefix + SHA256.hash(data: Data(event.id.utf8)).prefix(12).map { String(format: "%02x", $0) }.joined()
    }

    /// The athlete removed a game, wherever they did it: an imported one stays removed (the next download brought it back,
    /// Project Zero A8) and the day's answer no longer says "game". The calendar itself is never touched.
    static func removeForAthlete(_ game: Competition, context: ModelContext, calendar: Calendar = .current) {
        if isImported(game) { ScheduleStore.hiddenGameIDs.insert(game.id) }
        let sameDay = game.athlete?.competitions.filter { $0.id != game.id && calendar.isDate($0.date, inSameDayAs: game.date) } ?? []
        if sameDay.isEmpty { DayChoiceStore.gameRemoved(on: game.date, calendar: calendar) }
        context.delete(game)
    }

    /// F214: how many calendar games the athlete hid, and bringing them all back (the next refresh, or `refresh(force:)`,
    /// puts them in the plan again). The row "Hidden games · Show again" in My week calls these.
    static var hiddenGameCount: Int { ScheduleStore.hiddenGameIDs.count }

    static func showHiddenGames() {
        ScheduleStore.hiddenGameIDs = []
    }

    /// The athlete changed an imported game (its kind, home or away, notes): their version stays through every download. An
    /// event moved in the calendar has a new id (it holds the start time), so a real change there still arrives.
    static func keepAthleteVersion(of game: Competition) {
        if isImported(game) { ScheduleStore.editedGameIDs.insert(game.id) }
    }

    /// Whether a game came from a connected calendar (and is kept in sync by it).
    static func isImported(_ competition: Competition) -> Bool {
        competition.id.hasPrefix(idPrefix)
    }
}
