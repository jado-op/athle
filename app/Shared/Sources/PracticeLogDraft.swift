import Foundation

/// How hard a practice was, in words (F082, N065): the 1 to 5 the log has always stored, said as words.
public enum PracticeEffort {
    public static let words = ["Very easy", "Easy", "Medium", "Hard", "As hard as I can"]

    /// The words on the app's one effort scale, 0 to 10 (canon: 2, 3, 5, 7, 9), as the evening and the workout check save it.
    public static let rpe = [2, 3, 5, 7, 9]

    /// "Easy" … "As hard as I can"; nil for a value outside 1 to 5.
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
    /// The note as the form showed it: it is written back only when the athlete changed it.
    private var openedNote = ""

    public init() {}

    /// The form for a day: the saved log, or an empty one that takes only the schedule's minutes.
    public init(log: PracticeLog?, scheduledMinutes: Int?) {
        guard let log else {
            minutes = scheduledMinutes
            return
        }
        types = Set(log.types)
        // The evening's 0 to 10 answer is an answer too; a watch's guess and the old form's preset 3 are not.
        hard = log.rpe != nil ? log.hard : log.saidHard ?? 0
        went = log.saidWent
        mood = log.saidWent > 0 || log.went == 0 ? log.mood : 0
        minutes = log.minutes
        intent = log.intent
        enjoyment = log.enjoyment
        ratings = log.ratings
        note = log.shownNote ?? ""
        openedNote = note
    }

    /// The same practice, but another sport's: what was worked on and each part's rating are that sport's own words.
    public var forAnotherSport: PracticeLogDraft {
        var draft = self
        draft.types = []
        draft.ratings = [:]
        return draft
    }

    /// Saving needs an answer to "How hard?" (the log always carries one), or a saved log whose effort stays. Saying how a
    /// watch's practice went asks for it too: with "went" said, the log's `hard` reads as the athlete's word, and a guess isn't.
    public func canSave(over existing: PracticeLog?) -> Bool {
        hard > 0 || (existing.map { went == 0 || went == $0.saidWent } ?? false)
    }

    /// The log to save: the existing one with the visible fields changed, or a new one.
    public func log(over existing: PracticeLog?, id: String = UUID().uuidString, day: String, sportSlug: String,
                    typeOrder: [String]) -> PracticeLog {
        var log = existing ?? PracticeLog(id: id, day: day, sportSlug: sportSlug, types: [], hard: 3, went: 0, mood: 0)
        log.types = typeOrder.filter { types.contains($0) } + types.subtracting(typeOrder).sorted()
        // The evening's exact 0 to 10 answer stays while the word is the same. A new answer is saved on that scale too:
        // `hard` alone doesn't tell the plan and the twin that the athlete said it.
        let newAnswer = log.hard != hard || (log.rpe == nil && log.saidHard == nil)
        if hard > 0 { log.hard = hard }
        log.went = went
        log.mood = mood
        log.minutes = minutes
        log.intent = intent
        log.enjoyment = enjoyment
        log.ratings = ratings
        if note != openedNote {
            let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
            log.note = trimmed.isEmpty ? nil : trimmed
        }
        // Also when "went" was taken back or the note changed: those were what said the effort was the athlete's own.
        if hard > 0, newAnswer || (log.rpe == nil && log.saidHard == nil) { log.rpe = PracticeEffort.rpe[min(max(hard, 1), 5) - 1] }
        return log
    }
}
