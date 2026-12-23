import Foundation

/// The two short letters on "What ATHLE knows about you" (F119, F316): the first week, and last month when something was
/// learned. Counts, up to two lines, one thing that comes next. Never a zero, never a pointer to a line that isn't there.
/// Foundation only (harness); `TwinKnowledgeStore` gathers the data and keeps what was closed.
public struct TwinLetter: Equatable, Sendable {
    /// "week1", or the month it is about ("2026-11"): what closing remembers.
    public var month: String
    /// In the athlete's language.
    public var title: String
    /// "5 check-ins · 2 workouts · 2 practices", only what is above zero; nil when nothing was counted.
    public var counts: String?
    /// At most two, each opens how ATHLE knows it.
    public var learned: [KnowledgeLine]
    /// The one thing closest to known.
    public var next: LearningItem?

    public init(month: String, title: String, counts: String? = nil, learned: [KnowledgeLine] = [], next: LearningItem? = nil) {
        self.month = month
        self.title = title
        self.counts = counts
        self.learned = learned
        self.next = next
    }

    /// The one fact for Home: the first line known, else a true "nearly there"; nil when there is neither.
    public var fact: String? { learned.first?.text ?? next?.nearly }
}

public enum TwinLetters {
    public static let firstWeekKey = "week1"
    /// Days since joining on which the first-week letter starts.
    public static let firstWeekDays = 7...21

    public struct WeekCounts: Equatable, Sendable {
        public var checkIns = 0
        public var workouts = 0
        public var practices = 0
        /// Games, races, matches: in the sport's own words.
        public var events = 0
        public init(checkIns: Int = 0, workouts: Int = 0, practices: Int = 0, events: Int = 0) {
            self.checkIns = checkIns
            self.workouts = workouts
            self.practices = practices
            self.events = events
        }

        public var isEmpty: Bool { checkIns + workouts + practices + events == 0 }

        /// Each part a whole phrase, so every language counts in its own way. Nothing at zero is named.
        public func text(event: String = "game", events eventsWord: String = "games") -> String? {
            var parts: [String] = []
            if checkIns > 0 { parts.append(checkIns == 1 ? tr("1 check-in") : counted(AppLanguage.t("%@ check-ins"), checkIns)) }
            if workouts > 0 { parts.append(workouts == 1 ? tr("1 workout") : counted(AppLanguage.t("%@ workouts"), workouts)) }
            if practices > 0 { parts.append(practices == 1 ? tr("1 practice") : counted(AppLanguage.t("%@ practices"), practices)) }
            if events > 0 { parts.append("\(events) " + NowCard.inside(events == 1 ? event : eventsWord)) }
            return parts.isEmpty ? nil : parts.joined(separator: " · ")
        }

        private func counted(_ phrase: String, _ n: Int) -> String { AppLanguage.fill(phrase, ["\(n)"]) }
    }

    /// Lines a letter may name: short facts about the athlete. Pain, flat days and the usual HRV have their own place.
    static func tellable(_ lines: [KnowledgeLine]) -> [KnowledgeLine] {
        lines.filter { !$0.safety && $0.inList && $0.id != "body.flat" }
    }

    /// The first week, from the first visit between day 7 and day 21; once seen it stays until it is closed.
    /// Nothing done in that week: no letter and no comment.
    public static func firstWeek(daysSinceJoining days: Int, seen: Bool, closed: Bool, counts: WeekCounts, event: String = "game",
                                 events: String = "games", lines: [KnowledgeLine], learning: [LearningItem]) -> TwinLetter? {
        guard !closed, days >= firstWeekDays.lowerBound, seen || days <= firstWeekDays.upperBound,
              let text = counts.text(event: event, events: events) else { return nil }
        return TwinLetter(month: firstWeekKey, title: AppLanguage.t("Your first week"), counts: text,
                          learned: Array(tellable(lines).prefix(2)), next: next(learning))
    }

    /// Last month, in the first ten days of this one: only when something was learned.
    public static func monthly(lines: [KnowledgeLine], firstSeen: [String: Date], learning: [LearningItem], closed: String?, now: Date,
                               calendar: Calendar = .current) -> TwinLetter? {
        guard calendar.component(.day, from: now) <= 10,
              let thisMonth = calendar.dateInterval(of: .month, for: now),
              let last = calendar.dateInterval(of: .month, for: thisMonth.start.addingTimeInterval(-1)) else { return nil }
        let parts = calendar.dateComponents([.year, .month], from: last.start)
        let key = String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
        guard closed != key else { return nil }
        let learned = tellable(lines).filter { line in firstSeen[line.id].map { $0 >= last.start && $0 < last.end } ?? false }
        guard !learned.isEmpty else { return nil }
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = AppLanguage.locale
        formatter.dateFormat = "LLLL"
        return TwinLetter(month: key, title: tr("New in \(formatter.string(from: last.start))"), learned: Array(learned.prefix(2)), next: next(learning))
    }

    /// The closest one with something counted; a pattern waiting for the next games has nothing to count down.
    static func next(_ learning: [LearningItem]) -> LearningItem? {
        TwinPage.stillLearning(learning.filter { !$0.checking && $0.have > 0 }, limit: 1).first
    }
}
