import Foundation

/// Today, as every page reads it (#40): one snapshot of what is known now, so Home, the Workout tab, the body page and
/// Campus never work the day out on their own and never disagree. It decides no training: the workout in it is what
/// `TodayEngine.todaysPick` decided, the hold is what `TrainingGate` said. `DayFactsBuilder` fills it in the app;
/// `NowCard` turns it into the one card. Foundation only (harness: `NowCardTests`).
public struct DayFacts: Sendable, Equatable {
    public enum Status: String, Sendable { case normal, sick, paused, travel, holiday }

    /// Pain as the athlete told it. Places only ever leave this list by their own "Gone".
    public struct Pain: Sendable, Equatable {
        /// Said today.
        public var today: [PainArea] = []
        public var level: PainLevel?
        /// Said on an earlier day and not yet said gone.
        public var open: [PainArea] = []
        /// Easing back in after "Gone", with the day (1 to 10).
        public var easing: [PainArea: Int] = [:]

        public init(today: [PainArea] = [], level: PainLevel? = nil, open: [PainArea] = [], easing: [PainArea: Int] = [:]) {
            self.today = today
            self.level = level
            self.open = open
            self.easing = easing
        }

        public var any: Bool { !today.isEmpty || !open.isEmpty }
        public var head: Bool { today.contains(.head) }
        public var chest: Bool { today.contains(.chest) }
        public var strong: Bool { level == .lot && !today.isEmpty }
        /// Every place that hurts now, in the list's own order.
        public var places: [PainArea] { PainArea.allCases.filter { today.contains($0) || open.contains($0) } }
    }

    public struct Practice: Sendable, Equatable {
        /// Minutes after midnight, when the athlete or the calendar said so.
        public var start: Int?
        public var end: Int?
        /// The athlete said how it went (or that they didn't go).
        public var answered: Bool
        /// "Not yet" was tapped today.
        public var putOff: Bool

        public init(start: Int? = nil, end: Int? = nil, answered: Bool = false, putOff: Bool = false) {
            self.start = start
            self.end = end
            self.answered = answered
            self.putOff = putOff
        }
    }

    public struct Game: Sendable, Equatable {
        public var id: String
        /// Minutes after midnight; nil when no time was given.
        public var start: Int?
        /// A meet, tournament or regatta fills the day.
        public var allDay: Bool
        public var rated: Bool
        /// "Later" was tapped today.
        public var putOff: Bool

        public init(id: String, start: Int? = nil, allDay: Bool = false, rated: Bool = false, putOff: Bool = false) {
            self.id = id
            self.start = start
            self.allDay = allDay
            self.rated = rated
            self.putOff = putOff
        }
    }

    /// ATHLE's workout for today, exactly as `TodayEngine.todaysPick` gave it.
    public struct Workout: Sendable, Equatable {
        public var title: String
        public var minutes: Int
        /// The engine's reasons, in its order.
        public var reasons: [PlanReason]
        public var noEquipment: Bool
        /// Built for a travel or holiday day.
        public var travel: Bool
        /// The legs rest because of a run done yesterday (else the sentence stays general).
        public var legsRestAfterRun = false
        /// Easy movement or stretching (the engine's recovery and mobility types): Home never offers a second one beside it.
        public var isEasy: Bool
        /// The short warm-up on the day before a game: never called a first workout.
        public var isPrimer = false

        public init(title: String, minutes: Int, reasons: [PlanReason] = [], noEquipment: Bool = false, travel: Bool = false, isEasy: Bool = false) {
            self.title = title
            self.minutes = minutes
            self.reasons = reasons
            self.noEquipment = noEquipment
            self.travel = travel
            self.isEasy = isEasy
        }
    }

    public struct CoachWorkout: Sendable, Equatable {
        public var id: String
        public var title: String
        public var team: String
        public var exercises: Int
        /// ATHLE's estimate.
        public var minutes: Int
        /// Part of it loads what hurts (`StartCheck.leftOut`).
        public var partLoadsPain: Bool
        /// Nothing of it may be done today (`StartCheck.isBlocked`).
        public var blocked: Bool

        public init(id: String, title: String, team: String, exercises: Int, minutes: Int, partLoadsPain: Bool = false, blocked: Bool = false) {
            self.id = id
            self.title = title
            self.team = team
            self.exercises = exercises
            self.minutes = minutes
            self.partLoadsPain = partLoadsPain
            self.blocked = blocked
        }
    }

    public struct OpenWorkoutFacts: Sendable, Equatable {
        public var title: String
        public var done: Int
        public var total: Int
        /// Something still open loads what hurts and is left out.
        public var partLoadsPain: Bool
        /// Nothing that is still open may be done.
        public var nothingLeft: Bool

        public init(title: String, done: Int, total: Int, partLoadsPain: Bool = false, nothingLeft: Bool = false) {
            self.title = title
            self.done = done
            self.total = total
            self.partLoadsPain = partLoadsPain
            self.nothingLeft = nothingLeft
        }
    }

    /// A run, swim or ride from the watch that leaves (or ends) the day's strength work. Set only once
    /// `DayDone.easyCardioKeepsWorkout` is on.
    public enum Cardio: Sendable, Equatable {
        /// Easy: "Your run is saved. Strength is still open."
        case easy(PlainActivity)
        case hard
    }

    /// The activities the "is saved" sentence exists for, each as a whole sentence.
    public enum PlainActivity: String, Sendable, CaseIterable { case run, swim, ride, other }

    /// A day still to come, from the saved plan.
    public struct Ahead: Sendable, Equatable {
        public var date: Date
        public var title: String
        public var minutes: Int?
        public var isTomorrow: Bool
        /// A workout (not practice, a game or a day off).
        public var isWorkout: Bool

        public init(date: Date, title: String, minutes: Int? = nil, isTomorrow: Bool = false, isWorkout: Bool = true) {
            self.date = date
            self.title = title
            self.minutes = minutes
            self.isTomorrow = isTomorrow
            self.isWorkout = isWorkout
        }
    }

    /// The one recovery word (bands 67 and 34), never without its number behind it.
    public enum RecoveryWord: String, Sendable, CaseIterable {
        case good, ok, low
        public var title: String {
            switch self {
            case .good: "Good"
            case .ok: "OK"
            case .low: "Low"
            }
        }

        /// The one place a percent becomes a word. Never Good when the athlete feels clearly worse than usual (the
        /// check-in's own line, -0.3): what they say counts more than what the watch reads (canon conflict 4).
        public static func of(percent: Int, checkInZ: Double?) -> RecoveryWord {
            let word: RecoveryWord = percent >= 67 ? .good : percent >= 34 ? .ok : .low
            return word == .good && feelsWorse(checkInZ) ? .ok : word
        }

        public static func feelsWorse(_ checkInZ: Double?) -> Bool { checkInZ.map { $0 <= -0.3 } ?? false }
    }

    // MARK: Now
    /// Minutes after midnight.
    public var minute: Int
    public var isSunday = false

    // MARK: Health
    public var status: Status = .normal
    public var pain = Pain()
    /// Today's answer to "Are you sick, or told to rest?".
    public var illness: IllnessAnswer?
    /// Day 1 to 5 after being sick.
    public var illnessReturnDay: Int?
    /// What the one gate says (`TodayEngine.trainingHold`).
    public var hold: TrainingHold?
    /// Easy movement the engine offers today, in minutes (nil: none).
    public var easyMinutes: Int?

    // MARK: Answers
    public var checkedIn = false
    public var checkInSkipped = false
    /// The one-tap morning may be offered (`QuickCheckIn.isOffered`).
    public var usualDayKnown = false
    public var eveningAnswered = false
    public var eveningSkipped = false
    /// After midnight: yesterday's evening questions are still open.
    public var yesterdayOpen = false

    // MARK: The day
    public var words = SportLanguage(event: "game", verb: "play", past: "played", result: .score, team: true)
    public var practice: Practice?
    public var games: [Game] = []
    public var workout: Workout?
    /// ATHLE's or the athlete's own workout is finished today.
    public var workoutDone = false
    /// "Enough for today" was tapped, or strength can wait after a big session.
    public var cardio: Cardio?
    public var enoughForToday = false
    public var open: OpenWorkoutFacts?
    public var coach: CoachWorkout?
    /// The plan has a workout here and pain alone keeps the engine from giving one.
    public var noWorkoutBecauseOfPain = false
    /// The exercise library is on this phone.
    public var exercisesLoaded = true
    /// "Can't train today".
    public var cantTrain = false
    /// Where today's workout went.
    public var movedTo: Ahead?
    /// Anything finished today (a workout, practice, a game, a watch workout).
    public var somethingHappened = false

    // MARK: The athlete
    /// The day the athlete joined, on an account that never trained anywhere: changes words, never the order.
    public var isFirstDay = false
    public var firstWorkoutFinished = false
    public var nextWorkout: Ahead?
    /// Later days (their start) whose planned workout loads a place that hurts now.
    public var sorelyPlanned: Set<Date> = []
    public var tomorrow: Ahead?
    /// A game, race or meet is tomorrow.
    public var eventTomorrow = false

    // MARK: The body line
    /// Last night in hours, measured or tapped.
    public var sleepHours: Double?
    /// The band tapped in the check-in ("7–8 h"), when nothing was measured.
    public var sleepBand: String?
    public var recovery: RecoveryWord?

    public init(minute: Int) { self.minute = minute }

    // MARK: Read by more than one page

    /// Training is paused: the status, or the head in today's report (F248: before the status is set).
    public var isPaused: Bool { status == .paused || pain.head }
    /// Sick, or told to rest.
    public var isResting: Bool { status == .sick || illness == .yes }
    /// Days 1 and 2 after being sick.
    public var isJustBack: Bool { illnessReturnDay.map { $0 <= 2 } ?? false }
    /// Nothing may lead into training.
    public var isHeld: Bool { isPaused || isResting || pain.strong || pain.chest }

    /// "Hurts: Knee" / "Still hurts: Knee, Back": the line above the card. Places stand after a colon, so the line is
    /// right in every language.
    public var painLine: String? {
        guard pain.any, !pain.head else { return nil }
        let names = pain.places.map { AppLanguage.t($0.title) }.joined(separator: ", ")
        // An earlier pain still open says so, also when something new came today.
        return pain.open.isEmpty ? tr("Hurts: \(names)") : tr("Still hurts: \(names)")
    }

    /// Under a later day's workout while something hurts: pain counts on the day itself, so the days ahead are planned without it
    /// and the week must not look as if it had forgotten. Never with the head: that pauses training.
    /// Only for a workout that loads the sore spot; `day` nil: any of them.
    public func painAheadLine(on day: Date? = nil) -> String? {
        pain.any && !pain.head && !isPaused && (day.map(sorelyPlanned.contains) ?? !sorelyPlanned.isEmpty) ? AppLanguage.t("Planned as if nothing hurts. If it still does, the workout changes that day.") : nil
    }

    /// The small line at the top of Home's card: the day, and the one thing coming that changes it. "Next" stands further
    /// down and is easy to miss on the evening before a game.
    public func cardMeta(date: String, name: String?) -> String {
        if eventTomorrow, games.isEmpty, !isPaused { return date + " · " + AppLanguage.t(SetupWeek.eventTomorrow(words)) }
        guard let name, !name.isEmpty else { return date }
        return date + " · " + tr("Hi \(name)")
    }

    /// The body line on Home: only real values, no line without one.
    public var bodyLine: String? {
        let night: String?
        if let sleepHours {
            let total = Int((sleepHours * 60).rounded())
            night = total % 60 == 0 ? tr("Slept \(total / 60) h") : tr("Slept \(total / 60) h \(total % 60) min")
        } else if let sleepBand {
            night = tr("Slept: \(sleepBand)")
        } else {
            night = nil
        }
        // The word stands only after the check-in (canon conflict 4).
        let word = checkedIn && !isPaused && !isResting ? recovery.map { tr("Recovery: \($0.title)") } : nil
        let parts = [night, word].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
