import Foundation
import SwiftData

/// "Change sport" puts a new sport in the place of the active one (B171). A Pro athlete's other sports, with their
/// positions and season dates, stay.
@MainActor
enum SportChange {
    /// `added` is new for this athlete. Only the sport that was active leaves; nothing else is deleted.
    static func replaceActive(with added: AthleteSport, athlete: Athlete, context: ModelContext) {
        let others = athlete.sports.filter { $0.id != added.id }
        let replaced = others.first(where: \.isPrimary) ?? others.min { $0.sportSlug < $1.sportSlug }
        if let replaced { context.delete(replaced) }
        for other in others where other.id != replaced?.id { other.isPrimary = false }
        added.isPrimary = true
    }

    /// Whether the athlete already plays it (B178: the pencil in Me could give the same sport twice).
    static func plays(_ slug: String, athlete: Athlete, besides id: String? = nil) -> Bool {
        athlete.sports.contains { $0.sportSlug == slug && $0.id != id }
    }
}
