import Foundation

/// How hard a practice was, in words (F082, N065): the 1 to 5 the log has always stored, said as words.
public enum PracticeEffort {
    public static let words = ["Very easy", "Easy", "Medium", "Hard", "As hard as I can"]

    /// "Easy" … "All out"; nil for a value outside 1 to 5.
    public static func word(_ hard: Int) -> String? {
        (1...5).contains(hard) ? words[hard - 1] : nil
    }

    /// The summary of a practice in words ("Hard, went well") instead of two bare scores. `hardSaid`: false = the 1 to 5
    /// came from a guess (a watch, the form's old preset) and isn't shown.
    public static func summary(hard: Int, hardSaid: Bool, went: Int) -> String {
        var parts: [String] = []
        if hardSaid, let phrase = phrase(hard) { parts.append(phrase) }
        if let outcome = Self.went(went) { parts.append(outcome) }
        return parts.joined(separator: ", ")
    }

    /// "medium effort": the effort inside a sentence line.
    public static func phrase(_ hard: Int) -> String? {
        switch hard {
        case 1: tr("very easy")
        case 2: tr("easy")
        case 3: tr("medium effort")
        case 4: tr("hard effort")
        case 5: tr("all-out effort")
        default: nil
        }
    }

    /// How it went, 1 (badly) to 5 (great).
    public static func went(_ value: Int) -> String? {
        switch value {
        case 1: tr("went badly")
        case 2: tr("went not so well")
        case 3: tr("went OK")
        case 4: tr("went well")
        case 5: tr("went great")
        default: nil
        }
    }
}

/// What the practice form edits, and how it becomes a log (B091, B098, F082, XD09). The log is always built
/// from the saved one: only the fields the athlete can see change, everything else (kind, note, ratings, tired
/// muscles from an older version) stays as it was. Nothing is preset: effort starts empty and minutes only come
/// from the schedule or the athlete's own tap.
public struct PracticeLogDraft: Equatable, Sendable {
    public var types: Set<String> = []
    /// 1 to 5; 0 = not answered.
    public var hard = 0
    /// 0 = not said.
    public var went = 0
    public var mood = 0
    /// nil until the schedule or the athlete says.
    public var minutes: Int?
    public var intent: String?
    public var enjoyment: Int?
    public var ratings: [String: Int] = [:]
    public var note = ""
    /// Ratings or the note were opened and changed: only then are they written back.
    public var detailsEdited = false

    public init() {}

    /// The form for a day: the saved log, or an empty one that takes only the schedule's minutes.
    public init(log: PracticeLog?, scheduledMinutes: Int?) {
        guard let log else {
            minutes = scheduledMinutes
            return
        }
        types = Set(log.types)
        hard = log.saidHard ?? 0
        went = log.saidWent
        mood = log.saidWent > 0 || log.went == 0 ? log.mood : 0
        minutes = log.minutes
        intent = log.intent
        enjoyment = log.enjoyment
        ratings = log.ratings
        note = log.note ?? ""
    }

    /// Saving needs an answer to "How hard?" (the log always carries one), or a saved log whose effort stays.
    public func canSave(over existing: PracticeLog?) -> Bool { hard > 0 || existing != nil }

    /// The log to save: the existing one with the visible fields changed, or a new one.
    public func log(over existing: PracticeLog?, id: String = UUID().uuidString, day: String, sportSlug: String,
                    typeOrder: [String]) -> PracticeLog {
        var log = existing ?? PracticeLog(id: id, day: day, sportSlug: sportSlug, types: [], hard: 3, went: 0, mood: 0)
        log.types = typeOrder.filter { types.contains($0) } + types.subtracting(typeOrder).sorted()
        let newHard = hard > 0 ? hard : log.hard
        // The evening's 0 to 10 effort stays while the 1 to 5 effort is unchanged.
        if log.hard != newHard { log.rpe = nil }
        log.hard = newHard
        log.went = went
        log.mood = mood
        log.minutes = minutes
        log.intent = intent
        log.enjoyment = enjoyment
        if detailsEdited {
            let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
            log.ratings = ratings
            log.note = trimmed.isEmpty ? nil : trimmed
        }
        return log
    }
}
