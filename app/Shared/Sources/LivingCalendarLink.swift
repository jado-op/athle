#if os(iOS)
import Foundation
import SwiftData

/// "Already in your calendar?" (Project 2C): the week an athlete never has to type. A calendar picked in the setup waits here,
/// on this phone only, until the plan is built; then it is connected exactly like one connected in My week (`ScheduleStore`,
/// `CalendarSync`). Until then going back, Undo and a new start of the app leave no calendar connected that nobody kept.
@MainActor
enum SetupCalendars {
    struct Picked: Codable {
        var feed: CalendarFeed
        var events: [ScheduleEvent]
    }

    private struct Kept: Codable {
        var athleteID: String
        var picked: [Picked]
    }

    /// "onboarding." names are never backed up.
    static let key = "onboarding.calendars"

    static func all(athleteID: String) -> [Picked] {
        guard let data = UserDefaults.standard.data(forKey: key), let kept = try? JSONDecoder().decode(Kept.self, from: data),
              kept.athleteID == athleteID else { return [] }
        return kept.picked
    }

    /// The last two stay: Undo after picking another one brings the first back.
    static func pick(_ feed: CalendarFeed, _ events: [ScheduleEvent], athleteID: String) {
        let picked = all(athleteID: athleteID).filter { $0.feed.id != feed.id } + [Picked(feed: feed, events: events)]
        // One that is connected already has to be in the list to be disconnected again.
        let connected = Set(ScheduleStore.feeds.map(\.id)), recent = Set(picked.suffix(2).map(\.feed.id))
        let kept = Kept(athleteID: athleteID, picked: picked.filter { recent.contains($0.feed.id) || connected.contains($0.feed.id) })
        UserDefaults.standard.set(try? JSONEncoder().encode(kept), forKey: key)
    }

    /// Signing in half way through the setup changes whose it is, not which calendar was picked.
    static func move(from old: String, to new: String) {
        let picked = all(athleteID: old)
        guard old != new, !picked.isEmpty else { return }
        UserDefaults.standard.set(try? JSONEncoder().encode(Kept(athleteID: new, picked: picked)), forKey: key)
    }

    /// The week as it is right now: days that are over are gone, a day that has come is read from the calendar, and an account
    /// that has a calendar already shows it instead of asking for days ATHLE knows. For every way back to the page: a new start,
    /// the app opened again after midnight, Undo.
    static func renewed(_ week: LivingWeek, athleteID: String, now: Date = .now) -> LivingWeek {
        var week = week
        week.forgetPast(now: now)
        if let id = week.linked?.feedID {
            if let there = current(id, athleteID: athleteID, now: now) { week.link(there) } else { week.unlink() }
        } else if all(athleteID: athleteID).isEmpty, let there = connected(now: now) {
            week.link(there)
        }
        return week
    }

    static func clear() { UserDefaults.standard.removeObject(forKey: key) }

    /// What a calendar says about the coming days, read by the planner's own rules.
    static func reading(_ feed: CalendarFeed, _ events: [ScheduleEvent], now: Date = .now) -> LivingCalendar {
        let schedule = ImportedSchedule(byFeed: [feed.id: events])
        return LivingCalendar(feedID: feed.id, name: feed.name, games: schedule.games.map(\.start), now: now) { schedule.practiceStatus(on: $0) }
    }

    /// The week's calendar on today's seven days; nil when it is kept nowhere any more.
    static func current(_ id: String, athleteID: String, now: Date = .now) -> LivingCalendar? {
        if let picked = all(athleteID: athleteID).first(where: { $0.feed.id == id }) { return reading(picked.feed, picked.events, now: now) }
        return connected(id, now: now)
    }

    /// What is connected already, read together as the planner does when there is more than one.
    static func connected(_ id: String? = nil, now: Date = .now) -> LivingCalendar? {
        let feeds = ScheduleStore.feeds
        guard let feed = feeds.first(where: { id == nil || $0.id == id }) else { return nil }
        let events = connectedEvents()
        var calendar = reading(feed, events, now: now)
        let speaks = feeds.filter { feed in ScheduleStore.imported.byFeed[feed.id]?.contains { [.practice, .game].contains($0.kind) } == true }
        if !speaks.isEmpty { calendar.name = speaks.map(\.name).joined(separator: ", ") }
        // What was taken out of it in the app stays out.
        calendar.skipped = hiddenDays(events, hidden: ScheduleStore.hiddenGameIDs).intersection(calendar.games)
        return calendar
    }

    private static func connectedEvents() -> [ScheduleEvent] {
        let imported = ScheduleStore.imported
        return ScheduleStore.feeds.flatMap { imported.byFeed[$0.id] ?? [] }
    }

    /// The competitions of each day, as the app names them.
    private static func games(_ events: [ScheduleEvent]) -> [String: Set<String>] {
        var days: [String: Set<String>] = [:]
        for event in events where event.kind == .game && !event.cancelled {
            days[DayKey.of(event.start), default: []].insert(CalendarSync.competitionID(for: event))
        }
        return days
    }

    /// Days whose every competition was taken out. Hidden in one calendar = hidden: its copy in another one too, as the plan
    /// reads it (`CalendarSync.applyGames`).
    private static func hiddenDays(_ events: [ScheduleEvent], hidden: Set<String>) -> Set<String> {
        func same(_ event: ScheduleEvent) -> String { "\(event.start.timeIntervalSinceReferenceDate)|\(event.competitionKind)" }
        let there = events.filter { $0.kind == .game && !$0.cancelled }
        let gone = Set(there.filter { hidden.contains(CalendarSync.competitionID(for: $0)) }.map(same))
        return Set(there.map { DayKey.of($0.start) }).subtracting(there.filter { !gone.contains(same($0)) }.map { DayKey.of($0.start) })
    }

    /// Read again when the app is opened: a practice cancelled since is cancelled here too. Out of reach, or no longer allowed:
    /// the last reading stays, as everywhere in the app.
    static func refresh(_ id: String, athleteID: String) async -> LivingCalendar? {
        guard let picked = all(athleteID: athleteID).first(where: { $0.feed.id == id }), let events = try? await picked.feed.fetchEvents(),
              all(athleteID: athleteID).contains(where: { $0.feed.id == id }) else { return nil }
        pick(picked.feed, events, athleteID: athleteID)
        return reading(picked.feed, events)
    }

    /// The week's competitions, as competitions: the calendar's first, so one of the athlete's own that comes back when the calendar
    /// goes finds its day free. `written`: what this setup put in before (day → id); what it has put in now comes back.
    static func saveGames(_ week: LivingWeek, written: [String: String], sport: String, kind: CompetitionKind, athlete: Athlete, context: ModelContext) -> [String: String] {
        connect(week, athlete: athlete, context: context)
        // A competition taken out somewhere else meanwhile isn't ours any more.
        var games = written.filter { entry in athlete.competitions.contains { $0.id == entry.value && !$0.isDeleted } }
        let own = Set(games.values)
        let there = Set(athlete.competitions.filter { !own.contains($0.id) && !$0.isDeleted }.map { DayKey.of($0.date) })
        let changes = LivingSave(week).gameChanges(written: games, there: there)
        for id in changes.remove {
            if let game = athlete.competitions.first(where: { $0.id == id }) { context.delete(game) }
            games = games.filter { $0.value != id }
        }
        // Only another sport changes them: a tournament told while trying a change stays a tournament.
        for game in athlete.competitions where own.contains(game.id) && !game.isDeleted && game.sportSlug != sport {
            game.sportSlug = sport
            game.kind = kind
        }
        for day in changes.add {
            // Midnight = "time not set" everywhere in the app (`GameTime`).
            guard let date = LivingWeek.date(day) else { continue }
            let game = Competition(sportSlug: sport, date: date, kind: kind, athlete: athlete)
            context.insert(game)
            games[day] = game.id
        }
        return games
    }

    /// The plan is being built: the calendar in the week is connected, one that was let go is disconnected, and a competition the
    /// athlete took out stays out. Calendars connected anywhere else are never touched.
    static func connect(_ week: LivingWeek, athlete: Athlete, context: ModelContext) {
        let picked = all(athleteID: athlete.id), linked = week.linked
        guard !picked.isEmpty || linked != nil else { return }
        var feeds = ScheduleStore.feeds, imported = ScheduleStore.imported
        for calendar in picked where calendar.feed.id != linked?.feedID {
            feeds.removeAll { $0.id == calendar.feed.id }
            imported.byFeed[calendar.feed.id] = nil
        }
        if let mine = picked.first(where: { $0.feed.id == linked?.feedID }) {
            if !feeds.contains(where: { $0.id == mine.feed.id }) { feeds.append(mine.feed) }
            imported.byFeed[mine.feed.id] = mine.events
            imported.fetchedAt = .now
        }
        if feeds != ScheduleStore.feeds { ScheduleStore.feeds = feeds }
        ScheduleStore.imported = imported
        if let linked {
            var hidden = ScheduleStore.hiddenGameIDs
            // One the athlete moved to another day is hidden on its old one: it doesn't come back beside itself.
            let moved = athlete.competitions.contains { $0.id.hasPrefix(CalendarSync.movedPrefix) }
            let events = picked.contains { $0.feed.id == linked.feedID } ? imported.byFeed[linked.feedID] ?? [] : connectedEvents()
            let gone = hiddenDays(events, hidden: hidden)
            for (day, ids) in games(events) {
                if linked.skipped.contains(day) { hidden.formUnion(ids) } else if !moved, gone.contains(day) { hidden.subtract(ids) }
            }
            if hidden != ScheduleStore.hiddenGameIDs { ScheduleStore.hiddenGameIDs = hidden }
        }
        CalendarSync.applyGames(imported, athlete: athlete, context: context)
        // Another sport was picked after the calendar: its competitions follow, like the athlete's own.
        let sport = athlete.activeSport?.sportSlug
        for game in athlete.competitions where CalendarSync.isImported(game) && !game.isDeleted {
            if let sport, game.sportSlug != sport { game.sportSlug = sport }
        }
    }
}
#endif
