import Foundation

// What the Workout tab and "See exercises" say (#40, canon 3.2). It decides no training: the workout is
// `TodayEngine.todaysPick`, the card is `NowCard`. Foundation only (harness: `WorkoutPageTests`).

public extension NowCard {
    /// Home's questions about the morning, practice, a game and the evening aren't asked twice.
    private static let onlyOnHome: Set<State> = [.night, .checkIn, .practiceOver, .gameOver, .evening]

    /// The same card, decision and words as Home, with the training in place of Home's questions. After 21:00 a workout that
    /// is still open stays until midnight: whoever opens this tab wants to train.
    static func forWorkoutTab(_ facts: DayFacts) -> NowCard {
        var f = facts
        f.minute = max(f.minute, nightEnd)
        var late = f
        late.minute = min(late.minute, workoutEnd - 1)
        for state in State.allCases where !onlyOnHome.contains(state) {
            if let card = card(state, state == .workout || state == .coachWorkout ? late : f) { return card }
        }
        return card(.restDay, f) ?? decide(f)
    }
}

/// One day of the week as the strip shows it.
public struct WeekStripDay: Equatable, Sendable, Identifiable {
    public var date: Date
    /// At most two, one above the other; the rest is on the day's own page.
    public var marks: [TrainingCalendar.Item]
    public var isToday: Bool
    /// Before the athlete joined: only the date, nothing to open, never "Nothing logged" (F312).
    public var beforeJoining: Bool
    /// For VoiceOver: "Upper body, About 20 min. Team practice, 4:00 PM", in the athlete's language.
    public var spoken: String

    public var id: Date { date }

    /// The seven days of the week `now` is in, from the phone's own first weekday (B095).
    public static func week(now: Date, joined: Date, calendar: Calendar, items: (Date) -> [TrainingCalendar.Item]) -> [WeekStripDay] {
        let start = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? calendar.startOfDay(for: now)
        let first = calendar.startOfDay(for: joined)
        return (0..<7).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            let own = items(day)
            // A workout from the watch can be older than the account: what happened is shown.
            let before = day < first && !own.contains { $0.state == .done }
            return WeekStripDay(date: day, marks: before ? [] : Array(TrainingCalendar.marks(own).prefix(2)),
                                isToday: calendar.isDate(day, inSameDayAs: now), beforeJoining: before,
                                spoken: before ? "" : words(own))
        }
    }

    /// A day's things in words: each name and detail is looked up on its own, a joined line never is.
    public static func words(_ items: [TrainingCalendar.Item]) -> String {
        guard !items.isEmpty else { return AppLanguage.t("Rest day") }
        return items.map { item in
            AppLanguage.t(item.title) + (item.detail.map { ", " + AppLanguage.t($0) } ?? "")
        }.joined(separator: ". ")
    }

    /// The next planned thing after today; nil: nothing planned, so no line.
    public static func next(_ days: [PlannedDay], after now: Date, calendar: Calendar) -> (date: Date, title: String)? {
        let today = calendar.startOfDay(for: now)
        for day in days.sorted(by: { $0.date < $1.date }) where calendar.startOfDay(for: day.date) > today {
            guard let main = day.main, main.kind != .off, main.state == .planned else { continue }
            return (day.date, main.title)
        }
        return nil
    }
}

/// The preview's own lines, whole sentences.
public enum PreviewWords {
    /// "3 sets of 8". Nil for a dose that needs the phone's units (distance): the page formats that one.
    public static func dose(_ dose: Dose) -> String? {
        let side = dose.perSide == true
        switch dose.kind {
        case "reps":
            guard let reps = dose.reps else { return nil }
            if dose.sets == 1 { return side ? tr("1 set of \(reps) each side") : tr("1 set of \(reps)") }
            return side ? tr("\(dose.sets) sets of \(reps) each side") : tr("\(dose.sets) sets of \(reps)")
        case "time":
            guard let seconds = dose.seconds else { return nil }
            if seconds >= 60, seconds % 60 == 0 {
                let minutes = seconds / 60
                if dose.sets == 1 { return side ? tr("\(minutes) min each side") : tr("\(minutes) min") }
                return side ? tr("\(dose.sets) sets of \(minutes) min each side") : tr("\(dose.sets) sets of \(minutes) min")
            }
            if dose.sets == 1 { return side ? tr("\(seconds) s each side") : tr("\(seconds) s") }
            return side ? tr("\(dose.sets) sets of \(seconds) s each side") : tr("\(dose.sets) sets of \(seconds) s")
        default:
            return nil
        }
    }

    /// "3 sets of 8: do it 8 times, rest, 3 times in all.", with the numbers of the first exercise that has sets and reps.
    public static func setsSentence(_ items: [GeneratedPlannedItem]) -> String? {
        guard let dose = items.first(where: { ($0.block ?? .primaryStrength).part == .workout && $0.dose.kind == "reps" && $0.dose.sets > 1 && ($0.dose.reps ?? 0) > 1 })?.dose,
              let reps = dose.reps else { return nil }
        return tr("\(dose.sets) sets of \(reps): do it \(reps) times, rest, \(dose.sets) times in all.")
    }

    /// "30 min · 5 exercises": the middle part only, on every screen.
    public static func size(minutes: Int, items: [GeneratedPlannedItem]) -> String {
        let count = SessionPart.exercises(items)
        return count == 0 ? tr("\(minutes) min") : count == 1 ? tr("\(minutes) min · 1 exercise") : tr("\(minutes) min · \(count) exercises")
    }

    public static func count(_ exercises: Int) -> String { exercises == 1 ? tr("1 exercise") : tr("\(exercises) exercises") }

    /// Everything a workout needs, each once, the first exercise's first.
    public static func needs(_ equipment: [[String]], names: [String: String]) -> [String] {
        var seen = Set<String>()
        return equipment.flatMap { $0 }.compactMap { names[$0] }.filter { seen.insert($0).inserted }
    }
}

/// What the full version of an easier workout changes (N076). When sets and minutes are the same there is nothing to switch.
public struct FullVersion: Equatable, Sendable {
    public var lines: [String]

    public static func compare(easier: GeneratedSession, full: GeneratedSession) -> FullVersion? {
        func work(_ session: GeneratedSession) -> [GeneratedPlannedItem] { session.items.filter { ($0.block ?? .primaryStrength).part == .workout } }
        let now = work(easier), more = work(full)
        let nowSets = now.reduce(0) { $0 + $1.dose.sets }, moreSets = more.reduce(0) { $0 + $1.dose.sets }
        guard nowSets != moreSets || easier.estimatedMinutes != full.estimatedMinutes else { return nil }
        var lines: [String] = []
        if easier.estimatedMinutes != full.estimatedMinutes {
            lines.append(tr("\(full.estimatedMinutes) min instead of \(easier.estimatedMinutes)."))
        }
        if nowSets != moreSets { lines.append(tr("\(moreSets) sets in all instead of \(nowSets).")) }
        if let before = now.first(where: { $0.effort != nil })?.effort, let after = more.first(where: { $0.effort != nil })?.effort, before != after {
            lines.append(AppLanguage.t(after))
        }
        return FullVersion(lines: lines)
    }
}

/// An edit in the preview: it counts for today, keeps the workout's parts and says in one line what changed (F088, B092).
public enum SessionEdit {
    public enum Change: Equatable, Sendable {
        case swapped(from: String, to: String), added(String), removed(String), dose(String), moved
    }

    /// The workout with the athlete's changes. `original` is the editable copy the editor opened with: its ids tell a swap from
    /// a removal, so the new exercise keeps its place and part.
    public static func apply(_ edited: CustomWorkout, original: CustomWorkout, to session: GeneratedSession, catalogue: Catalogue) -> GeneratedSession {
        let base = session.items.sorted { $0.order < $1.order }
        var byID: [UUID: GeneratedPlannedItem] = [:]
        for (item, planned) in zip(original.items, base) { byID[item.id] = planned }
        var items: [GeneratedPlannedItem] = []
        var ending: [GeneratedPlannedItem] = []
        for item in edited.items {
            var planned: GeneratedPlannedItem
            if let old = byID[item.id], old.itemSlug == item.itemSlug {
                planned = GeneratedPlannedItem(itemSlug: old.itemSlug, order: 0, dose: item.dose, restSec: item.restSec, rationale: old.rationale, quality: old.quality)
                planned.block = old.block
                planned.effort = old.effort
                planned.origin = old.origin
                planned.rampSets = old.rampSets
                planned.mainLift = old.mainLift
            } else {
                let old = byID[item.id]
                planned = GeneratedPlannedItem(itemSlug: item.itemSlug, order: 0, dose: item.dose, restSec: item.restSec, rationale: "",
                                               quality: catalogue.item(item.itemSlug)?.qualities.max { ($0.value, $1.key) < ($1.value, $0.key) }?.key ?? "")
                planned.block = old?.block ?? .accessory
                planned.effort = old?.effort
                planned.origin = old == nil ? .athleteAdded : .athleteSwap
            }
            // Something added at the very end is training, not cool-down: it goes before it.
            if planned.block == .cooldown { ending.append(planned) } else { items.append(planned) }
        }
        items += ending
        let numbered = items.enumerated().map { index, item in
            var next = GeneratedPlannedItem(itemSlug: item.itemSlug, order: index, dose: item.dose, restSec: item.restSec, rationale: item.rationale, quality: item.quality)
            next.block = item.block
            next.effort = item.effort
            next.origin = item.origin
            next.rampSets = item.rampSets
            next.mainLift = item.mainLift
            return next
        }
        // Without the engine's decision the gate checks it as the athlete's own workout: age, coach, pain and easing back.
        var out = GeneratedSession(date: session.date, title: session.title, focusQualities: session.focusQualities,
                                   estimatedMinutes: max(1, session.estimatedMinutes + edited.estimatedMinutes - original.estimatedMinutes),
                                   items: numbered, slot: session.slot)
        out.explanation = session.explanation
        return out
    }

    public static func changes(from original: CustomWorkout, to edited: CustomWorkout) -> [Change] {
        let before = Dictionary(original.items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let after = Set(edited.items.map(\.id))
        var out: [Change] = edited.items.compactMap { item in
            guard let old = before[item.id] else { return .added(item.itemSlug) }
            if old.itemSlug != item.itemSlug { return .swapped(from: old.itemSlug, to: item.itemSlug) }
            return old.dose != item.dose || old.restSec != item.restSec ? .dose(item.itemSlug) : nil
        }
        out += original.items.filter { !after.contains($0.id) }.map { .removed($0.itemSlug) }
        if out.isEmpty, original.items.map(\.id) != edited.items.map(\.id) { out = [.moved] }
        return out
    }

    /// "Dumbbell Row → Band Row. Just for today."
    public static func line(_ changes: [Change], name: (String) -> String) -> String? {
        guard let first = changes.first else { return nil }
        guard changes.count == 1 else { return tr("\(changes.count) changes. Just for today.") }
        switch first {
        case .swapped(let from, let to): return tr("\(name(from)) → \(name(to)). Just for today.")
        case .added(let slug): return tr("\(name(slug)) added. Just for today.")
        case .removed(let slug): return tr("\(name(slug)) left out. Just for today.")
        case .dose(let slug): return tr("\(name(slug)) changed. Just for today.")
        case .moved: return tr("New order. Just for today.")
        }
    }
}

/// Which rows "Train something else" has. Head injury, sick, strong or chest pain: none. The first days back after being sick:
/// easy movement only.
public enum OtherTraining: String, CaseIterable, Sendable, Identifiable {
    case gym, afterPractice, stretching, noEquipment, skillPlans, own
    public var id: String { rawValue }

    public static func rows(held: Bool, gentleOnly: Bool) -> [OtherTraining] {
        held ? [] : gentleOnly ? [.stretching] : allCases
    }

    /// The one line above the rows, only when it is true.
    public static func line(pain: Bool, trained: Bool) -> String? {
        if pain { return "All of these leave out what hurts." }
        return trained ? "You already trained today. Something easy is enough." : nil
    }
}
