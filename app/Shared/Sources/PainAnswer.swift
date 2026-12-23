import Foundation

/// One question about pain and what it changed: saved as soon as it's answered (closing the sheet early never loses
/// it), and still correctable — the last answer given in the sheet counts, not everything ever ticked in it.
public struct PainAnswer: Sendable, Equatable {
    /// The day's report without this question's answer: what counts again when the answer is taken back.
    public private(set) var before: PainReport?
    /// What the picks are added to (nil when the page already shows the day's areas: then the picks are the whole answer).
    private var base: PainReport?
    /// What this question saved (nil: nothing yet, or taken back).
    public private(set) var saved: PainReport?

    /// `shown`: the page opens with the day's areas already ticked.
    public init(before: PainReport?, shown: Bool) {
        self.before = before
        base = shown ? nil : before
    }

    /// The day's report with these picks. `stored` is what the day holds now: pain said somewhere else while the
    /// question was open (the Watch) is never lost.
    public mutating func report(day: String, areas: Set<PainArea>, level: PainLevel, stored: PainReport?) -> PainReport {
        if stored != (saved ?? before) {
            before = stored
            base = stored
        }
        let report = PainReport.joining(base, day: day, areas: areas, level: level)
        saved = report
        return report
    }

    /// The athlete changed the answer to "nothing hurts". True: the day goes back to `before`. False: this question
    /// saved nothing, or something else was added since — then the report stays.
    public mutating func takeBack(stored: PainReport?) -> Bool {
        guard let mine = saved else { return false }
        saved = nil
        if stored == mine { return true }
        before = stored
        base = stored
        return false
    }
}
