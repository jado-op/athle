import Foundation

/// §16: what the Watch needs to run today's session with no phone and no
/// signal — the athlete's identity, the session token for direct syncing,
/// and today's (readiness-adjusted) plan, flattened to plain values. Sent
/// from the phone over WatchConnectivity and kept on the Watch's own disk.
public struct WatchPlanItem: Codable, Sendable, Hashable {
    public var itemSlug: String
    public var name: String
    public var doseKind: String
    public var sets: Int
    public var reps: Int?
    public var seconds: Int?
    public var metres: Double?
    public var contacts: Int?
    public var restSec: Int
    public var isDrill: Bool
    /// A loaded lift: the Watch offers a weight (the Digital Crown on a second value). Optional for older payloads.
    public var showsWeight: Bool?
    /// The weight the athlete used last time for this exercise, in kg.
    public var weightKg: Double?
    /// The areas this exercise loads (`PainFilter`), so pain said on the wrist counts there at once. Nil from an older phone build.
    public var loads: [String]?
    /// One line about today for this exercise: last time's weight is a ceiling while an area eases back in (stage 1C).
    public var note: String?

    public init(
        itemSlug: String, name: String, doseKind: String, sets: Int, reps: Int?, seconds: Int?,
        metres: Double?, contacts: Int?, restSec: Int, isDrill: Bool, showsWeight: Bool? = nil, weightKg: Double? = nil
    ) {
        self.showsWeight = showsWeight
        self.weightKg = weightKg
        self.itemSlug = itemSlug
        self.name = name
        self.doseKind = doseKind
        self.sets = sets
        self.reps = reps
        self.seconds = seconds
        self.metres = metres
        self.contacts = contacts
        self.restSec = restSec
        self.isDrill = isDrill
    }

    /// The single target number the Digital Crown adjusts for this dose.
    public var targetValue: Double {
        switch doseKind {
        case "reps": Double(reps ?? 8)
        case "time": Double(seconds ?? 30)
        case "distance": metres ?? 20
        case "contacts": Double(contacts ?? 10)
        default: Double(reps ?? 8)
        }
    }

    public var unitLabel: String {
        switch doseKind {
        case "time": "sec"
        case "distance": "m"
        case "contacts": "contacts"
        default: "reps"
        }
    }
}

/// Today's body on the Watch (V10's scores, worked out on the phone by `BodyScoresStore`).
public struct WatchBody: Codable, Sendable, Equatable {
    public struct Reading: Codable, Sendable, Equatable, Hashable {
        public var name: String
        public var value: String
        public init(name: String, value: String) { self.name = name; self.value = value }
    }
    public struct Muscle: Codable, Sendable, Equatable, Hashable {
        public var label: String
        /// 1 = ready … 4 = most tired.
        public var score: Int
        public var word: String
        public init(label: String, score: Int, word: String) { self.label = label; self.score = score; self.word = word }
    }
    public var recoveryPercent: Int?
    public var recoveryWord: String?
    public var recoveryParts: [Reading]
    public var strain: Double
    public var strainWord: String
    public var strainMinutes: Int
    public var sleepLast: Double?
    public var sleepUsual: Double?
    public var muscles: [Muscle]

    public init(recoveryPercent: Int?, recoveryWord: String?, recoveryParts: [Reading], strain: Double, strainWord: String,
                strainMinutes: Int, sleepLast: Double?, sleepUsual: Double?, muscles: [Muscle]) {
        self.recoveryPercent = recoveryPercent
        self.recoveryWord = recoveryWord
        self.recoveryParts = recoveryParts
        self.strain = strain
        self.strainWord = strainWord
        self.strainMinutes = strainMinutes
        self.sleepLast = sleepLast
        self.sleepUsual = sleepUsual
        self.muscles = muscles
    }
}

/// The Campus lesson the phone recommends today, short enough for the wrist: title, why, the fact, the takeaways.
public struct WatchLesson: Codable, Sendable, Equatable {
    public var id: String
    public var title: String
    public var reason: String?
    public var minutes: Int
    public var factValue: String?
    public var factUnit: String?
    public var factLabel: String?
    public var factSource: String?
    public var takeaways: [String]

    public init(id: String, title: String, reason: String?, minutes: Int, factValue: String?, factUnit: String?,
                factLabel: String?, factSource: String?, takeaways: [String]) {
        self.id = id
        self.title = title
        self.reason = reason
        self.minutes = minutes
        self.factValue = factValue
        self.factUnit = factUnit
        self.factLabel = factLabel
        self.factSource = factSource
        self.takeaways = takeaways
    }
}

public struct WatchTodayPayload: Codable, Sendable, Equatable {
    public var athleteId: String
    public var appleUserId: String
    public var birthDate: Date
    public var sportSlug: String
    public var sportName: String
    public var sessionToken: String?
    public var day: Date
    public var sessionTitle: String?
    public var sessionMinutes: Int?
    public var items: [WatchPlanItem]
    public var nextGameDate: Date?
    public var isGameDay: Bool
    public var checkedInOnPhone: Bool
    /// Tonight's reflection was done on the phone: the Watch stops asking.
    /// Optional so a payload from an older phone build still decodes.
    public var reflectedOnPhone: Bool?
    /// Today's workout was finished (on the phone or the Watch): the Watch
    /// shows it done instead of offering Start again.
    public var doneToday: Bool?
    /// The sport's word for a competition ("Game", "Race", "Meet"…).
    public var eventWord: String?
    /// The emergency card, so the Watch can show it without the phone.
    public var emergency: EmergencyCard?
    /// V9 Watch (owner, 2026-12-11). All optional, so a payload from an older phone build still decodes.
    public var firstName: String?
    /// Why today looks like this, in the app's own words (the Watch is the athlete's own wrist, like Home).
    public var because: String?
    public var body: WatchBody?
    /// The plan of record: today and the next seven days (`PlanStore`).
    public var days: [PlannedDay]?
    /// Today's push-ups on the phone, and how many of the Watch's own "+10" taps that already includes.
    public var pushUpsToday: Int?
    public var pushUpsFromWatch: Int?
    public var lesson: WatchLesson?
    public var usesPounds: Bool?
    /// Training is held today, and why (`TrainingGate`), so the Watch says the reason and starts nothing.
    public var hold: TrainingHold?
    /// The newest pain said on this Watch that this plan already includes (`WatchPain`).
    public var painAcknowledgedAt: Double?
    /// Every id this athlete has had on the phone since the last log out, so the Watch knows whose pain it kept (`WatchPain`).
    public var athleteIds: [String]?
    /// What hurts right now (`TodaysPain`), so a workout already running on the Watch leaves it out too.
    public var painAreas: [String]?
    /// B177: the language picked in the app (nil = like the iPhone), so the Watch speaks it too.
    public var language: String?

    public init(
        athleteId: String, appleUserId: String, birthDate: Date, sportSlug: String, sportName: String,
        sessionToken: String?, day: Date, sessionTitle: String?, sessionMinutes: Int?, items: [WatchPlanItem],
        nextGameDate: Date?, isGameDay: Bool, checkedInOnPhone: Bool, reflectedOnPhone: Bool? = nil, doneToday: Bool? = nil,
        eventWord: String? = nil, emergency: EmergencyCard? = nil
    ) {
        self.athleteId = athleteId
        self.appleUserId = appleUserId
        self.birthDate = birthDate
        self.sportSlug = sportSlug
        self.sportName = sportName
        self.sessionToken = sessionToken
        self.day = day
        self.sessionTitle = sessionTitle
        self.sessionMinutes = sessionMinutes
        self.items = items
        self.nextGameDate = nextGameDate
        self.isGameDay = isGameDay
        self.checkedInOnPhone = checkedInOnPhone
        self.reflectedOnPhone = reflectedOnPhone
        self.doneToday = doneToday
        self.eventWord = eventWord
        self.emergency = emergency
    }

    /// Whether this payload's plan is for today (an old payload still
    /// carries a valid identity and token, just not today's session).
    public var isForToday: Bool { Calendar.current.isDateInToday(day) }

    static var deviceURL: URL {
        let base = (try? FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )) ?? FileManager.default.temporaryDirectory
        return base.appending(path: "watch-today.json")
    }

    public static func loadFromDevice() -> WatchTodayPayload? {
        guard let data = try? Data(contentsOf: deviceURL) else { return nil }
        return try? JSONDecoder().decode(WatchTodayPayload.self, from: data)
    }

    public func saveOnDevice() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        try? data.write(to: Self.deviceURL, options: .atomic)
    }

    /// Built on the phone from the same generated, taper- and
    /// readiness-adjusted session the Today tab shows.
    @MainActor
    public static func make(athlete: Athlete, week: GeneratedWeek?) -> WatchTodayPayload {
        let calendar = Calendar.current
        let checkIn = AthleteStats.todaysCheckIn(athlete)
        let catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory())
        let session = TodayEngine.todaysWorkout(athlete: athlete, week: week, catalogue: catalogue, calendar: calendar)
        // The same gate as every start on the phone: the athlete's own version of today's workout leaves out what hurts, is too
        // hard for an area easing back in, or needs a coach, before it reaches the wrist (stage 1C).
        let check = session.map { TodayEngine.startCheck($0.items, decision: $0.decision, athlete: athlete, catalogue: catalogue) }
        let allowed: [GeneratedPlannedItem] = check.map { found in
            found.isBlocked ? [] : found.items.indices.filter { found.leftOut[$0] == nil }.map { found.items[$0] }
        } ?? []
        let items = allowed.map { item -> WatchPlanItem in
            let catalogueItem = catalogue.item(item.itemSlug)
            // The weight the athlete picked after "Too heavy" (`LiftQuestion`) counts here too: only ever lighter.
            let own = LiftQuestionStore.ownWeight(item.itemSlug)
            let last = lastWeight(athlete, slug: item.itemSlug).map { min($0, own ?? $0) }
            var planned = WatchPlanItem(
                itemSlug: item.itemSlug, name: catalogueItem?.name ?? displayName(forSlug: item.itemSlug),
                doseKind: item.dose.kind, sets: item.dose.sets, reps: item.dose.reps, seconds: item.dose.seconds,
                metres: item.dose.metres, contacts: item.dose.contacts, restSec: item.restSec,
                isDrill: catalogueItem?.kind == "drill",
                showsWeight: last != nil || LiveSet.showsWeight(kind: item.dose.kind, load: item.dose.load ?? catalogueItem?.defaultDose.load,
                                                                equipment: catalogueItem?.equipment ?? [], weightKg: 0),
                weightKg: last
            )
            planned.loads = WatchGate.areas(catalogueItem)
            if let area = TodayEngine.painProgression(catalogueItem).easing {
                planned.note = ProgressionEngine.easingNote(area, weight: (last ?? 0) > 0)
            }
            return planned
        }
        var payload = WatchTodayPayload(
            athleteId: athlete.id, appleUserId: athlete.appleUserId, birthDate: athlete.birthDate,
            sportSlug: athlete.activeSport?.sportSlug ?? "", sportName: AthleteStats.sportName(athlete),
            // No parent's OK yet (under 16 in the EU): the watch gets no token, so it can't sync either.
            sessionToken: ParentConsentStore.serverAllowed() ? (try? KeychainTokenStore().read()) : nil, day: .now,
            sessionTitle: session?.title, sessionMinutes: session?.knownMinutes, items: items,
            nextGameDate: AthleteStats.upcomingCompetitions(athlete).first?.date,
            isGameDay: athlete.competitions.contains { calendar.isDateInToday($0.date) },
            checkedInOnPhone: checkIn != nil,
            reflectedOnPhone: MindsetStore.reflection(on: .now, calendar: calendar) != nil,
            doneToday: TodayEngine.workoutDone(athlete, calendar: calendar),
            eventWord: AcademyContent.family(forSport: athlete.activeSport?.sportSlug).tokens["Event"],
            emergency: { let card = EmergencyCard.load(); return card.isEmpty ? nil : card }()
        )
        payload.firstName = athlete.displayName?.split(separator: " ").first.map(String.init)
        let event = payload.eventWord ?? "Game"
        payload.because = TodayEngine.todaysPick(athlete: athlete, week: week, catalogue: catalogue, calendar: calendar)?
            .session.decision.flatMap { PlanExplanation.because($0.reasons, event: event) }
        // B221: muscle readiness needs the gym history; the catalogue is loaded above.
        let gym: GymHistory? = catalogue.itemsBySlug.isEmpty ? nil : GymHistoryBuilder.history(athlete, catalogue: catalogue)
        payload.body = watchBody(BodyScoresStore.today(athlete, history: gym))
        payload.days = PlanStore.shared.record?.days.filter { $0.date >= calendar.startOfDay(for: .now) }
        let pushDay = PushUpStore.today()
        payload.pushUpsToday = PushUpStore.load().count(on: pushDay)
        payload.pushUpsFromWatch = PushUpStore.watchTaps(on: pushDay)
        payload.lesson = watchLesson(athlete, body: payload.body)
        payload.usesPounds = WeightUnit.current == .lb
        payload.hold = TodayEngine.trainingHold()
        payload.painAcknowledgedAt = WatchPain.acknowledged()
        payload.athleteIds = WatchPain.athletes()
        payload.painAreas = TodaysPain.areas().map(\.rawValue).sorted()
        payload.language = AppLanguage.chosen
        return payload
    }

    /// The last weight the athlete logged for this exercise (kg), from the newest session that has one.
    @MainActor
    static func lastWeight(_ athlete: Athlete, slug: String) -> Double? {
        athlete.sessions.sorted { $0.startedAt > $1.startedAt }.lazy
            .compactMap { session in session.sets.filter { $0.itemSlug == slug }.compactMap(\.weightKg).filter { $0 > 0 }.max() }
            .first
    }

    static func watchBody(_ today: BodyToday) -> WatchBody {
        WatchBody(
            recoveryPercent: today.recovery?.percent, recoveryWord: today.recovery?.band.word,
            recoveryParts: (today.recovery?.parts ?? []).map { WatchBody.Reading(name: $0.name, value: $0.value) },
            strain: today.strain.value, strainWord: today.strain.word, strainMinutes: today.strain.minutes,
            sleepLast: today.sleepLast, sleepUsual: today.sleepUsual,
            muscles: today.muscles.map { WatchBody.Muscle(label: $0.label, score: $0.score, word: $0.word) }
        )
    }

    /// The same pick Campus makes from the twin's reading and the day, kept to what fits a wrist.
    @MainActor
    static func watchLesson(_ athlete: Athlete, body: WatchBody?) -> WatchLesson? {
        let calendar = Calendar.current
        let heart = HeartStore.morning()
        let checkIn = athlete.checkIns.first { calendar.isDateInToday($0.date) }
        let learned = CampusProgress.learned(UserDefaults.standard.string(forKey: CampusProgress.learnedKey) ?? "")
        let reading = CampusRecommend.Body(lastNight: body?.sleepLast, usualNight: body?.sleepUsual, hrvLow: heart.variabilityLow,
                                           restingRaised: heart.raised, recoveryPercent: body?.recoveryPercent, strain: body?.strain)
        let day = LessonPicker.Context(
            sleepHours: checkIn?.sleepHours, sleepQuality: checkIn?.sleepQuality, soreness: checkIn?.soreness, energy: checkIn?.energy,
            daysToGame: AthleteStats.upcomingCompetitions(athlete).first.map { AthleteStats.daysUntil($0.date) },
            pain: PainStore.report() != nil, learned: learned
        )
        guard let pick = CampusRecommend.pick(body: reading, day: day), let found = LessonPicker.lesson(pick.id) else { return nil }
        let fact = CampusFacts.fact(for: pick.id)
        return WatchLesson(id: pick.id, title: found.lesson.title, reason: pick.reason, minutes: found.lesson.minutes,
                           factValue: fact?.value, factUnit: fact?.unit, factLabel: fact?.label, factSource: fact?.source,
                           takeaways: Array(found.lesson.takeaways.prefix(3)))
    }
}

/// Pain said on the Watch (stage 1C). The Watch keeps it until a plan from the phone includes it, so its own Start never
/// waits for the phone; the phone remembers the newest one it has filed. On the device only, never backed up. A report
/// belongs to the athlete whose plan was on the Watch: it is never shown to, or filed for, the next one (S3).
public enum WatchPain {
    static let areasKey = "watch.pain.areas", atKey = "watch.pain.at", acknowledgedKey = "watch.pain.acknowledged"
    static let athleteKey = "watch.pain.athlete", athletesKey = "watch.athletes"
    /// On the Watch: whose plan was here last.
    static let planAthleteKey = "watch.plan.athlete"

    /// On the Watch: another area said now. Returns when, to send along.
    public static func report(_ area: PainArea, at now: Date = .now, plan: WatchTodayPayload? = nil, _ defaults: UserDefaults = .standard) -> Double {
        let open = pending(plan, defaults)
        defaults.set(((open?.areas ?? []).union([area])).map(\.rawValue).sorted(), forKey: areasKey)
        defaults.set(now.timeIntervalSince1970, forKey: atKey)
        defaults.set(plan?.athleteId, forKey: athleteKey)
        return now.timeIntervalSince1970
    }

    /// What the phone's plan doesn't include yet.
    public static func pending(_ plan: WatchTodayPayload?, _ defaults: UserDefaults = .standard) -> WatchGate.Report? {
        guard let kept = stored(defaults), standing(kept, plan) == .open else { return nil }
        return kept
    }

    private static func stored(_ defaults: UserDefaults) -> WatchGate.Report? {
        let areas = Set((defaults.stringArray(forKey: areasKey) ?? []).compactMap(PainArea.init(rawValue:)))
        let at = defaults.double(forKey: atKey)
        guard !areas.isEmpty, at > 0 else { return nil }
        return WatchGate.Report(areas: areas, at: at, athlete: defaults.string(forKey: athleteKey))
    }

    private static func standing(_ report: WatchGate.Report, _ plan: WatchTodayPayload?) -> WatchGate.Standing {
        WatchGate.standing(report, athletes: plan.map { ($0.athleteIds ?? []) + [$0.athleteId] }, acknowledged: plan?.painAcknowledgedAt)
    }

    /// On the Watch, when a plan arrives: a report it includes, or one from an earlier athlete, is deleted for good. So is the
    /// earlier athlete's "I'm sick". `before`: whose plan it replaces.
    public static func settle(_ plan: WatchTodayPayload, before: String? = nil, _ defaults: UserDefaults = .standard) {
        if WatchGate.isNewAthlete(last: defaults.string(forKey: planAthleteKey) ?? before, athletes: (plan.athleteIds ?? []) + [plan.athleteId]) {
            for key in [IllnessStore.key, StartQuestions.key] { defaults.removeObject(forKey: key) }
        }
        defaults.set(plan.athleteId, forKey: planAthleteKey)
        guard let kept = stored(defaults), standing(kept, plan) != .open else { return }
        for key in [areasKey, atKey, athleteKey] { defaults.removeObject(forKey: key) }
    }

    /// On the Watch, around forgetting everything after a log out (`WatchClear`): pain the phone doesn't have yet.
    static func unsent(_ defaults: UserDefaults = .standard) -> WatchGate.Report? {
        let plan = WatchTodayPayload.loadFromDevice()
        return pending(plan, defaults).flatMap { WatchGate.afterLogOut($0, athlete: plan?.athleteId ?? defaults.string(forKey: planAthleteKey)) }
    }

    static func keep(_ report: WatchGate.Report, _ defaults: UserDefaults = .standard) {
        defaults.set(report.areas.map(\.rawValue).sorted(), forKey: areasKey)
        defaults.set(report.at, forKey: atKey)
        defaults.set(report.athlete, forKey: athleteKey)
    }

    // MARK: Whose Watch (on the phone)

    public static func athletes(_ defaults: UserDefaults = .standard) -> [String]? { defaults.stringArray(forKey: athletesKey) }

    /// The athlete who is here now; a guest who signs in keeps the earlier id beside the new one.
    public static func setAthlete(_ id: String, _ defaults: UserDefaults = .standard) {
        let known = athletes(defaults) ?? []
        if !known.contains(id) { defaults.set(Array((known + [id]).suffix(10)), forKey: athletesKey) }
    }

    /// After log out or delete: nobody is here, so nothing from the Watch is filed until the next athlete's plan is made.
    public static func forgetAthletes(_ defaults: UserDefaults = .standard) { defaults.set([String](), forKey: athletesKey) }

    public static func start(_ plan: WatchTodayPayload, _ defaults: UserDefaults = .standard) -> WatchGate.Start {
        let open = pending(plan, defaults)
        #if os(watchOS)
        // F063: "sick or told to rest" said on this Watch counts here at once, until a plan from the phone includes it.
        if !(plan.isForToday && plan.checkedInOnPhone), IllnessStore.answer() == .yes {
            var facts = PlanningContext()
            facts.illness = .yes
            if let hold = TrainingGate.hold(PlanningRules.evaluate(facts), sickToday: false) {
                return WatchGate.Start(leftOut: [], blocked: hold.explanation)
            }
        }
        #endif
        return WatchGate.start(loads: plan.items.map(\.loads), hold: plan.isForToday ? plan.hold : nil, reported: open?.areas ?? [],
                               reportedAt: open?.at, acknowledged: plan.painAcknowledgedAt)
    }

    /// On the phone: whether this report is new. One that was already filed is never filed twice, so pain the athlete has
    /// since said is gone doesn't come back from a late copy.
    public static func acknowledge(_ at: Double, _ defaults: UserDefaults = .standard) -> Bool {
        guard at > defaults.double(forKey: acknowledgedKey) else { return false }
        defaults.set(at, forKey: acknowledgedKey)
        return true
    }

    public static func acknowledged(_ defaults: UserDefaults = .standard) -> Double? {
        let at = defaults.double(forKey: acknowledgedKey)
        return at > 0 ? at : nil
    }
}
