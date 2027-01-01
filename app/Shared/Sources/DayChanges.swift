import Foundation
import SwiftData

/// "Tell ATHLE once. See what changes. Try it before you decide." (Project 1).
/// One way in for what the athlete says about a day: `apply` writes it to the places the planner already reads (there is
/// no second store of facts), and `preview` runs the very same `apply` and the very same planner on a copy, so what is
/// shown before the tap is what happens after it. `confirm` keeps it, `undo` takes it back.
/// Pain, illness and pauses never pass through here: they hold whatever is tried, and nothing here lifts them.
@MainActor
enum DayChanges {
    /// Being sick, a pause, a head injury and pain that stops training keep their own pages: nothing about the day is tried
    /// out or kept here then, and the kept line hides (docs/project-one/ONE-DOOR.md). The same rule as `DayFacts.isHeld`.
    static var staysClosed: Bool {
        var facts = DayFacts(minute: 0)
        facts.status = DayFactsBuilder.status(DayStatusStore.status())
        facts.pain = DayFactsBuilder.pain()
        facts.illness = IllnessStore.answer()
        return facts.isHeld
    }

    // MARK: Try

    struct Preview: Equatable {
        var changes: [DayChange]
        /// What was kept earlier and goes for these.
        var instead: Record?
        var before: PlanSnapshot
        var after: PlanSnapshot
        var differences: [PlanDifference]
        /// Rules that shape the day before and after ("Match tomorrow").
        var stillCounts: [String]
        var today: Today

        var about: [Date] { Array(Set((changes + (instead?.changes ?? [])).map(\.day))).sorted() }
        var changesNothing: Bool { differences.isEmpty }
    }

    /// What today already is: a workout done or under way isn't planned again.
    enum Today: Equatable {
        case ahead, underWay, done
        /// Training is paused (head injury, pain rule, sick), in the safety rule's own words.
        case held(String)
    }

    /// Days a change can be about: today and the seven days the plan of record covers.
    static func covers(_ day: Date, calendar: Calendar = .current) -> Bool {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: .now), to: calendar.startOfDay(for: day)).day ?? -1
        return (0...7).contains(days)
    }

    /// Plans already worked out while the athlete taps back and forth, so an answer taken back is there at once. Emptied when
    /// anything the planner reads has moved; `confirm` never uses it.
    final class Tried {
        fileprivate var plans: [Set<String>: PlanSnapshot] = [:]
        func forget() { plans = [:] }
    }

    private static func plan(with changes: [DayChange], instead record: Record? = nil, tried: Tried?, athlete: Athlete,
                             catalogue: Catalogue) -> PlanSnapshot {
        let key = Set(changes.map { "\($0.id) \($0.what)" } + (record.map { ["-\($0.id)"] } ?? []))
        if let known = tried?.plans[key] { return known }
        let made = plan(with: changes, instead: record, athlete: athlete, catalogue: catalogue)
        tried?.plans[key] = made
        return made
    }

    /// What would change, worked out on a copy. Nothing is saved, whatever the athlete does next.
    /// `first` gets the new plan before it's known which answer did what: the plan is what the athlete waits for.
    /// Nil when the task was cancelled on the way (another answer was tapped).
    /// `record`: something kept earlier today that these changes replace ("I meant tomorrow", one answer taken back).
    static func look(_ changes: [DayChange], instead record: Record? = nil, on day: Date? = nil, tried: Tried? = nil, athlete: Athlete, catalogue: Catalogue,
                     first: ((Preview) -> Void)? = nil) async -> Preview? {
        let changes = latest(changes)
        let before = plan(with: [], tried: tried, athlete: athlete, catalogue: catalogue)
        await Task.yield()
        if Task.isCancelled { return nil }
        let after = plan(with: changes, instead: record, tried: tried, athlete: athlete, catalogue: catalogue)
        let about = Array(Set((changes + (record?.changes ?? [])).map(\.day)))
        let now = today(athlete)
        // A day that stays as it is (workout done or under way, training paused) has one line of its own. Practice being off
        // doesn't turn it into a "Rest day".
        let found = PlanComparison.differences(before, after, about: about)
            .filter { now == .ahead || $0.kind != .otherDay || !Calendar.current.isDateInToday($0.day) }
        let event = AcademyContent.family(forSport: athlete.activeSport?.sportSlug).tokens["Event"] ?? "Game"
        var shown = Preview(changes: changes, instead: record, before: before, after: after, differences: found,
                            stillCounts: PlanComparison.stillCounts(before, after, about: day.map { [$0] } ?? about, event: event, pain: openPain),
                            today: now)
        first?(shown)
        var without: [PlanSnapshot] = []
        // Which of several things did it: the plan again without each one. Not needed when nothing moved.
        // One change alone is its own answer, unless something kept earlier is taken back with it.
        if changes.count > 1 || (record != nil && !changes.isEmpty), !found.isEmpty {
            for index in changes.indices {
                await Task.yield()
                if Task.isCancelled { return nil }
                var others = changes
                others.remove(at: index)
                without.append(plan(with: others, instead: record, tried: tried, athlete: athlete, catalogue: catalogue))
            }
        }
        shown.differences = PlanComparison.explain(found, in: after, changes: changes, without: without, replaces: record != nil)
        return shown
    }

    static func preview(_ changes: [DayChange], instead record: Record? = nil, athlete: Athlete, catalogue: Catalogue) async -> Preview {
        // Its own task: worked out to the end even when the page around it goes away.
        let whole = Task { @MainActor in await look(changes, instead: record, athlete: athlete, catalogue: catalogue) }
        return await whole.value ?? Preview(changes: changes, instead: record, before: PlanSnapshot(days: []), after: PlanSnapshot(days: []),
                                            differences: [], stillCounts: [], today: .ahead)
    }

    /// "Pain: Knee", as long as the athlete hasn't said it's gone.
    private static var openPain: String? {
        let areas = TodaysPain.areas().map { AppLanguage.t($0.title) }.sorted().joined(separator: ", ")
        return areas.isEmpty ? nil : tr("Pain: \(areas)")
    }

    /// The last thing said of each kind for a day.
    static func latest(_ changes: [DayChange]) -> [DayChange] {
        var out: [DayChange] = []
        for change in changes {
            out.removeAll { $0.id == change.id }
            out.append(change)
        }
        return out
    }

    /// One more answer next to those already said. "Can't train" says it all for its day; every other answer means there is
    /// something to plan. Practice and competitions are facts of their own and stay beside both.
    static func adding(_ change: DayChange, to said: [DayChange]) -> [DayChange] {
        func isFact(_ what: DayChange.What) -> Bool { if case .practice = what { true } else { what.isGame } }
        return said.filter { other in
            if other.id == change.id { return false }
            guard other.day == change.day, !isFact(other.what) else { return true }
            return change.what != .cantTrain && (other.what != .cantTrain || isFact(change.what))
        } + [change]
    }

    /// The plan with `changes`, on a copy of the day's answers.
    private static func plan(with changes: [DayChange], instead record: Record? = nil, athlete: Athlete, catalogue: Catalogue) -> PlanSnapshot {
        DaySandbox.run {
            if let record { putBack(record, athlete: athlete) }
            for change in changes { apply(change, athlete: athlete) }
            return snapshot(PlanStore.work(out: athlete, catalogue: catalogue), athlete: athlete, catalogue: catalogue)
        }
    }

    static func snapshot(_ plan: PlanStore.Plan, athlete: Athlete, catalogue: Catalogue) -> PlanSnapshot {
        let training = today(athlete)
        return PlanSnapshot(days: plan.days.map { day in
            // A workout done or under way is no longer a plan: what's said now can't change it.
            let over = Calendar.current.isDateInToday(day.date) && (training == .done || training == .underWay)
            // A game that is only tried has an id of its own until it is kept: never a difference in the plan.
            let items = day.items.map { item in
                var item = item
                item.gameID = nil
                return item
            }
            return .init(date: day.date, items: items,
                         workout: over ? nil : plan.sessions[DayKey.of(day.date)].map { .init($0, catalogue: catalogue) })
        })
    }

    private static func today(_ athlete: Athlete) -> Today {
        if let hold = TodayEngine.trainingHold() { return .held(hold.explanation) }
        if TodayEngine.workoutDone(athlete) { return .done }
        if athlete.sessions.contains(where: { $0.endedAt == nil && !$0.sets.isEmpty && Calendar.current.isDateInToday($0.startedAt) }) { return .underWay }
        return .ahead
    }

    /// Today's workout is done or under way: what is said now can't change it any more.
    static func todayIsOver(_ athlete: Athlete) -> Bool { [.done, .underWay].contains(today(athlete)) }

    // MARK: Keep

    enum Outcome: Equatable {
        case kept
        /// Something moved while the athlete was looking (a calendar, a check-in, midnight): nothing was saved, look again.
        case stale(Preview)
    }

    /// Keeps the changes, but only when they still do what was shown.
    static func confirm(_ shown: Preview, athlete: Athlete, catalogue: Catalogue) async -> Outcome {
        // Checked and saved in one go: nothing else can slip in between.
        guard plan(with: [], athlete: athlete, catalogue: catalogue) == shown.before,
              plan(with: shown.changes, instead: shown.instead, athlete: athlete, catalogue: catalogue) == shown.after, today(athlete) == shown.today else {
            return .stale(await preview(shown.changes, instead: shown.instead, athlete: athlete, catalogue: catalogue))
        }
        let wasBusy = BusyDays.contains(.now)
        // What it replaces goes first, by the same way "Undo" takes it.
        if let record = shown.instead { takeBack(record, athlete: athlete) }
        if !shown.changes.isEmpty {
            // A corrected change is measured against the plan without it, not against its first version.
            keep(shown.changes, athlete: athlete, minutesBefore: shown.instead.map(\.minutesBefore) ?? shown.before.day(.now)?.workout?.minutes,
                 minutesAfter: shown.after.day(.now)?.workout?.minutes)
        }
        if let record = shown.instead { forgetReminders(record) }
        PlanStore.shared.rebuild(for: athlete, announce: false)
        // Where today's workout went, for the card ("Moved to Thursday: Legs.").
        if BusyDays.contains(.now) {
            if !wasBusy {
                MovedWorkoutStore.save(ChangeToday.moved(before: shown.before.days.filter { $0.workout != nil }.map(\.date),
                                                         after: shown.after.days.compactMap { day in day.workout.map { (date: day.date, title: $0.title) } }, today: .now))
            }
        } else if wasBusy {
            MovedWorkoutStore.save(nil)
        }
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        return .kept
    }

    /// Saves the changes and how to take them back.
    static func keep(_ changes: [DayChange], athlete: Athlete? = nil, minutesBefore: Int? = nil, minutesAfter: Int? = nil) {
        let changes = latest(changes)
        let keys = Set(changes.map { DayKey.of($0.day) }).sorted()
        let before = keys.map(DayState.now), events = AthleteContextStore.all
        let games = athlete.map { state(of: $0, on: keys) }
        for change in changes { apply(change, athlete: athlete) }
        let known = Set(events.map(\.id)), open = Set(events.filter { $0.status == .open }.map(\.id))
        let all = AthleteContextStore.all, added = all.filter { !known.contains($0.id) && $0.status != .superseded }
        var records = Self.records
        records.append(Record(day: DayKey.of(.now), changes: changes, before: before, after: keys.map(DayState.now),
                              // A part another of these answers cut again (two days inside a longer note) is already gone.
                              added: added.map(\.id), addedTimes: added.filter { $0.kind == .time }.map(\.id),
                              replaced: all.filter { open.contains($0.id) && $0.status == .superseded }.map(\.id),
                              gamesBefore: games, gamesAfter: athlete.map { state(of: $0, on: keys) },
                              minutesBefore: minutesBefore, minutesAfter: minutesAfter))
        Self.records = records
    }

    /// Writes one change to the stores the planner reads: the only place that does, tried out or for real.
    static func apply(_ change: DayChange, athlete: Athlete? = nil, calendar: Calendar = .current) {
        let day = calendar.startOfDay(for: change.day)
        switch change.what {
        case .practice(let on):
            let key = DayKey.of(day, calendar: calendar)
            PracticeOverride.set(on, on: key)
            // Practice after all is the later word on "Didn't go". On the day's own store, so trying it out saves nothing.
            if on { EveningPractice.setSkipped(false, on: key, .day) }
            DayChoiceStore.told(day, practice: on)
        case .minutes(let minutes):
            // Time to train is the later word on "can't train" and on a rest day chosen in the check-in.
            if BusyDays.contains(day, calendar: calendar) { BusyDays.toggle(day, calendar: calendar) }
            if DayChoiceStore.answer(on: day, calendar: calendar)?.choices.contains(.rest) == true { DayChoiceStore.forget(on: day, calendar: calendar) }
            told(AthleteContextEvent(createdAt: change.saidAt, from: day, until: day, kind: .time, source: .tellATHLE,
                                     reported: [change.title], minutes: minutes), calendar: calendar)
        case .noGym:
            NoGymDays.add(from: day, days: 1, calendar: calendar)
            // Equipment told earlier ("only dumbbells until Sunday") would win over a day without a gym: today, it's nothing.
            if AthleteContextStore.signals(on: day).equipment != nil { equipment(["none"], change, day: day, calendar: calendar) }
        case .equipment(let tags):
            equipment(tags, change, day: day, calendar: calendar)
        case .cantTrain:
            if !BusyDays.contains(day, calendar: calendar) { BusyDays.toggle(day, calendar: calendar) }
        case .focus(let focus):
            GymChoiceStore.tell(focus, on: day, calendar: calendar)
        case .game(let game):
            guard let athlete else { return }
            DayChoiceStore.told(day, game: true)
            PlannedGame.add(game, for: athlete, calendar: calendar)
        case .noGame(_, let id):
            guard let athlete else { return }
            // Another one that day stays, and the day stays a game day.
            let others = PlannedGame.of(athlete).contains { calendar.isDate($0.date, inSameDayAs: day) && id != nil && $0.id != id }
            if !others { DayChoiceStore.gameRemoved(on: day, calendar: calendar) }
            PlannedGame.remove(on: day, id: id, for: athlete, calendar: calendar)
        }
    }

    /// The competitions of those days, for the undo.
    private static func state(of athlete: Athlete, on keys: [String]) -> [GameState] {
        athlete.competitions.filter { keys.contains(DayKey.of($0.date)) }.map(GameState.init).sorted { $0.id < $1.id }
    }

    private static func equipment(_ tags: [String], _ change: DayChange, day: Date, calendar: Calendar) {
        told(AthleteContextEvent(createdAt: change.saidAt, from: day, until: day, kind: .equipment, source: .tellATHLE,
                                 reported: [change.title], equipment: tags), calendar: calendar)
    }

    /// One day said differently inside a longer span ("only dumbbells until Sunday", today nothing at all): the span goes on
    /// before and after that day instead of being forgotten.
    private static func told(_ event: AthleteContextEvent, calendar: Calendar) {
        let day = event.from
        // Notes are kept at noon: read in another time zone they stay on the day they were said about.
        func noon(_ date: Date) -> Date { calendar.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date }
        var event = event
        event.from = noon(day)
        event.until = event.until.map(noon)
        let spans = AthleteContextStore.all.filter { $0.status == .open && $0.kind == event.kind && $0.covers(day, calendar: calendar) }
        AthleteContextStore.add(event)
        var rest: [AthleteContextEvent] = []
        for span in spans {
            if let last = calendar.date(byAdding: .day, value: -1, to: day), calendar.startOfDay(for: span.from) <= last {
                var early = span
                early.id = UUID()
                early.until = noon(last)
                rest.append(early)
            }
            if let next = calendar.date(byAdding: .day, value: 1, to: day), span.until.map({ next <= calendar.startOfDay(for: $0) }) ?? true {
                var later = span
                later.id = UUID()
                later.from = noon(next)
                rest.append(later)
            }
        }
        if !rest.isEmpty { AthleteContextStore.all += rest }
    }

    // MARK: Take back

    /// The day of a `DayKey`, at noon so no time zone or clock change moves it.
    private static func date(_ key: String) -> Date {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return .now }
        return Calendar.current.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12)) ?? .now
    }

    /// What a day's answers were, for the undo.
    struct DayState: Codable, Equatable {
        var day: String
        var practice: Bool?
        var answer: String?
        var noGym: Bool
        var busy: Bool
        /// The evening said "Didn't go" (nil: no).
        var skipped: Bool?
        /// What the gym trains that day, as stored (nil: left to ATHLE, or kept before this was noted).
        var gym: String?

        @MainActor static func now(_ day: String) -> DayState {
            let date = DayChanges.date(day)
            return DayState(day: day, practice: PracticeOverride.hasPractice(on: day), answer: DayChoiceStore.answer(on: date)?.encoded,
                            noGym: NoGymDays.contains(date), busy: BusyDays.contains(date),
                            skipped: EveningPractice.skipped(on: day, .day) ? true : nil, gym: GymChoiceStore.kept(on: date))
        }
    }

    /// One confirmed set of changes. Stays on this phone (the answers themselves are backed up where they always were).
    struct Record: Codable, Equatable, Identifiable {
        var id = UUID()
        /// The day it was confirmed: it can be taken back until that day ends.
        var day: String
        var changes: [DayChange]
        var before: [DayState]
        var after: [DayState]
        /// Time and equipment notes it added, and the earlier ones they replaced.
        var added: [UUID]
        /// Those of `added` that are about time: time and equipment are taken back each on its own (nil: kept before this was noted).
        var addedTimes: [UUID]?
        var replaced: [UUID]
        /// The competitions of those days before and after (nil: kept before games could be changed here).
        var gamesBefore: [GameState]?
        var gamesAfter: [GameState]?
        /// How long today's workout was without these changes, and with them (nil: no workout, or kept before this was noted).
        var minutesBefore: Int?
        var minutesAfter: Int?
    }

    /// One competition as it was: enough to bring it back exactly, results included (they are kept by its id).
    struct GameState: Codable, Equatable {
        var id: String, sport: String, date: Date, kind: String, isHome: Bool, notes: String?
        /// A game from a connected calendar the athlete had taken out or changed.
        var hidden: Bool, edited: Bool

        @MainActor init(_ game: Competition) {
            id = game.id; sport = game.sportSlug; date = game.date; kind = game.kind.rawValue; isHome = game.isHome; notes = game.notes
            hidden = ScheduleStore.hiddenGameIDs.contains(game.id)
            edited = ScheduleStore.editedGameIDs.contains(game.id)
        }
    }

    static let key = "day.changes.v1"
    private(set) static var records: [Record] {
        get {
            (UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode([Record].self, from: $0) } ?? [])
                .filter { $0.day == DayKey.of(.now) }
        }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(Array(newValue.suffix(10))), forKey: key) }
    }

    /// The last thing confirmed today, while it can be taken back, with only the answers that still count.
    static var last: Record? {
        for record in records.reversed() { if let left = current(record) { return left } }
        return nil
    }

    /// What a later answer joins. Never a change with a competition in it: saving that again would write over what the athlete
    /// did with the competition since.
    static var toJoin: Record? { last.flatMap { $0.changes.contains(where: \.what.isGame) ? nil : $0 } }

    /// `record` without what the athlete said differently since, wherever they said it: read from the answers themselves, so no
    /// page has to report it here. Nil when nothing of it is left.
    private static func current(_ record: Record) -> Record? {
        let left = record.changes.filter { holds($0, in: record) }
        guard left.count < record.changes.count else { return record }
        var now = record
        now.changes = left
        // How long the workout was is only known for all of it together.
        now.minutesBefore = nil
        now.minutesAfter = nil
        return left.isEmpty ? nil : now
    }

    private static func holds(_ change: DayChange, in record: Record) -> Bool {
        func told(_ matches: (AthleteContextEvent) -> Bool) -> Bool {
            AthleteContextStore.all.contains { $0.status == .open && record.added.contains($0.id) && $0.covers(change.day, calendar: .current) && matches($0) }
        }
        return switch change.what {
        case .practice(let on): PracticeOverride.hasPractice(on: DayKey.of(change.day)) == on
        case .minutes(let minutes): told { $0.kind == .time && $0.minutes == minutes }
        case .noGym: NoGymDays.contains(change.day)
        case .equipment(let tags): told { $0.kind == .equipment && $0.equipment == tags }
        case .cantTrain: BusyDays.contains(change.day)
        case .focus(let focus): GymChoiceStore.choice(on: change.day)?.focus == focus
        // Competitions belong to the athlete, not to a day's answers: the undo itself sees whether they changed.
        case .game, .noGame: true
        }
    }

    /// "Practice is off · 25 minutes · No gym", with the day when it isn't today.
    static func facts(_ changes: [DayChange], calendar: Calendar = .current) -> String {
        Array(Set(changes.map(\.day))).sorted().map { date in
            let words = changes.filter { $0.day == date }.map(\.title).joined(separator: " · ")
            return calendar.isDateInToday(date) ? words : dayName(date, calendar: calendar) + ": " + words
        }
        .joined(separator: "\n")
    }

    /// The kept change and what it did to today: "20 minutes · was 46 min". A few minutes either way are within the estimate and stay out.
    static func facts(_ record: Record, calendar: Calendar = .current) -> String {
        let words = facts(record.changes, calendar: calendar)
        guard let before = record.minutesBefore, let after = record.minutesAfter, abs(before - after) >= 5,
              record.changes.allSatisfy({ calendar.isDateInToday($0.day) }) else { return words }
        return words + " · " + tr("was \(before) min")
    }

    static func dayName(_ date: Date, calendar: Calendar = .current) -> String {
        calendar.isDateInToday(date) ? tr("Today") : calendar.isDateInTomorrow(date) ? tr("Tomorrow") : date.formatted(.dateTime.weekday(.wide))
    }

    /// Takes the last confirmed changes back. Whatever the athlete changed again since stays as they last said it.
    /// Returns false when something was left alone for that reason.
    @discardableResult
    static func undo(_ record: Record, athlete: Athlete) -> Bool {
        let whole = takeBack(record, athlete: athlete)
        forgetReminders(record)
        if !BusyDays.contains(.now) { MovedWorkoutStore.save(nil) }
        PlanStore.shared.rebuild(for: athlete, announce: false)
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        return whole
    }

    /// The days without a gym this record told and that have one again: their reminders go too.
    static func daysWithGymAgain(_ record: Record) -> [Date] {
        record.changes.filter { $0.what == .noGym && !NoGymDays.contains($0.day) && DayStatusStore.status(on: $0.day).trainsAsPlanned }.map(\.day)
    }

    /// Takes the reminders of those days off the phone. The unit tests run without an app and so without a notification
    /// centre: they listen here instead.
    static var cancelReminders: ([Date]) -> Void = { days in
        #if canImport(UserNotifications)
        AwayReminders.cancel(days: days)
        #endif
    }

    private static func forgetReminders(_ record: Record) {
        let days = daysWithGymAgain(record)
        if !days.isEmpty { cancelReminders(days) }
    }

    @discardableResult
    static func takeBack(_ record: Record, athlete: Athlete? = nil) -> Bool {
        let whole = putBack(record, athlete: athlete)
        records = records.filter { $0.id != record.id }
        return whole
    }

    /// The day's answers as they were before `record`, on the copy or for real.
    @discardableResult
    private static func putBack(_ record: Record, athlete: Athlete?) -> Bool {
        var whole = true
        for (old, new) in zip(record.before, record.after) {
            let now = DayState.now(old.day)
            let date = date(old.day)
            if old.practice != new.practice { if now.practice == new.practice { PracticeOverride.set(old.practice, on: old.day) } else { whole = false } }
            if old.answer != new.answer { if now.answer == new.answer { DayChoiceStore.restore(old.answer, forDay: old.day) } else { whole = false } }
            if old.noGym != new.noGym { if now.noGym == new.noGym { NoGymDays.remove(date) } else { whole = false } }
            if old.skipped != new.skipped { if now.skipped == new.skipped { EveningPractice.setSkipped(old.skipped == true, on: old.day, .day) } else { whole = false } }
            if old.gym != new.gym { if now.gym == new.gym { GymChoiceStore.kept = old.gym } else { whole = false } }
            if old.busy != new.busy { if now.busy == new.busy { BusyDays.toggle(date) } }
        }
        // Time and equipment each on its own: a time said again since doesn't keep "No gym" from being taken back.
        let times = Set(record.addedTimes ?? [])
        for added in [record.added.filter(times.contains), record.added.filter { !times.contains($0) }] where !added.isEmpty {
            let events = AthleteContextStore.all, aboutTime = times.contains(added[0])
            let replaced = record.addedTimes == nil ? record.replaced
                : record.replaced.filter { id in events.contains { $0.id == id && ($0.kind == .time) == aboutTime } }
            if let back = AthleteContext.takingBack(added: added, replaced: replaced, in: events) {
                AthleteContextStore.all = back
            } else {
                whole = false
            }
        }
        if let old = record.gamesBefore, let new = record.gamesAfter, old != new {
            if let athlete { whole = PlannedGame.restore(old, instead: new, for: athlete) && whole } else { whole = false }
        }
        return whole
    }
}
