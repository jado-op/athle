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
        for feed in feeds {
            // A calendar that can't be reached keeps its last download.
            if let events = try? await feed.fetchEvents(session: session, now: now) {
                schedule.byFeed[feed.id] = events
                downloaded = true
            }
        }
        guard !athlete.isDeleted else { return false }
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
        let today = calendar.startOfDay(for: now)
        let sportSlug = athlete.activeSport?.sportSlug ?? athlete.sports.first?.sportSlug ?? ""
        let hidden = ScheduleStore.hiddenGameIDs, edited = ScheduleStore.editedGameIDs
        var wanted: [String: ScheduleEvent] = [:]
        for game in schedule.games where game.start >= today {
            let id = competitionID(for: game)
            if !hidden.contains(id) { wanted[id] = game }
        }
        for competition in athlete.competitions where competition.id.hasPrefix(idPrefix) && competition.date >= today && wanted[competition.id] == nil {
            let stays = athlete.competitions.contains {
                (wanted[$0.id] != nil || !$0.id.hasPrefix(idPrefix)) && calendar.isDate($0.date, inSameDayAs: competition.date)
            }
            if !stays, !wanted.values.contains(where: { calendar.isDate($0.start, inSameDayAs: competition.date) }) {
                DayChoiceStore.gameRemoved(on: competition.date, calendar: calendar)
            }
            context.delete(competition)
        }
        for (id, game) in wanted {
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
                context.insert(Competition(id: id, sportSlug: sportSlug, date: game.start, kind: kind,
                                           isHome: !game.isAway, notes: notes, athlete: athlete))
                DayChoiceStore.gameAdded(on: game.start, calendar: calendar)
            }
        }
        try? context.save()
    }

    static let idPrefix = "cal-"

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
