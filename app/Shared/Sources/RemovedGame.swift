import Foundation
import SwiftData

/// A game taken out of the week that can come back whole (B094): the same id, sport and time, with its result, chance and
/// evening answers. A game from a calendar stays the calendar's: later changes there still reach it after Undo.
@MainActor
struct RemovedGame {
    private let id: String
    private let sportSlug: String
    private let date: Date
    private let kind: CompetitionKind
    private let isHome: Bool
    private let notes: String?
    private let result: CompetitionResult?
    private let outlook: CompetitionOutlook?
    private let evening: GameEvening?
    private let wasHidden: Bool
    private let defaults: UserDefaults

    /// Remembers the game. Call before it is removed (`CalendarSync.removeForAthlete`).
    init(_ game: Competition, _ defaults: UserDefaults = .standard) {
        id = game.id
        sportSlug = game.sportSlug
        date = game.date
        kind = game.kind
        isHome = game.isHome
        notes = game.notes
        result = CompetitionStore.results(defaults)[game.id]
        outlook = CompetitionStore.outlooks(defaults)[game.id]
        evening = CompetitionStore.evenings(defaults)[game.id]
        wasHidden = ScheduleStore.hiddenGameIDs.contains(game.id)
        self.defaults = defaults
    }

    /// Undo. Nothing happens when the game is already back (a calendar download can be faster).
    func restore(athlete: Athlete, context: ModelContext) {
        if !wasHidden { ScheduleStore.hiddenGameIDs.remove(id) }
        if !athlete.competitions.contains(where: { $0.id == id && !$0.isDeleted }) {
            context.insert(Competition(id: id, sportSlug: sportSlug, date: date, kind: kind, isHome: isHome, notes: notes, athlete: athlete))
        }
        if let outlook { CompetitionStore.save(outlook, defaults) }
        if let evening { CompetitionStore.save(evening, defaults) }
        // Last: the result as it was, not as the evening would write it.
        if let result { CompetitionStore.save(result, defaults) }
        try? context.save()
    }
}
