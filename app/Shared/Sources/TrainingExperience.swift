import Foundation

/// How long the athlete has been lifting (Me → Training Setup). New lifters
/// get fewer sets, moderate reps, fewer jumps and no explosive or one-leg
/// variants; experienced lifters get an extra set, still inside the youth
/// envelope. Kept as a `profile.` setting, so it's backed up with the rest.
public enum TrainingExperience: String, CaseIterable, Codable, Sendable {
    case beginner
    case intermediate
    case experienced

    static let key = "profile.trainingExperience"

    /// When the question was answered (seconds since 1970): an answer given before 14 stops counting at 14 until it is
    /// given again. Missing for everyone who answered before this version; their answer counts as given then (`level`).
    static let sinceKey = "profile.trainingExperienceSince"

    /// Asked, and answered "not sure": known to be unknown, unlike an athlete who was never asked.
    static let unsureKey = "profile.trainingExperienceUnsure"

    /// What the athlete picked; nil until they pick.
    public static var saved: TrainingExperience? {
        get { UserDefaults.standard.string(forKey: key).flatMap(TrainingExperience.init(rawValue:)) }
        set {
            UserDefaults.standard.set(newValue?.rawValue, forKey: key)
            UserDefaults.standard.removeObject(forKey: unsureKey)
            if newValue == nil { UserDefaults.standard.removeObject(forKey: sinceKey) }
            else { UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: sinceKey) }
        }
    }

    public static var isUnsure: Bool { saved == nil && UserDefaults.standard.bool(forKey: unsureKey) }

    /// "Not sure": no level is claimed, and the plan starts the careful way until the athlete picks one.
    public static func answerUnsure() {
        saved = nil
        UserDefaults.standard.set(true, forKey: unsureKey)
    }

    /// What the plan is built for. "Not sure" plans like a new lifter. An athlete from before the setup asked (nothing
    /// saved at all) keeps the plan they have been training on; Home asks them once (`ExperienceAskCard`).
    public static var current: TrainingExperience { saved ?? (isUnsure ? .beginner : .intermediate) }

    /// The day the answer was given; nil: never asked, or answered before ATHLE kept the day.
    public static var answeredOn: Date? {
        let since = UserDefaults.standard.double(forKey: sinceKey)
        return since > 0 ? Date(timeIntervalSince1970: since) : nil
    }

    // MARK: The level every engine rule uses (owner decision 5, 2026-12-23)

    /// Under this age every answer trains at the starting level: sets, reps, jumps, weight steps and exercise versions,
    /// not only the stage. An answer can make training lighter than the age allows, never heavier.
    public static let answerCountsFromAge = 14

    /// The one place that turns what the athlete said into the level the plan uses.
    ///
    /// - Under 14: the starting level, whatever was tapped.
    /// - 14 or older, but answered before the 14th birthday: still the starting level, until they answer once more.
    /// - "Not sure", or no answer and no finished workout: the starting level.
    /// - No answer but finished workouts (an athlete from before the question): the plan they have been training on.
    public static func level(answer: TrainingExperience?, unsure: Bool = false, answeredOn: Date? = nil, birthDate: Date, today: Date,
                             hasTrained: Bool, calendar: Calendar = .current) -> TrainingExperience {
        func age(on day: Date) -> Int { calendar.dateComponents([.year], from: birthDate, to: day).year ?? 0 }
        guard age(on: today) >= answerCountsFromAge else { return .beginner }
        guard let answer else { return !unsure && hasTrained ? .intermediate : .beginner }
        if let answeredOn, age(on: answeredOn) < answerCountsFromAge { return .beginner }
        return answer
    }

    /// `level` from this phone's stored answer.
    public static func effective(birthDate: Date, today: Date = .now, hasTrained: Bool, calendar: Calendar = .current) -> TrainingExperience {
        level(answer: saved, unsure: isUnsure, answeredOn: answeredOn, birthDate: birthDate, today: today, hasTrained: hasTrained, calendar: calendar)
    }

    /// The last safety net inside the engine, where only the age is known: under 14 nothing but the starting level gets through.
    func atMost(age: Int) -> TrainingExperience { age < Self.answerCountsFromAge ? .beginner : self }

    /// Never asked: neither a level nor "not sure".
    public static var wasNeverAsked: Bool { saved == nil && !isUnsure }

    public var title: String {
        switch self {
        case .beginner: "New to lifting"
        case .intermediate: "Some experience"
        case .experienced: "Experienced"
        }
    }

    public var detail: String {
        switch self {
        case .beginner: "Less than 6 months in the gym"
        case .intermediate: "6 months to 2 years"
        case .experienced: "More than 2 years, good technique"
        }
    }

    /// New lifters learn the base movement first: no explosive, one-leg or
    /// constraint versions, and nothing that needs a coach watching.
    public func allows(_ item: CatalogueItem) -> Bool {
        guard self == .beginner else { return true }
        if item.isCoached { return false }
        guard let variant = item.variant else { return true }
        switch variant.axis {
        case "unilateral", "constraint": return false
        case "tempo": return variant.tempo != "explosive"
        default: return true
        }
    }

    /// Sets and reps for this experience, applied after the youth clamp.
    public func adjusted(_ dose: Dose, isYouthEnvelope: Bool) -> Dose {
        var dose = dose
        switch self {
        case .beginner:
            dose.sets = min(dose.sets, 2)
            if dose.kind == "reps", let reps = dose.reps { dose.reps = min(max(reps, 8), 12) }
            if dose.kind == plyometricDoseKind, let contacts = dose.contacts { dose.contacts = max(1, contacts * 2 / 3) }
        case .intermediate:
            break
        case .experienced:
            if dose.kind == "reps" { dose.sets = min(dose.sets + 1, isYouthEnvelope ? 3 : 4) }
        }
        return dose
    }

    /// The weekly jump-contact ceiling scales with training history (§10).
    public func contactCap(_ base: Int) -> Int {
        switch self {
        case .beginner: base * 3 / 4
        case .intermediate: base
        case .experienced: base * 6 / 5
        }
    }
}

/// The question about strength training, asked on the page after a finished workout (never before a start, never on Home,
/// not with open pain or while sick). What to ask, worked out in one place; the page only shows it.
public enum ExperienceQuestion: String, Sendable, Equatable {
    /// Never answered, 14 or older.
    case ask
    /// Turned 14 since the answer, and it wasn't "new".
    case askAgainAt14
    /// "New" for 26 weeks and 30 finished strength workouts.
    case readyForMoreFromNew
    /// "Basics" for two years and 80 workouts, 16 or older.
    case readyForMoreFromBasics

    public static let newWeeks = 26, newWorkouts = 30
    public static let basicsWeeks = 104, basicsWorkouts = 80, basicsAge = 16
    /// "Keep it as it is": quiet for this long.
    public static let quietWeeks = 12

    /// The level "Yes, a bit more" moves to.
    public var next: TrainingExperience? {
        switch self {
        case .ask, .askAgainAt14: nil
        case .readyForMoreFromNew: .intermediate
        case .readyForMoreFromBasics: .experienced
        }
    }

    /// `strengthWorkouts`: finished ATHLE strength workouts since the answer (watch and told ones don't count).
    /// `trainingSince`: the first of them, for athletes whose answer has no day. `keptOn`: "Keep it as it is" or "Later".
    public static func due(answer: TrainingExperience?, unsure: Bool, answeredOn: Date?, trainingSince: Date?, birthDate: Date, today: Date,
                           strengthWorkouts: Int, later: Bool, keptOn: Date?, openPain: Bool, sick: Bool,
                           calendar: Calendar = .current) -> ExperienceQuestion? {
        func years(_ day: Date) -> Int { calendar.dateComponents([.year], from: birthDate, to: day).year ?? 0 }
        func weeks(since day: Date) -> Int { (calendar.dateComponents([.day], from: day, to: today).day ?? 0) / 7 }
        let age = years(today)
        guard age >= TrainingExperience.answerCountsFromAge, !openPain, !sick, strengthWorkouts > 0 else { return nil }
        guard let answer else { return later || unsure ? nil : .ask }
        if let answeredOn, years(answeredOn) < TrainingExperience.answerCountsFromAge, answer != .beginner { return later ? nil : .askAgainAt14 }
        if let keptOn, weeks(since: keptOn) < quietWeeks { return nil }
        guard let since = answeredOn ?? trainingSince else { return nil }
        switch answer {
        case .beginner where weeks(since: since) >= newWeeks && strengthWorkouts >= newWorkouts: return .readyForMoreFromNew
        case .intermediate where age >= basicsAge && weeks(since: since) >= basicsWeeks && strengthWorkouts >= basicsWorkouts: return .readyForMoreFromBasics
        default: return nil
        }
    }
}
