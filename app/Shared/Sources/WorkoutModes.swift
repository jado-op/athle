import Foundation

/// The athlete's weekly practice days, set once on Home. Workouts are built
/// around them: a short session after practice, a full gym day on days
/// without practice.
public enum PracticeSchedule {
    private static let key = "schedule.practiceWeekdays"
    private static let setKey = "schedule.isSet"

    /// Calendar weekdays (1 = Sunday … 7 = Saturday) with team practice.
    public static var weekdays: Set<Int> {
        get { Set((UserDefaults.day.array(forKey: key) as? [Int]) ?? []) }
        set {
            UserDefaults.day.set(newValue.sorted(), forKey: key)
            UserDefaults.day.set(true, forKey: setKey)
        }
    }

    /// Whether the athlete has told us their practice days yet (or
    /// connected a calendar that has them).
    public static var isSet: Bool { UserDefaults.day.bool(forKey: setKey) || !ScheduleStore.feeds.isEmpty }

    /// Unanswered again: the athlete went back in the setup and isn't sure of the days after all.
    public static func forget() {
        UserDefaults.day.removeObject(forKey: key)
        UserDefaults.day.removeObject(forKey: setKey)
    }

    /// A connected team calendar decides first (a cancelled practice is no
    /// practice); weeks it says nothing about use the practice days.
    public static func hasPractice(on date: Date, calendar: Calendar = .current) -> Bool {
        PracticeOverride.hasPractice(on: DayKey.of(date, calendar: calendar)) ?? isScheduled(on: date, calendar: calendar)
    }

    /// What the schedule alone says, before the athlete's own word about that day.
    private static func isScheduled(on date: Date, calendar: Calendar) -> Bool {
        if !ExtraPractices.on(DayKey.of(date, calendar: calendar)).isEmpty { return true }
        let weekday = calendar.component(.weekday, from: date)
        // A team calendar rarely has the lift in it: a day without practice there can still be a team lift. One it cancelled is off.
        if liftWeekdays.contains(weekday), !ScheduleStore.imported.practices(on: date, calendar: calendar).contains(where: \.cancelled) { return true }
        return ScheduleStore.imported.practiceStatus(on: date, calendar: calendar) ?? weekdays.contains(weekday)
    }

    /// Days in `week` whose practice is off, whoever said so: the team calendar or the athlete ("practice is cancelled").
    /// The athlete's word used to count for less: a gym day moved onto a day the calendar cancelled, and away from one the
    /// athlete cancelled. A day they want to rest or keep light doesn't pull a gym day.
    public static func cancelledDays(in week: DateInterval, calendar: Calendar = .current) -> [Date] {
        let byCalendar = Set(ScheduleStore.imported.cancelledPracticeDays(in: week, calendar: calendar))
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: week.start)) }.filter { day in
            guard !hasPractice(on: day, calendar: calendar) else { return false }
            let choices = DayChoiceStore.answer(on: day, calendar: calendar)?.choices ?? []
            guard choices.isDisjoint(with: [.rest, .light]) else { return false }
            return byCalendar.contains(day)
                || (PracticeOverride.hasPractice(on: DayKey.of(day, calendar: calendar)) == false && isScheduled(on: day, calendar: calendar))
        }
    }

    private static let kindsKey = "schedule.practiceKinds"
    private static let dayKindsKey = "schedule.practiceKindOnDay"

    /// The usual kind of practice per weekday ("2" → "Dry land"), for sports with more than one
    /// (`SportLanguage.kinds`, owner 2026-12-01: "skiing can be dry land or on snow team practice").
    public static var kinds: [Int: String] {
        get {
            let raw = UserDefaults.day.dictionary(forKey: kindsKey) as? [String: String] ?? [:]
            return Dictionary(uniqueKeysWithValues: raw.compactMap { key, value in Int(key).map { ($0, value) } })
        }
        set { UserDefaults.day.set(Dictionary(uniqueKeysWithValues: newValue.map { (String($0.key), $0.value) }), forKey: kindsKey) }
    }

    /// One day's practice was another kind than usual (the evening or Home said so).
    public static func setKind(_ name: String?, on date: Date, calendar: Calendar = .current) {
        var all = UserDefaults.day.dictionary(forKey: dayKindsKey) as? [String: String] ?? [:]
        all[DayKey.of(date, calendar: calendar)] = name
        // Keep about two months.
        if all.count > 80 { for key in all.keys.sorted().prefix(all.count - 80) { all.removeValue(forKey: key) } }
        UserDefaults.day.set(all, forKey: dayKindsKey)
    }

    // "week." names stay on the phone: the server has no use for it.
    private static let expectedKey = "week.practiceExpected"

    /// How hard the athlete said the day's practice will be ("hard practice tomorrow", "just a walkthrough"). Expected, never
    /// reported: the evening still asks how it was.
    public static func expected(on date: Date, calendar: Calendar = .current) -> PracticeIntensity? {
        (UserDefaults.day.dictionary(forKey: expectedKey) as? [String: Int])?[DayKey.of(date, calendar: calendar)].flatMap(PracticeIntensity.init(rawValue:))
    }

    public static func expect(_ intensity: PracticeIntensity, on date: Date, calendar: Calendar = .current) {
        var all = UserDefaults.day.dictionary(forKey: expectedKey) as? [String: Int] ?? [:]
        all[DayKey.of(date, calendar: calendar)] = intensity.rawValue
        // Keep about two months.
        if all.count > 60 { for key in all.keys.sorted().prefix(all.count - 60) { all.removeValue(forKey: key) } }
        UserDefaults.day.set(all, forKey: expectedKey)
    }

    /// The kind the athlete stated for that day: their word about the day, else their usual for that weekday.
    /// Nil when they never said (the evening and Home then ask without a preset answer).
    public static func statedKind(on date: Date, sport: SportLanguage, calendar: Calendar = .current) -> SportLanguage.PracticeKind? {
        let day = (UserDefaults.day.dictionary(forKey: dayKindsKey) as? [String: String])?[DayKey.of(date, calendar: calendar)]
        return sport.kind(named: day) ?? sport.kind(named: kinds[calendar.component(.weekday, from: date)])
    }

    /// That day's kind of practice: what the athlete said about the day, else the weekday's usual, else the sport's
    /// first kind. Nil for sports with one kind (nothing to tell apart).
    public static func kind(on date: Date, sport: SportLanguage, calendar: Calendar = .current) -> SportLanguage.PracticeKind? {
        let day = (UserDefaults.day.dictionary(forKey: dayKindsKey) as? [String: String])?[DayKey.of(date, calendar: calendar)]
        return sport.kind(named: day) ?? sport.kind(named: kinds[calendar.component(.weekday, from: date)]) ?? (sport.hasKinds ? sport.kinds.first : nil)
    }

    /// Weekdays (1 = Sunday) the team lifts, with or without practice.
    public static var liftWeekdays: Set<Int> {
        let names: Set<String> = [SportLanguage.teamLift.name, SportLanguage.practiceAndLift]
        return weekdays.intersection(kinds.filter { names.contains($0.value) }.keys)
    }

    /// The kinds to choose from where a day's practice is asked about. The team lift is only among them for athletes who have
    /// one in their schedule: nobody else is asked.
    public static func asked(_ sport: SportLanguage) -> [SportLanguage.PracticeKind] {
        liftWeekdays.isEmpty ? (sport.hasKinds ? sport.kinds : []) : sport.choices
    }

    /// Days of a week that hold a team lift.
    public static func liftDays(in week: DateInterval, sport: SportLanguage, calendar: Calendar = .current) -> Int {
        (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: week.start)) }.filter { day in
            hasPractice(on: day, calendar: calendar) && kind(on: day, sport: sport, calendar: calendar).map(sport.lifts.contains) ?? false
        }.count
    }

    /// When practice is on that day, if the athlete told us.
    public static func time(on date: Date, calendar: Calendar = .current) -> PracticeTime? {
        if let extra = ExtraPractices.on(DayKey.of(date, calendar: calendar)).first?.time { return extra }
        // B167: the team calendar's own practice time, as Home already shows it.
        if let event = ScheduleStore.imported.practices(on: date, calendar: calendar).first(where: { !$0.cancelled && !$0.allDay }) {
            let day = calendar.startOfDay(for: event.start)
            let start = Int(event.start.timeIntervalSince(day) / 60)
            let finish = event.end.flatMap { calendar.isDate($0, inSameDayAs: event.start) ? Int($0.timeIntervalSince(day) / 60) : nil }
            return PracticeTime(start: start, end: finish.map { max($0, start + 1) } ?? start + 90)
        }
        return PracticeTimes.all[calendar.component(.weekday, from: date)]
    }
}

/// The kinds of workout Home builds.
public enum WorkoutMode: String, Sendable {
    /// Short and low-volume, after team practice: strength and injury
    /// prevention, never more running or jumping on tired legs.
    case afterPractice
    /// No practice today: the full planned gym session.
    case gymDay
    /// Every day: 10 minutes of mobility and breathing.
    case mobility
    /// A travel day: 15 minutes, no equipment, anywhere.
    case travel

    public var title: String {
        switch self {
        case .afterPractice: "After practice"
        case .gymDay: "Gym workout"
        case .mobility: "Stretching"
        case .travel: "No equipment"
        }
    }

    public var explanation: String {
        switch self {
        case .afterPractice: "Practice trained your sport. This adds a little strength. Short, so you still recover."
        case .gymDay: "No practice today, so there's time for your main workout."
        case .mobility: "Easy stretching for your sport, then slow breathing."
        case .travel: "For a hotel room or at home. It needs nothing."
        }
    }
}

/// When the athlete does their movement prep, which decides what it is:
/// before practice or a game it wakes the body up (moving, activating,
/// skipping — no long holds that dull a sprint); in the evening it calms it
/// down (long holds and slow breathing); otherwise a bit of both.
public enum PrepMoment: String, Sendable {
    case beforePractice
    case evening
    case anytime

    public var title: String {
        switch self {
        case .beforePractice: "Warm-up"
        case .evening: "Evening stretch"
        case .anytime: "Stretching"
        }
    }

    public var subtitle: String {
        switch self {
        case .beforePractice: "Wake your body up before practice"
        case .evening: "Unwind and sleep better"
        case .anytime: "Loosen up"
        }
    }

    /// Before the day's practice or game starts (3 pm when the time isn't
    /// known), after it, or from 6 pm on a day without one.
    public static func at(_ date: Date, sessionToday: Bool, startMinutes: Int?, calendar: Calendar = .current) -> PrepMoment {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let now = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        if sessionToday { return now < (startMinutes ?? 15 * 60) ? .beforePractice : .evening }
        return now >= 18 * 60 ? .evening : .anytime
    }

    /// The moment for this date from the athlete's practice schedule.
    public static func at(_ date: Date, gameToday: Bool = false, calendar: Calendar = .current) -> PrepMoment {
        let practice = PracticeSchedule.hasPractice(on: date, calendar: calendar)
        let gameStart = UserDefaults.standard.object(forKey: "gameStartMinutes") as? Int
        let start = gameToday ? gameStart : PracticeSchedule.time(on: date, calendar: calendar)?.start
        return at(date, sessionToday: practice || gameToday, startMinutes: start, calendar: calendar)
    }
}

/// What the builder needs to know about the athlete.
public struct WorkoutModeContext {
    public var catalogue: Catalogue
    public var sport: SportInfo?
    public var positionSlug: String?
    public var formatSlug: String?
    public var equipment: Set<String>
    public var trainsUnderCoach: Bool
    public var age: Int
    public var date: Date
    /// The athlete's development goals (Me → My Development Goals).
    public var struggles: [Struggle]
    public var experience: TrainingExperience
    /// Nil: worked out from the practice schedule and the time of day.
    public var prepMoment: PrepMoment?
    /// Places that hurt now, read once per context: `usable` asks for every exercise (N074).
    let painAreas: Set<PainArea> = Set(PainStore.report()?.areas ?? []).union(PainFollowUp.pending()?.areas ?? [])

    public init(catalogue: Catalogue, sport: SportInfo?, positionSlug: String?, formatSlug: String?,
                equipment: Set<String>, trainsUnderCoach: Bool, age: Int, date: Date = .now, struggles: [Struggle] = [],
                experience: TrainingExperience = .current, prepMoment: PrepMoment? = nil) {
        self.struggles = struggles
        self.experience = experience
        self.prepMoment = prepMoment
        self.catalogue = catalogue
        self.sport = sport
        self.positionSlug = positionSlug
        self.formatSlug = formatSlug
        self.equipment = equipment
        self.trainsUnderCoach = trainsUnderCoach
        self.age = age
        self.date = date
    }
}

/// Builds the after-practice, mobility and travel workouts from the library.
/// Each slot lists good exercises in order of preference; the first one the
/// athlete can do (equipment, coaching, age, sport) is used, rotated by day so
/// the same slot doesn't always get the same exercise.
public enum WorkoutModeBuilder {
    /// Injury-prevention exercises for the areas a sport loads most
    /// (a sport's `commonLoadAreas`).
    static let preventionByArea: [String: [String]] = {
        let hamstrings = ["nordic-hamstring-curl", "nordic-assisted-band", "hamstring-slider-curl", "single-leg-rdl"]
        let groin = ["copenhagen-plank", "adductor-squeeze", "clamshell"]
        let knees = ["spanish-squat", "eccentric-step-down", "split-squat-bottom-hold"]
        let ankles = ["standing-calf-raise", "tibialis-raise", "single-leg-balance-eyes-closed"]
        let shoulders = ["band-external-rotation", "face-pull", "prone-y-t-w-raise", "push-up-plus"]
        let back = ["bird-dog", "dead-bug", "side-plank", "superman-hold"]
        let neck = ["neck-isometrics", "chin-tuck"]
        let wrists = ["band-wrist-extension", "wrist-roller", "plate-pinch"]
        return [
            "hamstrings": hamstrings, "groin": groin, "hips": groin, "hip-flexors": groin,
            "knees": knees, "knee": knees, "front-knee": knees,
            "ankles": ankles, "shins": ankles, "achilles": ankles,
            "shoulder": shoulders, "shoulders": shoulders, "elbow": shoulders, "elbows": shoulders, "upper-back": shoulders,
            "lower-back": back, "neck": neck,
            "wrists": wrists, "wrist": wrists, "lead-wrist": wrists, "forearms": wrists, "fingers": wrists,
        ]
    }()

    static let lowerStrength = ["split-squat", "bulgarian-split-squat", "reverse-lunge", "step-up", "goblet-squat", "kickstand-rdl", "single-leg-glute-bridge", "bodyweight-squat"]
    static let upperPull = ["inverted-row", "dumbbell-row", "chin-up", "pull-up", "towel-row", "prone-y-t-w-raise"]
    static let upperPush = ["push-up", "push-up-plus", "dumbbell-bench-press", "overhead-press-dumbbell", "incline-push-up"]
    static let core = ["dead-bug", "pallof-press", "side-plank", "bird-dog", "plank-shoulder-tap", "hollow-hold"]
    static let mobilityBase = ["worlds-greatest-stretch", "90-90-hip-switch", "thoracic-open-book", "ankle-knee-to-wall"]
    static let mobilityByArea: [String: String] = [
        "shoulder": "sleeper-stretch", "shoulders": "shoulder-dislocates-band", "elbow": "sleeper-stretch",
        "hamstrings": "hamstring-floss", "hip-flexors": "couch-stretch", "knees": "couch-stretch", "hips": "pigeon-stretch",
        "groin": "cossack-squat", "lower-back": "cat-camel", "upper-back": "thoracic-open-book", "ankles": "deep-squat-hold",
    ]
    static let travel = ["bodyweight-squat", "push-up", "split-squat", "single-leg-glute-bridge", "dead-bug", "side-plank", "worlds-greatest-stretch"]

    /// The athlete's own version of this workout when they made one,
    /// otherwise the one built for today.
    public static func build(_ mode: WorkoutMode, _ context: WorkoutModeContext) -> GeneratedSession? {
        if let mine = PlanCustomizationStore.load().workout(for: .mode(mode)), !mine.items.isEmpty {
            return mine.session(date: context.date, catalogue: context.catalogue)
        }
        return standard(mode, context)
    }

    /// The workout the app builds for this mode, ignoring the athlete's edits.
    public static func standard(_ mode: WorkoutMode, _ context: WorkoutModeContext) -> GeneratedSession? {
        var used: Set<String> = []
        var picks: [(CatalogueItem, String)] = []
        let rotation = Calendar.current.ordinality(of: .day, in: .era, for: context.date) ?? 0

        func pick(_ slugs: [String], why: String, rotate: Bool = true) {
            let candidates = slugs.compactMap { context.catalogue.item($0) }.filter { Self.usable($0, context) && !used.contains($0.slug) }
            guard !candidates.isEmpty else { return }
            let item = candidates[rotate ? rotation % candidates.count : 0]
            used.insert(item.slug)
            picks.append((item, why))
        }

        let areas = context.sport?.commonLoadAreas ?? []
        let moment = context.prepMoment ?? PrepMoment.at(context.date)
        switch mode {
        case .afterPractice:
            pick(lowerStrength, why: "Single-leg strength: the base for sprinting, cutting and landing.")
            pick(rotation % 2 == 0 ? upperPull : upperPush, why: rotation % 2 == 0
                 ? "Pulling strength balances all the pushing and throwing in sport."
                 : "Upper-body pushing strength, kept to a moderate dose after practice.")
            // The first two *different* prevention groups the sport's load areas point to.
            var groups: [(area: String, slugs: [String])] = []
            for area in areas {
                guard let slugs = preventionByArea[area], !groups.contains(where: { $0.slugs == slugs }) else { continue }
                groups.append((area, slugs))
                if groups.count == 2 { break }
            }
            for group in groups {
                pick(group.slugs, why: tr("Protects your \(SessionBuilder.areaWord(group.area)), which your sport loads a lot."), rotate: false)
            }
            if picks.count < 4 { pick(preventionByArea["hamstrings"] ?? [], why: "Hamstring strength is one of the best-proven injury protections.", rotate: false) }
            pick(core, why: "A trunk that resists twisting passes force from legs to arms.")
            // One exercise for what the athlete wants to fix.
            if let quality = Struggles.topQuality(context.struggles), let struggle = context.struggles.first(where: { $0.boosts[quality] != nil }) {
                let matches = context.catalogue.itemsBySlug.values
                    .filter { ($0.qualities[quality] ?? 0) >= 0.6 && $0.kind == "exercise" }
                    .sorted { ($0.qualities[quality] ?? 0) != ($1.qualities[quality] ?? 0) ? ($0.qualities[quality] ?? 0) > ($1.qualities[quality] ?? 0) : $0.slug < $1.slug }
                    .map(\.slug)
                pick(Array(matches.prefix(8)), why: tr("For your goal: \(struggle.title.lowercased())."))
            }
        case .mobility:
            switch moment {
            case .beforePractice:
                pick(["hip-circles-standing"], why: "Raises your temperature and gets the hips moving.")
                pick(["worlds-greatest-stretch"], why: "Opens hips, hamstrings and upper back in one move.")
                pick(["ankle-knee-to-wall", "deep-squat-hold"], why: "Ankle range for sprinting, cutting and landing.", rotate: false)
                pick(["lateral-band-walk", "single-leg-glute-bridge"], why: "Switches on the glutes that keep your knees in line.", rotate: false)
                if areas.contains(where: { ["shoulder", "shoulders", "elbow", "elbows", "upper-back"].contains($0) }) {
                    pick(["band-external-rotation", "prone-y-t-w-raise"], why: "Wakes up the small muscles that protect your shoulder.", rotate: false)
                }
                pick(["a-skip"], why: "Rhythm and quick feet: the bridge from warm-up to full speed.")
                pick(["b-skip", "acceleration-march"], why: "Primes your hamstrings for sprinting.", rotate: false)
            case .evening:
                pick(["cat-camel"], why: "Moves your spine gently after a day of sitting and training.")
                pick(["thoracic-open-book"], why: "Opens your upper back and chest.")
                pick(["90-90-hip-switch"], why: "Keeps your hips moving freely.")
                for area in areas.prefix(2) {
                    if let slug = mobilityByArea[area] { pick([slug], why: tr("Loosens your \(area.replacingOccurrences(of: "-", with: " ")).")) }
                }
                pick(["couch-stretch", "pigeon-stretch", "hamstring-floss"], why: "A long, easy hold for tight hips and legs.")
                if context.struggles.contains(.mobility) {
                    pick(["pigeon-stretch", "hamstring-floss", "cossack-squat"], why: "Extra range for your mobility goal.")
                }
                pick(["breathing-90-90"], why: "Slow breathing switches your body into recovery mode, for better sleep.")
            case .anytime:
                for slug in mobilityBase { pick([slug], why: "Keeps hips, spine and ankles moving freely.") }
                for area in areas.prefix(2) {
                    if let slug = mobilityByArea[area] { pick([slug], why: tr("Loosens your \(area.replacingOccurrences(of: "-", with: " ")).")) }
                }
                if context.struggles.contains(.mobility) {
                    pick(["couch-stretch", "pigeon-stretch", "hamstring-floss", "cossack-squat"], why: "Extra range for your mobility goal.")
                }
                pick(["breathing-90-90"], why: "Slow breathing helps your body calm down.")
            }
        case .travel:
            for slug in travel { pick([slug], why: "No equipment, anywhere.") }
        case .gymDay:
            return nil
        }
        guard !picks.isEmpty else { return nil }

        let youth = context.age < 18
        let items = picks.enumerated().map { index, pair -> GeneratedPlannedItem in
            let (item, why) = pair
            var dose = context.experience.adjusted(PlanGenerator.clampedDose(item.defaultDose, isYouthEnvelope: youth),
                                                   isYouthEnvelope: youth)
            // Short sessions: at most 2 sets (after practice, on travel days, and relaxed mobility rounds).
            dose.sets = min(dose.sets, 2)
            // Before practice it's one quick round of each: moving, not holding.
            if mode == .mobility, moment == .beforePractice { dose.sets = item.defaultDose.kind == "distance" ? 2 : 1 }
            return GeneratedPlannedItem(itemSlug: item.slug, order: index, dose: dose,
                                        restSec: mode == .mobility ? 15 : min(item.restSeconds, 75),
                                        rationale: why, quality: item.primaryQuality?.id ?? "")
        }
        let seconds = items.reduce(0) { total, item in
            let work = item.dose.seconds ?? max(30, (item.dose.reps ?? 8) * 4)
            return total + item.dose.sets * (work + item.restSec)
        }
        return GeneratedSession(date: context.date, title: mode == .mobility ? moment.title : mode.title,
                                focusQualities: picks.compactMap { $0.0.primaryQuality?.id },
                                estimatedMinutes: max(mode == .mobility ? 5 : 8, Int((Double(seconds) / 60).rounded())), items: items)
    }

    /// A short warm-up for the athlete's sport: raise, mobilise, activate
    /// (shoulders for throwing and swimming sports, glutes for the rest),
    /// then a few fast skips. It goes in front of every gym day; after
    /// practice you're warm already.
    public static func warmUp(_ context: WorkoutModeContext) -> [GeneratedPlannedItem] {
        var prep = context
        prep.prepMoment = .beforePractice
        guard let session = standard(.mobility, prep) else { return [] }
        return session.items.prefix(5).map { item in
            GeneratedPlannedItem(itemSlug: item.itemSlug, order: item.order, dose: item.dose, restSec: 10,
                                 rationale: tr("Warm-up: \(item.rationale)"), quality: item.quality)
        }
    }

    /// The session with the warm-up in front (nothing the session already has twice).
    public static func withWarmUp(_ session: GeneratedSession, _ context: WorkoutModeContext) -> GeneratedSession {
        let main = Set(session.items.map(\.itemSlug))
        let warm = warmUp(context).filter { !main.contains($0.itemSlug) }
        guard !warm.isEmpty else { return session }
        let items = (warm + session.items).enumerated().map { index, item in
            GeneratedPlannedItem(itemSlug: item.itemSlug, order: index, dose: item.dose, restSec: item.restSec,
                                 rationale: item.rationale, quality: item.quality)
        }
        let warmSeconds = warm.reduce(0) { $0 + $1.dose.sets * (($1.dose.seconds ?? max(30, ($1.dose.reps ?? 8) * 4)) + $1.restSec) }
        var out = GeneratedSession(date: session.date, title: session.title, focusQualities: session.focusQualities,
                                   estimatedMinutes: session.estimatedMinutes + Int((Double(warmSeconds) / 60).rounded(.up)), items: items)
        out.slot = session.slot
        return out
    }

    static func usable(_ item: CatalogueItem, _ context: WorkoutModeContext) -> Bool {
        item.fits(sport: context.sport?.slug, position: context.positionSlug, format: context.formatSlug)
            && PlanGenerator.isEligibleForEquipment(item, available: context.equipment)
            && (context.trainsUnderCoach || !item.isCoached)
            && item.minAge <= context.age
            && item.defaultDose.kind != "contacts"
            && context.experience.allows(item)
            // N074: the open-pain promise holds for stretching, after-practice and travel workouts too.
            && !PainFilter.loads(item, areas: context.painAreas)
    }
}
