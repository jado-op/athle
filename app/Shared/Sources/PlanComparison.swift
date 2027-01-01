import Foundation

/// One thing the athlete says about a day ("practice is off", "I have 25 minutes", "no gym"): the same words whether it was
/// typed in Tell ATHLE or tapped. It carries where it came from, when it was said and the day it is about, so a screen can
/// tell what the athlete stated from what ATHLE assumes. It never says anything about pain, illness or a pause: those keep
/// their own safety way.
public struct DayChange: Codable, Equatable, Sendable, Identifiable {
    public enum What: Codable, Equatable, Hashable, Sendable {
        case practice(on: Bool)
        case minutes(Int)
        case noGym
        /// Only this equipment (`equipmentLevelByTag` keys).
        case equipment([String])
        case cantTrain
        /// What today's workout trains instead ("no legs today"): the same pick as on the gym page, for today only.
        case focus(GymFocus)
        /// A competition that day.
        case game(Game)
        /// The competition that day is off. The word is the sport's own ("Match").
        /// With the competition's id when one of several is meant.
        case noGame(String, id: String? = nil)

        /// A game is about the calendar; the other answers are about the time and place to train.
        public var isGame: Bool {
            switch self {
            case .game, .noGame: true
            default: false
            }
        }
    }
    /// A competition the athlete told: added on that day, or the one already there gets the time and the note.
    public struct Game: Codable, Equatable, Hashable, Sendable {
        /// `CompetitionKind` raw value.
        public var kind: String
        /// "Match", "Race", "Tournament": as the sport says it.
        public var word: String
        /// With the start time when it was said.
        public var at: Date
        public var hasTime: Bool
        public var note: String?
        /// The competition that moves here: it stays the same one, home or away and in the athlete's own words.
        public var moved: Moved?
        public struct Moved: Codable, Equatable, Hashable, Sendable {
            public var id: String
            public var isHome: Bool
            public var sport: String?
            public init(id: String, isHome: Bool, sport: String? = nil) { self.id = id; self.isHome = isHome; self.sport = sport }
        }
        public init(kind: String, word: String, at: Date, hasTime: Bool, note: String? = nil, moved: Moved? = nil) {
            self.kind = kind; self.word = word; self.at = at; self.hasTime = hasTime; self.note = note; self.moved = moved
        }
    }
    public enum Source: String, Codable, Sendable { case tapped, tellATHLE }

    public var what: What
    /// Start of the day it is about.
    public var day: Date
    public var source: Source
    public var saidAt: Date

    public init(_ what: What, day: Date, source: Source = .tapped, saidAt: Date = .now, calendar: Calendar = .current) {
        self.what = what
        self.day = calendar.startOfDay(for: day)
        self.source = source
        self.saidAt = saidAt
    }

    /// One answer per kind and day: a later one replaces it.
    public var id: String {
        let kind = switch what {
        case .practice: "practice"
        case .minutes: "minutes"
        case .noGym, .equipment: "equipment"
        case .cantTrain: "cantTrain"
        case .focus: "focus"
        case .game, .noGame: "game"
        }
        return "\(kind)-\(day.timeIntervalSince1970)"
    }

    /// The short fact: "Practice is off", "25 minutes".
    public var title: String {
        switch what {
        case .practice(let on): on ? tr("There is practice") : tr("Practice is off")
        case .minutes(let minutes): tr("\(minutes) minutes")
        case .noGym: tr("No gym")
        case .equipment(let tags): tr("Only \(PlanExplanation.list(Self.names(of: tags)))")
        case .cantTrain: tr("Day off")
        case .focus(let focus): AppLanguage.t(focus.title)
        case .game(let game):
            game.hasTime ? tr("\(AppLanguage.t(game.word)) at \(game.at.formatted(date: .omitted, time: .shortened))") : AppLanguage.t(game.word)
        case .noGame(let word, _): tr("\(AppLanguage.t(word)) is off")
        }
    }

    /// Equipment as an athlete says it: "dumbbells", "a bench".
    public static func names(of tags: [String]) -> [String] {
        let names: [String: String] = ["dumbbell": "dumbbells", "barbell": "a barbell", "bench": "a bench", "cable-machine": "cables",
                                       "band": "bands", "kettlebell": "kettlebells", "pull-up-bar": "a pull-up bar", "box": "a box",
                                       "med-ball": "a med ball", "lat-pulldown": "machines"]
        var out: [String] = []
        for tag in tags { if let name = names[tag], !out.contains(name) { out.append(name) } }
        return out.isEmpty ? ["bodyweight"] : out
    }

    /// "Because practice is off."
    public var because: String {
        switch what {
        case .practice(let on): on ? tr("Because there is practice.") : tr("Because practice is off.")
        case .minutes(let minutes): tr("Because you have \(minutes) minutes.")
        case .noGym: tr("Because you have no gym.")
        case .equipment: tr("Because of the equipment you have.")
        case .cantTrain: tr("Because it is a day off.")
        case .focus(let focus): tr("Your choice: \(AppLanguage.t(focus.title)).")
        case .game(let game): tr("Because of the new day: \(AppLanguage.t(game.word)).")
        case .noGame(let word, _): tr("Because it is off: \(AppLanguage.t(word)).")
        }
    }
}

/// The plan as the athlete would do it: today and the next seven days. Made from the planner's own result; it decides nothing.
public struct PlanSnapshot: Equatable, Sendable {
    public struct Exercise: Equatable, Sendable, Identifiable {
        public var slug: String
        public var name: String
        public var dose: Dose
        /// The working part of the session, not the warm-up or cool-down.
        public var counts: Bool
        /// Its share of the workout's time, rest included (an estimate, like the minutes).
        public var seconds = 0
        public var id: String { slug }

        /// "3 × 8", "3 × 30 s", "3 × 20 m".
        public var amount: String {
            let each: String = if let reps = dose.reps { "\(reps)" }
                else if let seconds = dose.seconds { tr("\(seconds) s") }
                else if let metres = dose.metres { tr("\(Int(metres)) m") }
                else if let contacts = dose.contacts { "\(contacts)" }
                else { "" }
            return each.isEmpty ? "\(dose.sets) ×" : "\(dose.sets) × \(each)"
        }
    }

    public struct Workout: Equatable, Sendable {
        public var title: String
        public var minutes: Int
        public var exercises: [Exercise]
        /// Something other than the athlete's own body and floor is needed.
        public var needsEquipment: Bool
        /// The engine keeps the legs out of the hard work.
        public var lightOnLegs: Bool
        public var reasons: [PlanReason]
        /// The minutes the athlete said they have, when even the shortest useful version takes longer.
        public var timeSaid: Int?
        /// The planner's own "Why this plan?" for this workout.
        public var explanation: PlanExplanation?
        /// What a gym workout trains. nil: not a gym workout, so a focus can't be picked for it.
        public var focus: GymFocus?

        public init(title: String, minutes: Int, exercises: [Exercise], needsEquipment: Bool = false, lightOnLegs: Bool = false, reasons: [PlanReason] = []) {
            self.title = title
            self.minutes = minutes
            self.exercises = exercises
            self.needsEquipment = needsEquipment
            self.lightOnLegs = lightOnLegs
            self.reasons = reasons
        }

        public init(_ session: GeneratedSession, catalogue: Catalogue) {
            let items = session.items.map { ($0, catalogue.item($0.itemSlug)) }
            let times = SessionDuration.parts(session.items, loaded: { slug in catalogue.item(slug).map(SessionDuration.isLoaded) ?? false },
                                              conditioningMinutes: session.duration.map { $0.conditioningSeconds / 60 })
            self.init(title: session.title, minutes: session.estimatedMinutes,
                      exercises: zip(items, times).map { entry, seconds in
                          let (item, known) = entry
                          return Exercise(slug: item.itemSlug, name: known?.name ?? item.itemSlug, dose: item.dose,
                                          counts: ![.prep, .mobility, .cooldown].contains(item.block), seconds: seconds)
                      },
                      needsEquipment: items.contains { _, known in
                          (known?.equipment ?? []).contains { equipmentLevelByTag[$0, default: .full] != EquipmentLevel.none }
                      },
                      lightOnLegs: session.decision.map { $0.legBudget <= 1 && [.gymDevelopment, .afterPractice].contains($0.sessionType) } ?? false,
                      reasons: session.decision?.reasons ?? [])
            if let decision = session.decision, decision.reasons.contains(.availableTimeToday), session.estimatedMinutes > decision.durationTarget {
                timeSaid = decision.durationTarget
            }
            explanation = session.explanation
            focus = session.decision?.gymFocus
        }

        /// Where the minutes go: each exercise's part of the workout as start and length in minutes, end to end.
        public var timeline: [(exercise: Exercise, start: Double, minutes: Double)] {
            let total = exercises.reduce(0) { $0 + $1.seconds }
            guard total > 0 else { return [] }
            var start = 0.0
            return exercises.filter { $0.seconds > 0 }.map { exercise in
                let length = Double(exercise.seconds) / Double(total) * Double(minutes)
                defer { start += length }
                return (exercise, start, length)
            }
        }

        var working: [Exercise] { exercises.filter(\.counts) }
        var sets: Int { working.reduce(0) { $0 + $1.dose.sets } }
    }

    public struct Day: Equatable, Sendable {
        public var date: Date
        /// The day in the calendar's words, most important first.
        public var items: [TrainingCalendar.Item]
        public var workout: Workout?

        public init(date: Date, items: [TrainingCalendar.Item] = [], workout: Workout? = nil) {
            self.date = date
            self.items = items
            self.workout = workout
        }

        /// What the day is, in the calendar's words: the workout, else a game, why it's off, practice, else a rest day. The order is the
        /// plan's own (`PlannedDay.main`): with one of its own, a day off with practice on the schedule still read "Team practice".
        public var title: String {
            workout?.title ?? PlannedDay(date: date, items: items.filter { $0.kind != .mobility && $0.kind != .workout }).title
        }

        /// Nothing on it: no workout, practice or game, and no reason it's off.
        public var isRest: Bool { workout == nil && items.allSatisfy { $0.kind == .mobility } }
    }

    public var days: [Day]
    public init(days: [Day]) { self.days = days }

    public func day(_ date: Date, calendar: Calendar = .current) -> Day? { days.first { calendar.isDate($0.date, inSameDayAs: date) } }
}

/// What really differs between two plans, and which of the athlete's words did it. A difference is only told when an athlete
/// would do something different; a reason that changed while the workout stayed the same is no difference (Project Zero
/// found 174 such cases in 2,436).
public struct PlanDifference: Equatable, Sendable, Identifiable {
    public enum Kind: String, Sendable, CaseIterable {
        case workout, minutes, equipment, exercises, sets, amounts, legs
        /// Another day of the coming week, or the day itself when it becomes another one without a workout on either side.
        case otherDay
    }
    public enum Cause: Equatable, Sendable {
        /// Without this one thing the plan would be another one here; without any of the others it stays the same.
        case because(DayChange)
        /// Several of the things said decide it.
        case together([DayChange])
        /// Nothing said now: an earlier change went.
        case takenBack
    }

    public var kind: Kind
    public var day: Date
    /// What the athlete reads: the old and the new value (nil: nothing there).
    public var before: String?
    public var after: String?
    public var cause: Cause?

    public var id: String { "\(kind.rawValue)-\(day.timeIntervalSince1970)" }
}

public enum PlanComparison {
    /// A length that moved less than this is the same length to an athlete.
    static let minutesThatMatter = 3

    /// The differences, most important first. `about`: the days the athlete talked about, compared in detail; every other day
    /// only says when its workout comes, goes, or becomes another one.
    public static func differences(_ before: PlanSnapshot, _ after: PlanSnapshot, about: [Date], calendar: Calendar = .current) -> [PlanDifference] {
        var out: [PlanDifference] = []
        let detailed = Set(about.map { calendar.startOfDay(for: $0) })
        for old in before.days {
            guard let new = after.day(old.date, calendar: calendar) else { continue }
            let date = calendar.startOfDay(for: old.date)
            func add(_ kind: PlanDifference.Kind, _ a: String?, _ b: String?) {
                out.append(PlanDifference(kind: kind, day: date, before: a, after: b))
            }
            guard detailed.contains(date) else {
                if name(old) != name(new) || minutesDiffer(old.workout, new.workout) { add(.otherDay, line(old), line(new)) }
                continue
            }
            guard let a = old.workout, let b = new.workout else {
                if (old.workout == nil) != (new.workout == nil) { add(.workout, line(old), line(new)) }
                // No workout before or after, and still another day: practice becomes a day off, or is called off.
                else if old.title != new.title { add(.otherDay, old.title, new.title) }
                continue
            }
            if a.title != b.title { add(.workout, a.title, b.title) }
            if minutesDiffer(a, b) { add(.minutes, tr("\(a.minutes) min"), tr("\(b.minutes) min")) }
            if a.needsEquipment != b.needsEquipment {
                add(.equipment, equipmentLine(a), equipmentLine(b))
            }
            let was = Set(a.working.map(\.slug)), now = Set(b.working.map(\.slug))
            if was != now {
                add(.exercises, was.isEmpty ? tr("Easy movement") : exercisesCount(a.working.count),
                    now.isEmpty ? tr("Easy movement") : was.isEmpty ? exercisesCount(now.count)
                        : exercisesLine(new: now.subtracting(was).count, kept: now.intersection(was).count))
            }
            // Easy movement has no sets to compare.
            let trains = !was.isEmpty && !now.isEmpty
            if trains, a.sets != b.sets { add(.sets, "\(a.sets)", "\(b.sets)") }
            else if was == now, a.working.map(\.amount) != b.working.map(\.amount), Set(a.working.map { $0.slug + $0.amount }) != Set(b.working.map { $0.slug + $0.amount }) {
                add(.amounts, nil, tr("Other reps for the same exercises"))
            }
            if a.lightOnLegs != b.lightOnLegs {
                add(.legs, legsLine(a), legsLine(b))
            }
        }
        let order = PlanDifference.Kind.allCases
        return out.sorted {
            let a = order.firstIndex(of: $0.kind) ?? 0, b = order.firstIndex(of: $1.kind) ?? 0
            if ($0.kind == .otherDay) != ($1.kind == .otherDay) { return $1.kind == .otherDay }
            return $0.day == $1.day ? a < b : $0.day < $1.day
        }
    }

    /// Who did it, checked rather than guessed: `without[i]` is the plan with everything said except `changes[i]`.
    public static func explain(_ differences: [PlanDifference], in after: PlanSnapshot, changes: [DayChange],
                               without: [PlanSnapshot], replaces: Bool = false, calendar: Calendar = .current) -> [PlanDifference] {
        differences.map { difference in
            var told = difference
            if changes.count == 1, !replaces { told.cause = .because(changes[0]); return told }
            guard without.count == changes.count, !changes.isEmpty else { return told }
            let new = value(difference, in: after, calendar: calendar)
            let minutes = after.day(difference.day, calendar: calendar)?.workout
            let matters = changes.indices.filter { index in
                if difference.kind == .minutes, let minutes, let other = without[index].day(difference.day, calendar: calendar)?.workout {
                    return minutesDiffer(minutes, other)
                }
                return value(difference, in: without[index], calendar: calendar) != new
            }
            if matters.count == 1 {
                told.cause = .because(changes[matters[0]])
            } else if matters.isEmpty, replaces {
                // None of the new answers did it: it is the earlier one that went.
                told.cause = .takenBack
            } else {
                told.cause = .together(matters.count > 1 ? matters.map { changes[$0] } : changes)
            }
            return told
        }
    }

    /// Rules that shaped the day before and still do ("Match tomorrow"): said, so nobody thinks the change switched them off.
    public static func stillCounts(_ before: PlanSnapshot, _ after: PlanSnapshot, about: [Date], event: String = "Game", pain: String? = nil,
                                   calendar: Calendar = .current) -> [String] {
        let rules: [PlanReason] = [.painReturn, .reflectionSomethingHurt, .returnAfterIllness, .gameTomorrow, .gameWithin48h, .gameYesterday, .taper,
                                   .highLowerBodyFatigue, .lowerBodyFatigue, .highUpperBodyFatigue, .lowReadiness, .belowNormalReadiness,
                                   .maybeIll, .hardWorkoutLately, .shortNight, .reflectionVeryHard,
                                   .hardLegCardio, .deloadWeek, .firstSessionsBack]
        var out: [String] = []
        for date in about {
            let shown = after.day(date, calendar: calendar)
            let after = Set(shown?.workout?.reasons ?? [])
            // Open pain leads: a comparison that doesn't name it reads as if the change had settled it. Practice and games have
            // no workout of ours whose reasons could name it, but the athlete goes there with it.
            let goesWithIt = shown.map { day in day.workout == nil && day.items.contains { $0.kind == .practice || $0.kind == .game } } ?? false
            if after.contains(.painReported) || goesWithIt, let pain, !out.contains(pain) { out.insert(pain, at: 0) }
            for rule in rules where after.contains(rule) {
                if let words = PlanExplanation.because([rule], event: event), !out.contains(words) { out.append(words) }
            }
        }
        return Array(out.prefix(2))
    }

    // MARK: Values

    private static func minutesDiffer(_ a: PlanSnapshot.Workout?, _ b: PlanSnapshot.Workout?) -> Bool {
        guard let a, let b else { return false }
        return abs(a.minutes - b.minutes) >= minutesThatMatter
    }

    private static func equipmentLine(_ workout: PlanSnapshot.Workout) -> String { workout.needsEquipment ? tr("With equipment") : tr("No equipment") }
    private static func legsLine(_ workout: PlanSnapshot.Workout) -> String { workout.lightOnLegs ? tr("Kept light") : tr("Trained as usual") }

    private static func exercisesCount(_ count: Int) -> String { count == 1 ? tr("1 exercise") : tr("\(count) exercises") }

    private static func exercisesLine(new: Int, kept: Int) -> String {
        if new == 0 { return tr("\(kept) of them stay") }
        return kept == 0 ? tr("\(new) new") : tr("\(kept) stay, \(new) new")
    }

    /// What a day is called when only its name counts.
    private static func name(_ day: PlanSnapshot.Day) -> String {
        if let workout = day.workout { return workout.title }
        return PlannedDay(date: day.date, items: day.items).title
    }

    private static func line(_ day: PlanSnapshot.Day) -> String {
        guard let workout = day.workout else { return name(day) }
        return "\(AppLanguage.t(workout.title)) · \(tr("\(workout.minutes) min"))"
    }

    /// The compared value itself, so a cause is found by what the plan does and not by how it is worded.
    private static func value(_ difference: PlanDifference, in plan: PlanSnapshot, calendar: Calendar) -> String {
        guard let day = plan.day(difference.day, calendar: calendar) else { return "" }
        let workout = day.workout
        return switch difference.kind {
        case .workout: workout?.title ?? "none"
        case .minutes: workout.map { "\($0.minutes)" } ?? "none"
        case .equipment: workout.map { "\($0.needsEquipment)" } ?? "none"
        case .exercises: workout.map { $0.working.map(\.slug).sorted().joined(separator: ",") } ?? "none"
        case .sets: workout.map { "\($0.sets)" } ?? "none"
        case .amounts: workout.map { $0.working.map { $0.slug + $0.amount }.sorted().joined(separator: ",") } ?? "none"
        case .legs: workout.map { "\($0.lightOnLegs)" } ?? "none"
        case .otherDay: workout == nil ? day.title : line(day)
        }
    }
}
