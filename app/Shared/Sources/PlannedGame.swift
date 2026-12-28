import Foundation
import SwiftData

/// The competitions the planner plans around: the athlete's own, or, while a change is only being tried out (`DaySandbox`),
/// those with the change in them. The stored competitions are never touched by a try.
struct PlannedGame: Codable, Equatable {
    var id: String
    var date: Date
    var kind: CompetitionKind
    var isHome: Bool

    /// Only ever written inside a sandbox; the phone's own store never holds it.
    private static let key = "day.triedGames"

    @MainActor static func of(_ athlete: Athlete) -> [PlannedGame] {
        if DaySandbox.isOpen, let tried = UserDefaults.day.data(forKey: key).flatMap({ try? JSONDecoder().decode([PlannedGame].self, from: $0) }) { return tried }
        return athlete.competitions.map { PlannedGame(id: $0.id, date: $0.date, kind: $0.kind, isHome: $0.isHome) }
    }

    private static func tryOut(_ games: [PlannedGame]) {
        UserDefaults.day.set(try? JSONEncoder().encode(games), forKey: key)
    }

    /// Told again ("match Saturday 4pm"): the one already there gets the time and the note.
    @MainActor static func add(_ game: DayChange.Game, for athlete: Athlete, calendar: Calendar = .current) {
        let kind = CompetitionKind(rawValue: game.kind) ?? .game
        if DaySandbox.isOpen {
            var games = of(athlete)
            if game.moved == nil, let same = games.firstIndex(where: { calendar.isDate($0.date, inSameDayAs: game.at) && $0.kind == kind }) {
                if game.hasTime { games[same].date = game.at }
            } else {
                games.append(PlannedGame(id: "tried-\(game.at.timeIntervalSince1970)", date: game.at, kind: kind, isHome: game.moved?.isHome ?? true))
            }
            tryOut(games)
            return
        }
        if game.moved == nil, let same = athlete.competitions.first(where: { calendar.isDate($0.date, inSameDayAs: game.at) && $0.kind == kind }) {
            if game.hasTime { CalendarSync.keepAthleteVersion(of: same); same.date = game.at }
            if let note = game.note, !note.isEmpty { same.notes = note }
        } else {
            // Moved by the athlete before their calendar shows it: marked, so the calendar's own copy takes its place later.
            let id = game.moved.map { CalendarSync.isFromCalendar($0.id) } == true ? CalendarSync.movedPrefix + UUID().uuidString : UUID().uuidString
            athlete.modelContext?.insert(Competition(id: id, sportSlug: game.moved?.sport ?? athlete.activeSport?.sportSlug ?? "general", date: game.at,
                                                     kind: kind, isHome: game.moved?.isHome ?? true, notes: game.note, athlete: athlete))
            if let moved = game.moved { CompetitionStore.carry(from: moved.id, to: id) }
        }
        try? athlete.modelContext?.save()
    }

    /// All competitions of that day, or the one with `id`.
    @MainActor static func remove(on day: Date, id: String? = nil, for athlete: Athlete, calendar: Calendar = .current) {
        if DaySandbox.isOpen {
            tryOut(of(athlete).filter { !calendar.isDate($0.date, inSameDayAs: day) || (id != nil && $0.id != id) })
            return
        }
        guard let context = athlete.modelContext else { return }
        for game in athlete.competitions.filter({ calendar.isDate($0.date, inSameDayAs: day) && (id == nil || $0.id == id) }) {
            CalendarSync.removeForAthlete(game, context: context, calendar: calendar)
        }
        try? context.save()
    }

    /// The undo: the competitions of those days as they were. False when one of them was changed again since; then it stays.
    @MainActor static func restore(_ old: [DayChanges.GameState], instead new: [DayChanges.GameState], for athlete: Athlete) -> Bool {
        let stored = Dictionary(athlete.competitions.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var whole = true
        var tried = of(athlete)
        for state in new where !old.contains(state) {
            guard let game = stored[state.id], DayChanges.GameState(game) == state else { whole = false; continue }
            // Changed, not added: put back below.
            if old.contains(where: { $0.id == state.id }) { continue }
            if DaySandbox.isOpen { tried.removeAll { $0.id == state.id } } else { athlete.modelContext?.delete(game) }
        }
        for state in old where !new.contains(state) {
            let kind = CompetitionKind(rawValue: state.kind) ?? .game
            let now = stored[state.id]
            // Changed again since, or removed since: the athlete's later word stays.
            if let changed = new.first(where: { $0.id == state.id }) {
                guard let now, DayChanges.GameState(now) == changed else { whole = false; continue }
            } else if now != nil { whole = false; continue }
            if DaySandbox.isOpen {
                tried.removeAll { $0.id == state.id }
                tried.append(PlannedGame(id: state.id, date: state.date, kind: kind, isHome: state.isHome))
                continue
            }
            if let now { now.date = state.date; now.notes = state.notes; now.isHome = state.isHome } else {
                athlete.modelContext?.insert(Competition(id: state.id, sportSlug: state.sport, date: state.date, kind: kind, isHome: state.isHome,
                                                         notes: state.notes, athlete: athlete))
            }
            if !state.hidden { ScheduleStore.hiddenGameIDs.remove(state.id) }
            if !state.edited { ScheduleStore.editedGameIDs.remove(state.id) }
        }
        if DaySandbox.isOpen { tryOut(tried) } else { try? athlete.modelContext?.save() }
        return whole
    }
}
