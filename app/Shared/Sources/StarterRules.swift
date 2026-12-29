import Foundation

// The first days and the first workouts (owner decision 5 and report change 3, 2026-12-23): what an athlete ATHLE hardly
// knows gets. Foundation only, read by the one planner (`SessionPlanner`), the week plan and the simulation alike.
// Everything here only ever makes training shorter or lighter; nothing here can add work.

/// Why the start is careful, beside the plan's own reasons. Kept apart from `PlanReason` on purpose: a workout left open is
/// saved with its decision, and an older version of the app can't read a reason it doesn't know, but it skips a field.
public enum StarterReason: String, Codable, Sendable, CaseIterable {
    /// One of the first two workouts: 30 minutes at most, for everybody.
    case firstWorkouts = "FIRST_WORKOUTS"
    /// The athlete hasn't said when their season is.
    case seasonUnknown = "SEASON_UNKNOWN"
    /// "Right here": 15 minutes, no equipment, the athlete isn't at a gym.
    case rightHere = "RIGHT_HERE"
}

public enum StarterRules {
    /// The first two workouts take at most this long, whatever was picked.
    public static let firstWorkouts = 2
    public static let firstMinutes = 30
    /// A new lifter's first three: two sets, five exercises after the warm-up, nothing explosive, no intervals.
    public static let learningWorkouts = 3
    public static let learningSets = 2
    public static let learningExercises = 5
    /// While the season isn't known: two gym days a week, 30 minutes, the smaller number of sets, no added conditioning.
    public static let unknownSeasonGymDays = 2
    public static let unknownSeasonMinutes = 30
    /// "Right here".
    public static let rightHereMinutes = 15
    public static let rightHereReps = 8
    /// "Right here" is offered by itself only this long after joining; later the athlete picks it.
    public static let rightHereDays = 14
    /// Joined this late in the evening: the first workout is another day.
    public static let lastStartHour = 21

    /// THE COACH SWITCH (owner decision 14, coach-review.md): a new lifter training alone gets no bar held over the body; the
    /// bench press comes with dumbbells or as a push-up. OFF until a strength coach has read it. Set it to true after the OK.
    public static let noBarOverBodyAlone = false

    /// A free bar that lands on the athlete when a rep fails: bench press, bar squats, overhead presses. A landmine is hinged to
    /// the floor, and a deadlift or a hip thrust is put down.
    public static func isBarOverBody(_ item: CatalogueItem) -> Bool {
        guard item.equipment.contains("barbell"), !item.equipment.contains("landmine") else { return false }
        return item.planProfile.group.hasPrefix("push-") || item.planProfile.group == "squat-bilateral" || item.planProfile.group == "olympic"
    }

    public static func isFirst(_ day: TrainingDay) -> Bool { day.finishedWorkouts.map { $0 < firstWorkouts } ?? false }
    public static func isLearning(_ day: TrainingDay) -> Bool {
        day.experience == .beginner && (day.finishedWorkouts.map { $0 < learningWorkouts } ?? false)
    }

    /// The most minutes a workout may take today, nil: no limit from here.
    public static func minutes(_ day: TrainingDay, chosenByAthlete: Bool) -> Int? {
        if isFirst(day) { return firstMinutes }
        // A length the athlete picked wins over the unknown season, never over the first two workouts.
        return day.seasonUnknown && !chosenByAthlete ? unknownSeasonMinutes : nil
    }

    /// Gym days a week while the season is unknown. Days the athlete set always win.
    public static func gymDays(own: Int?, seasonUnknown: Bool, planned: Int) -> Int {
        own ?? (seasonUnknown ? min(planned, unknownSeasonGymDays) : planned)
    }

    /// Whether today's first workout is the one that needs no gym: never trained with ATHLE, new or knows the basics, joined
    /// lately. Someone who trains regularly sees their own place first. Never the day before a game: two sets of squats don't
    /// leave a beginner's legs fresh.
    public static func startsRightHere(finishedWorkouts: Int?, experience: TrainingExperience, daysSinceJoining: Int?, daysToNextGame: Int?) -> Bool {
        guard finishedWorkouts == 0, experience != .experienced, let joined = daysSinceJoining, joined < rightHereDays else { return false }
        return daysToNextGame != 1
    }
}

/// Where the athlete is today, when they said so ("At the gym right now?" / "Not there right now?"). One day only.
public enum RightHereStore {
    static let key = "gym.placeToday"

    public enum Place: String, Sendable { case here, gym }

    public static func place(on day: String, _ defaults: UserDefaults = .standard) -> Place? {
        let parts = (defaults.string(forKey: key) ?? "").split(separator: "|").map(String.init)
        guard parts.count == 2, parts[0] == day else { return nil }
        return Place(rawValue: parts[1])
    }

    public static func set(_ place: Place?, on day: String, _ defaults: UserDefaults = .standard) {
        defaults.set(place.map { "\(day)|\($0.rawValue)" }, forKey: key)
    }
}

/// Whether the athlete has said when their season is. Everyone with saved dates from before counts as answered: only a setup
/// that no longer asks marks it unknown. Backed up with the profile, so a new phone knows it too.
public enum SeasonAnswer {
    static let key = "profile.seasonUnknown"

    public static func isUnknown(_ defaults: UserDefaults = .standard) -> Bool { defaults.bool(forKey: key) }
    /// Setup finished without asking.
    public static func markUnknown(_ defaults: UserDefaults = .standard) { defaults.set(true, forKey: key) }
    /// The athlete saved season dates.
    public static func markAnswered(_ defaults: UserDefaults = .standard) { defaults.removeObject(forKey: key) }
}

/// The day the athlete joined: nothing ATHLE says about the past reaches back before it (F312).
public enum JoinDay {
    /// The account's creation, or the oldest thing the athlete ever entered when that is earlier (a new phone isn't a new athlete).
    public static func of(createdAt: Date, oldestEntry: Date?, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: min(createdAt, oldestEntry ?? createdAt))
    }

    public static func daysSince(_ joined: Date, today: Date, calendar: Calendar = .current) -> Int {
        max(0, calendar.dateComponents([.day], from: calendar.startOfDay(for: joined), to: calendar.startOfDay(for: today)).day ?? 0)
    }
}

/// Whether today's training is done (one answer for Home, the Workout tab, the Watch and the widgets).
public enum DayDone {
    /// A finished session of today, as far as this question needs it.
    public struct Finished: Sendable, Equatable {
        public enum Kind: Sendable { case workout, mobility, cardio }
        public var kind: Kind
        /// Health or a session ATHLE guided; an easy run from the watch is saved, not the day's strength.
        public var minutes: Int
        /// 0–10, the athlete's or the watch's; nil: not known.
        public var effort: Int?

        public init(kind: Kind, minutes: Int, effort: Int? = nil) {
            self.kind = kind
            self.minutes = minutes
            self.effort = effort
        }
    }

    /// An easy run, swim or ride leaves the day's strength open (owner decision 11): effort 4 or less, under 75 minutes.
    /// Anything harder, longer or without a known effort ends the day, the careful way round.
    public static let easyEffort = 4
    public static let easyMinutes = 75

    /// Decision 11's switch, the only one. Off until the training question is decided (docs/DECISIONS.md, open): on, an easy run
    /// no longer counts as the day's training and the strength workout stays, which is more training than before.
    public static let easyCardioKeepsWorkout = false

    public static func isEasyCardio(_ done: Finished) -> Bool {
        done.kind == .cardio && done.minutes < easyMinutes && (done.effort.map { $0 <= easyEffort } ?? false)
    }

    /// `lightWasThePlan`: the athlete asked for something light and no gym, so the stretching session is the day's workout (B220).
    /// `strengthPlanned`: ATHLE planned a strength workout for today; without one an easy run is the day's training.
    public static func isDone(_ finished: [Finished], lightWasThePlan: Bool, strengthPlanned: Bool) -> Bool {
        finished.contains { done in
            switch done.kind {
            case .workout: true
            case .mobility: lightWasThePlan
            case .cardio: !(easyCardioKeepsWorkout && strengthPlanned && isEasyCardio(done))
            }
        }
    }
}
