import CryptoKit
import Foundation
import SwiftData

/// Keeps the connected calendars current: downloads them (at most every few
/// hours, or right away after a change), and turns their games into the
/// app's games — with the real start time and home/away — so the plan
/// tapers before them like any game added by hand. Practices and exams are
/// read straight from the download by `PracticeSchedule` and `ScheduleStore`.
@MainActor
enum CalendarSync {
    static let refreshInterval: TimeInterval = 3 * 3600

    /// Returns whether anything was downloaded.
    @discardableResult
    static func refresh(athlete: Athlete, context: ModelContext, force: Bool = false,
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
        if !force, !missing, !removedAny, let fetched = schedule.fetchedAt, now.timeIntervalSince(fetched) < refreshInterval {
            return false
        }

        var downloaded = false
        var fetched: [String: [ScheduleEvent]] = [:]
        for feed in feeds {
            // A calendar that can't be reached keeps its last download.
            if let events = try? await feed.fetchEvents(session: session, now: now) {
                fetched[feed.id] = events
                downloaded = true
            }
        }
        guard !athlete.isDeleted else { return false }
        // B161: the awaits above can take long; a calendar connected or disconnected meanwhile must win, so
        // start again from what is stored now and only add downloads for feeds that are still connected.
        let currentFeeds = ScheduleStore.feeds
        let stillConnected = Set(currentFeeds.map(\.id))
        schedule = ScheduleStore.imported
        schedule.byFeed = schedule.byFeed.filter { stillConnected.contains($0.key) }
        for (id, events) in fetched where stillConnected.contains(id) { schedule.byFeed[id] = events }
        if downloaded { schedule.fetchedAt = now }
        ScheduleStore.imported = schedule
        applyGames(schedule, athlete: athlete, context: context, now: now)
        return downloaded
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
