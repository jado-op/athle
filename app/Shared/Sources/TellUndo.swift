import Foundation
import SwiftData
#if canImport(UserNotifications)
import UserNotifications
#endif

/// Takes back one save of Tell ATHLE: the settings it changed and the games, workouts and season dates it touched go back to
/// exactly what they were. Made before the save, closed right after it, so nothing that changes later is ever undone.
/// Pain and a head knock are saved before it starts and are never part of it.
@MainActor
final class TellUndo {
    private struct Game { let id, sport: String; let date: Date; let kind: CompetitionKind; let home: Bool; let notes: String? }
    private struct Workout { let minutes: Int; let start: Date; let notes: String?; let effort: Int? }

    private let settings: [String: Any]
    private var changed: [String: Any?] = [:]
    /// The game results as the save left them.
    private var resultsAfter: Data?
    private let games: [Game]
    private let workouts: [String: Workout]
    private let season: (start: Date, end: Date)?
    private var newGames: Set<String> = []
    private var newWorkouts: Set<String> = []
    private weak var athlete: Athlete?

    init(athlete: Athlete) {
        self.athlete = athlete
        settings = UserDefaults.standard.dictionaryRepresentation()
        games = athlete.competitions.map { Game(id: $0.id, sport: $0.sportSlug, date: $0.date, kind: $0.kind, home: $0.isHome, notes: $0.notes) }
        workouts = Dictionary(athlete.sessions.map { ($0.clientId, Workout(minutes: $0.minutes, start: $0.startedAt, notes: $0.notes, effort: $0.sessionRPE)) }, uniquingKeysWith: { first, _ in first })
        season = athlete.activeSport.map { ($0.seasonStart, $0.seasonEnd) }
    }

    /// The save is done: what differs now is what it did.
    func finish(athlete: Athlete) {
        let now = UserDefaults.standard.dictionaryRepresentation()
        for key in Set(settings.keys).union(now.keys) {
            let old = settings[key], new = now[key]
            if (old as? NSObject) != (new as? NSObject) { changed[key] = .some(old) }
        }
        resultsAfter = UserDefaults.standard.data(forKey: CompetitionStore.resultsKey)
        // Today's report belongs to the pain path, never to an undo.
        changed.removeValue(forKey: PainStore.key)
        newGames = Set(athlete.competitions.map(\.id)).subtracting(games.map(\.id))
        newWorkouts = Set(athlete.sessions.map(\.clientId)).subtracting(workouts.keys)
    }

    /// A result was changed on the games page after the save: taking the save back would take that away too.
    var isOutdated: Bool { UserDefaults.standard.data(forKey: CompetitionStore.resultsKey) != resultsAfter }

    func run(context: ModelContext) {
        guard let athlete, !athlete.isDeleted else { return }
        for (key, old) in changed {
            if let old { UserDefaults.standard.set(old, forKey: key) } else { UserDefaults.standard.removeObject(forKey: key) }
        }
        for game in athlete.competitions where newGames.contains(game.id) { context.delete(game) }
        for game in games {
            if let same = athlete.competitions.first(where: { $0.id == game.id && !$0.isDeleted }) {
                if same.date != game.date { same.date = game.date }
                if same.notes != game.notes { same.notes = game.notes }
            } else {
                context.insert(Competition(id: game.id, sportSlug: game.sport, date: game.date, kind: game.kind, isHome: game.home, notes: game.notes, athlete: athlete))
            }
        }
        for session in athlete.sessions {
            if newWorkouts.contains(session.clientId) {
                // A restore must not bring it back.
                CloudSync.discard(sessionClientId: session.clientId)
                context.delete(session)
            } else if let old = workouts[session.clientId] {
                if session.minutes != old.minutes { session.minutes = old.minutes }
                if session.startedAt != old.start { session.startedAt = old.start }
                if session.notes != old.notes { session.notes = old.notes }
                if session.sessionRPE != old.effort { session.sessionRPE = old.effort }
            }
        }
        if let season, let sport = athlete.activeSport {
            if sport.seasonStart != season.start { sport.seasonStart = season.start }
            if sport.seasonEnd != season.end { sport.seasonEnd = season.end }
        }
        try? context.save()
    }
}

#if canImport(UserNotifications)
extension AwayReminders {
    /// The reminders of days that aren't away days after all.
    static func cancel(_ days: [Date]) {
        guard !days.isEmpty else { return }
        let keys = days.map { DayKey.of($0) }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: keys.map { prefix + $0 } + keys.map { prefix + "eve." + $0 })
    }
}
#endif

extension HealthWorkoutInbox {
    /// The regions told words stand for (the same reading as `logTold`).
    static func toldRegions(patterns: [String], qualities: [String]) -> [GymRegion] {
        var out: [GymRegion] = []
        if patterns.contains(where: { ["push", "pull"].contains($0) }) || qualities.contains("upperStrength") { out.append(.upper) }
        if patterns.contains(where: { ["squat", "hinge", "lunge"].contains($0) }) || qualities.contains("lowerStrength") { out.append(.lower) }
        if patterns.contains("core") || qualities.contains("core") { out.append(.core) }
        return out
    }

    /// "Did legs today" about a workout the watch saved and the athlete already answered: the words join that answer
    /// (the harder one wins), no second workout appears. Its time and minutes stay the watch's.
    static func addTold(to session: Session, patterns: [String], qualities: [String], level: Int, context: ModelContext) {
        let band: WorkoutTagging.Band = level >= 3 ? .veryHard : level <= 1 ? .light : .solid
        let effort = level >= 3 ? 8 : level <= 1 ? 3 : 5
        var all = answers
        var answer = all[session.clientId] ?? WorkoutTagging.Answer()
        for region in toldRegions(patterns: patterns, qualities: qualities) {
            let known = answer.regions[region.rawValue].flatMap(WorkoutTagging.Band.init(rawValue:))
            answer.regions[region.rawValue] = max(known ?? band, band).rawValue
        }
        answer.cardio = answer.cardio || qualities.contains("conditioning")
        let rating = max(answer.rating ?? effort, effort)
        // Written through `changeRating`, which tells everything that caches by the inbox's revision.
        answer.rating = nil
        all[session.clientId] = answer
        answers = all
        session.sessionRPE = rating
        if !answer.regions.isEmpty { SessionKinds.record(session.clientId, .gym) }
        changeRating(rating, for: session)
        try? context.save()
    }
}
