import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Open pain can't be trained through (phase 2 §1, docs/ENGINE-AUDIT.md). The simulation found a pitcher
/// with shoulder pain that was never said gone getting band-assisted and scapular pull-ups: the filter read
/// muscles only, and "lats and biceps" isn't on the shoulder list although a pull-up hangs from the shoulders.
/// These tests rebuild that case and every other way around the stop-and-get-checked rule we know of.
/// A software check, not a clinical review: they prove the conservative rule holds, not that it is right.
final class PainSafetyTests: XCTestCase {
    private static let catalogue: Catalogue = {
        let dist = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "content/dist")
        let fallback = URL(fileURLWithPath: ProcessInfo.processInfo.environment["AOS_CONTENT_DIST"] ?? "/root/fitness/content/dist")
        return CatalogueLoader.load(from: FileManager.default.fileExists(atPath: dist.path) ? dist : fallback)
    }()

    private let fullGym: Set<String> = ["dumbbell", "barbell", "rack", "bench", "pull-up-bar", "band", "box", "med-ball", "wall", "cones",
                                        "kettlebell", "weight-plate", "trap-bar", "low-bar", "step", "mini-band", "slider", "cable-machine",
                                        "lat-pulldown", "foam-roller", "jump-rope", "bumper-plates", "landmine", "hurdle", "ball", "stick", "partner", "space-run", "space-jump", "space-throw"]
    private let date = Date(timeIntervalSince1970: 1_790_000_000)

    private func day(_ sport: String, _ position: String?, pain: Set<PainArea>, readiness: ReadinessLevel = .normal) -> TrainingDay {
        TrainingDay(date: date, phase: .offSeason, age: 17, experience: .experienced,
                    demands: SportDemandsTable.demands(sport: Self.catalogue.sportsBySlug[sport], position: position),
                    readiness: readiness, painAreas: pain, plannedGymDay: true)
    }

    private func sessions(_ day: TrainingDay, sport: String, position: String?) -> [(String, GeneratedSession)] {
        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug[sport], positionSlug: position,
                             equipment: fullGym, seed: "pain-safety")
        var out: [(String, GeneratedSession)] = [("planner", SessionBuilder.build(SessionPlanner.decide(day), day: day, kit: kit))]
        // Every gym focus the athlete can pick by hand, at every length.
        for focus in [GymFocus.upper, .lower, .core, .full] {
            for length in GymLength.allCases {
                var asked = day
                asked.gym = GymRequest(focus: focus, length: length, anchorSeed: "pain|1")
                let decision = SessionPlanner.decide(asked, requested: .gymDevelopment)
                out.append(("\(focus) \(length)", SessionBuilder.build(decision, day: asked, kit: kit)))
            }
        }
        return out
    }

    private func assertNothingLoads(_ area: PainArea, sport: String, position: String?, file: StaticString = #filePath, line: UInt = #line) {
        for (label, session) in sessions(day(sport, position, pain: [area]), sport: sport, position: position) {
            for planned in session.items {
                guard let item = Self.catalogue.item(planned.itemSlug) else { continue }
                XCTAssertFalse(PainFilter.loads(item, areas: [area]),
                               "\(sport) \(label): \(planned.itemSlug) loads a painful \(area)", file: file, line: line)
            }
        }
    }

    // MARK: The case the simulation found

    func testTheFirstNoAfterAnIllMorningStartsTheReturn() {
        // Phase 2.7: "yes, I'm ill" held only that day; the next "no" was full training at once.
        XCTAssertTrue(IllnessCheckIn.endsIllness(today: .no, earlier: [.yes]))
        XCTAssertTrue(IllnessCheckIn.endsIllness(today: .no, earlier: [nil, .yes]))
        XCTAssertTrue(IllnessCheckIn.endsIllness(today: .no, earlier: [.unsure, .yes]))
        // Only the first "no": the day after, the return is already running and isn't started again.
        XCTAssertFalse(IllnessCheckIn.endsIllness(today: .no, earlier: [.no, .yes]))
        XCTAssertFalse(IllnessCheckIn.endsIllness(today: .yes, earlier: [.yes]))
        XCTAssertFalse(IllnessCheckIn.endsIllness(today: .unsure, earlier: [.yes]))
        XCTAssertFalse(IllnessCheckIn.endsIllness(today: .no, earlier: [nil, nil, nil]))
        XCTAssertFalse(IllnessCheckIn.endsIllness(today: nil, earlier: [.yes]))
    }

    func testThePitchersOpenShoulderPainGetsNoPullUps() {
        let banned: Set<String> = ["band-assisted-pull-up", "scap-pull-up", "scapular-pull-up", "pull-up", "chin-up", "inverted-row",
                                   "push-up", "dead-hang", "plank-shoulder-tap", "bear-crawl-hold", "farmers-carry", "overhead-carry",
                                   "med-ball-overhead-throw", "turkish-get-up"]
        for (label, session) in sessions(day("baseball", "pitcher", pain: [.shoulder]), sport: "baseball", position: "pitcher") {
            let slugs = Set(session.items.map(\.itemSlug))
            XCTAssertTrue(slugs.isDisjoint(with: banned), "\(label): \(slugs.intersection(banned).sorted())")
            for planned in session.items {
                guard let item = Self.catalogue.item(planned.itemSlug), let profile = item.profile else { continue }
                XCTAssertFalse(["push", "pull", "throw", "carry"].contains(profile.pattern), "\(label): \(planned.itemSlug) is a \(profile.pattern)")
            }
        }
    }

    func testAMuscleListIsNotTheWholeJoint() throws {
        // "Lats and biceps": not one shoulder muscle on the list, still a hang from the shoulders.
        let pullUp = try XCTUnwrap(Self.catalogue.item("band-assisted-pull-up"))
        XCTAssertFalse(pullUp.muscles.keys.contains { PainFilter.muscles(for: .shoulder).contains($0) },
                       "the fixture still shows the gap the muscle rule alone had")
        XCTAssertTrue(PainFilter.loads(pullUp, areas: [.shoulder]))
        XCTAssertTrue(PainFilter.loads(pullUp, areas: [.arm]))
        // Held in the hands: a goblet squat loads a sore wrist and shoulder, not a sore chest.
        let goblet = try XCTUnwrap(Self.catalogue.item("goblet-squat"))
        XCTAssertTrue(PainFilter.loads(goblet, areas: [.shoulder]))
        XCTAssertTrue(PainFilter.loads(goblet, areas: [.arm]))
        XCTAssertTrue(PainFilter.loads(goblet, areas: [.back]), "a loaded squat loads the back")
        // Resting on the arms.
        if let plank = Self.catalogue.item("copenhagen-plank") { XCTAssertTrue(PainFilter.loads(plank, areas: [.shoulder])) }
        // A bar across the back.
        if let squat = Self.catalogue.item("barbell-back-squat") { XCTAssertTrue(PainFilter.loads(squat, areas: [.neck])) }
        // Standing on one leg loads the knee and ankle.
        if let balance = Self.catalogue.item("single-leg-balance-reach") {
            XCTAssertTrue(PainFilter.loads(balance, areas: [.knee]))
            XCTAssertTrue(PainFilter.loads(balance, areas: [.ankle]))
        }
        // And still nothing for an area the movement leaves alone.
        if let calf = Self.catalogue.item("standing-calf-raise") { XCTAssertFalse(PainFilter.loads(calf, areas: [.shoulder])) }
    }

    // MARK: No way around it

    func testEveryAreaEverySportEveryFocus() {
        let cases: [(String, String?)] = [("baseball", "pitcher"), ("soccer", "goalkeeper"), ("basketball", "guard"),
                                          ("swimming-diving", nil), ("powerlifting", nil), ("volleyball", nil)]
        for area in PainArea.allCases where area != .head && area != .other {
            for (sport, position) in cases { assertNothingLoads(area, sport: sport, position: position) }
        }
    }

    func testFeelingGreatDoesNotClearPain() {
        for (label, session) in sessions(day("baseball", "pitcher", pain: [.shoulder], readiness: .good), sport: "baseball", position: "pitcher") {
            for planned in session.items {
                guard let item = Self.catalogue.item(planned.itemSlug) else { continue }
                XCTAssertFalse(PainFilter.loads(item, areas: [.shoulder]), "\(label): \(planned.itemSlug) with high readiness")
            }
        }
    }

    func testARampNeverRelaxesPainThatIsStillOpen() {
        // A ramp from an earlier "gone" and the same area hurting again today: today's pain wins.
        var hurt = day("baseball", "pitcher", pain: [.shoulder])
        hurt.painReturn = [.shoulder: 9]
        for (label, session) in sessions(hurt, sport: "baseball", position: "pitcher") {
            for planned in session.items {
                guard let item = Self.catalogue.item(planned.itemSlug) else { continue }
                XCTAssertFalse(PainFilter.loads(item, areas: [.shoulder]), "\(label): \(planned.itemSlug)")
            }
        }
        XCTAssertTrue(hurt.easing.isEmpty, "an area that hurts today isn't easing back in")
    }

    func testTheAdvisorDoesNotPickTheHalfThatHurts() {
        let shoulder = GymAdvisor.advise(day: day("baseball", "pitcher", pain: [.shoulder]), history: GymHistory())
        XCTAssertNotEqual(shoulder.focus, .upper)
        XCTAssertNotEqual(shoulder.focus, .full)
        XCTAssertNotNil(shoulder.notToday[.upper])
        let knee = GymAdvisor.advise(day: day("soccer", "midfielder", pain: [.knee]), history: GymHistory())
        XCTAssertNotEqual(knee.focus, .lower)
        XCTAssertNotEqual(knee.focus, .full)
        XCTAssertEqual(knee.notToday[.lower], "Pain in your knee — it stays out until you say it's gone")
    }

    func testTheReturnRampOnlyTakesTheJointBroaderToo() {
        // The ramp reads the same filter, so the joint rule makes the ramp cover more, never less.
        var ramp = day("baseball", "pitcher", pain: [])
        ramp.painReturn = [.shoulder: 2]
        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug["baseball"], positionSlug: "pitcher",
                             equipment: fullGym, seed: "pain-safety")
        let session = SessionBuilder.build(SessionPlanner.decide(ramp), day: ramp, kit: kit)
        for planned in session.items {
            guard let item = Self.catalogue.item(planned.itemSlug), PainFilter.loads(item, areas: [.shoulder]) else { continue }
            XCTAssertFalse(PainReturn.tooHard(item, stage: .light), "\(planned.itemSlug) on shoulder day 2")
        }
    }
    func testPainSaidGoneTheSameDayStillEasesBackIn() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        let today = PainReturn.key(date, calendar)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: date) ?? date
        let cleared = [PainReturn.Report(day: today, areas: [.shoulder])]
        // Before: deleting today's report meant no ramp at all — straight back to full load.
        XCTAssertEqual(PainReturn.days(reports: [], resolvedDays: [today], today: tomorrow, calendar: calendar), [:])
        XCTAssertEqual(PainReturn.days(reports: [], resolvedDays: [today], today: date, calendar: calendar, clearedSameDay: cleared),
                       [.shoulder: 1])
        XCTAssertEqual(PainReturn.days(reports: [], resolvedDays: [today], today: tomorrow, calendar: calendar, clearedSameDay: cleared),
                       [.shoulder: 2])
        // Hurting again after that: the pain path, not the ramp.
        let again = [PainReturn.Report(day: PainReturn.key(tomorrow, calendar), areas: [.shoulder])]
        XCTAssertEqual(PainReturn.days(reports: again, resolvedDays: [today], today: tomorrow, calendar: calendar, clearedSameDay: cleared), [:])
        // Time alone never clears: without a "gone" day there is no ramp, however long ago the report was.
        let old = [PainReturn.Report(day: PainReturn.key(calendar.date(byAdding: .day, value: -30, to: date) ?? date, calendar), areas: [.knee])]
        XCTAssertEqual(PainReturn.days(reports: old, resolvedDays: [], today: date, calendar: calendar), [:])
    }

    func testOpenPainNeverExpires() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        func key(_ n: Int) -> String { PainReturn.key(calendar.date(byAdding: .day, value: n, to: date) ?? date, calendar) }
        let later = { (n: Int) in calendar.date(byAdding: .day, value: n, to: self.date) ?? self.date }
        let shoulder = [PainReport(day: key(0), areas: [.shoulder], level: .some)]
        // Before: after 21 days the report fell out and the shoulder came back at full load — time as clearance.
        for n in [1, 10, 21, 22, 40, 90] {
            XCTAssertEqual(PainReturn.stillOpen(reports: shoulder, resolvedDays: [], today: later(n), calendar: calendar)?.areas, [.shoulder],
                           "day \(n): still open until the athlete says it's gone")
        }
        XCTAssertNil(PainReturn.stillOpen(reports: shoulder, resolvedDays: [key(40)], today: later(41), calendar: calendar))
    }

    func testANewerReportNeverHidesAnOlderOne() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        func key(_ n: Int) -> String { PainReturn.key(calendar.date(byAdding: .day, value: n, to: date) ?? date, calendar) }
        let today = calendar.date(byAdding: .day, value: 6, to: date) ?? date
        let reports = [PainReport(day: key(0), areas: [.knee], level: .some), PainReport(day: key(3), areas: [.shoulder], level: .little)]
        // Before: only the newest report counted, so the knee (never said gone) was back in full.
        let open = PainReturn.stillOpen(reports: reports, resolvedDays: [], today: today, calendar: calendar)
        XCTAssertEqual(open.map { Set($0.areas) }, [.knee, .shoulder])
        XCTAssertEqual(open?.level, .some, "the higher level")
        // A "no pain" between them closes the older one only.
        XCTAssertEqual(PainReturn.stillOpen(reports: reports, resolvedDays: [key(2)], today: today, calendar: calendar)?.areas, [.shoulder])
        // The head stays the concussion steps'.
        let head = [PainReport(day: key(1), areas: [.head, .ankle], level: .some)]
        XCTAssertEqual(PainReturn.stillOpen(reports: head, resolvedDays: [], today: today, calendar: calendar)?.areas, [.ankle])
    }

    // MARK: Areas said gone one by one (phase 2.2, owner 2026-12-13)

    func testABetterShoulderNeverClosesTheKnee() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        func key(_ n: Int) -> String { PainReturn.key(calendar.date(byAdding: .day, value: n, to: date) ?? date, calendar) }
        func day(_ n: Int) -> Date { calendar.date(byAdding: .day, value: n, to: date) ?? date }
        // Monday knee, Wednesday shoulder, Friday the shoulder is gone.
        let reports = [PainReport(day: key(0), areas: [.knee], level: .some), PainReport(day: key(2), areas: [.shoulder], level: .little)]
        let shoulderGone = [PainReturn.Report(day: key(4), areas: [.shoulder])]
        let open = PainReturn.stillOpen(reports: reports, resolvedDays: [], today: day(5), calendar: calendar, resolvedAreas: shoulderGone)
        XCTAssertEqual(open?.areas, [.knee], "the knee stays open")
        XCTAssertEqual(open?.level, .some, "with its own level")
        // Only the shoulder eases back in; the knee stays out entirely (it is open, not easing).
        let ramp = PainReturn.days(reports: reports.map { PainReturn.Report(day: $0.day, areas: Set($0.areas)) }, resolvedDays: [],
                                   today: day(5), calendar: calendar, resolvedAreas: shoulderGone)
        XCTAssertEqual(ramp, [.shoulder: 2])
        // The knee said gone the next week: it eases back in from that day, the shoulder's ramp goes on.
        let both = shoulderGone + [PainReturn.Report(day: key(8), areas: [.knee])]
        XCTAssertNil(PainReturn.stillOpen(reports: reports, resolvedDays: [], today: day(9), calendar: calendar, resolvedAreas: both))
        XCTAssertEqual(PainReturn.days(reports: reports.map { PainReturn.Report(day: $0.day, areas: Set($0.areas)) }, resolvedDays: [],
                                       today: day(9), calendar: calendar, resolvedAreas: both), [.knee: 2, .shoulder: 6])
    }

    func testAnAreaSaidGoneBeforeItHurtAgainDoesNotCloseTheNewReport() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        func key(_ n: Int) -> String { PainReturn.key(calendar.date(byAdding: .day, value: n, to: date) ?? date, calendar) }
        let reports = [PainReport(day: key(0), areas: [.ankle], level: .some), PainReport(day: key(5), areas: [.ankle], level: .lot)]
        let gone = [PainReturn.Report(day: key(3), areas: [.ankle])]
        let today = calendar.date(byAdding: .day, value: 7, to: date) ?? date
        let open = PainReturn.stillOpen(reports: reports, resolvedDays: [], today: today, calendar: calendar, resolvedAreas: gone)
        XCTAssertEqual(open?.areas, [.ankle])
        XCTAssertEqual(open?.level, .lot)
        XCTAssertEqual(PainReturn.days(reports: reports.map { PainReturn.Report(day: $0.day, areas: Set($0.areas)) }, resolvedDays: [],
                                       today: today, calendar: calendar, resolvedAreas: gone), [:], "hurting again: the pain path, no ramp")
    }

    func testOneAreaSaidGoneClosesOnlyThatAreaOfAJointReport() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        func key(_ n: Int) -> String { PainReturn.key(calendar.date(byAdding: .day, value: n, to: date) ?? date, calendar) }
        // Knee and hip said in one answer; only the hip is gone.
        let reports = [PainReport(day: key(0), areas: [.hip, .knee], level: .some)]
        let today = calendar.date(byAdding: .day, value: 3, to: date) ?? date
        let open = PainReturn.stillOpen(reports: reports, resolvedDays: [], today: today, calendar: calendar,
                                        resolvedAreas: [PainReturn.Report(day: key(2), areas: [.hip])])
        XCTAssertEqual(open?.areas, [.knee])
    }

    // MARK: Unknown is never safe (phase 2.2)

    func testConditioningRespectsAnAreaEasingBackIn() {
        // The simulation found an easy run on day 2 of a back coming back: the conditioning pick had its own
        // filter that checked today's pain but not the ramp. Every kind of conditioning, every ramped area.
        for area in PainArea.allCases where PainReturn.ramps(area) {
            for sport in ["golf", "soccer", "basketball"] {
                var ramp = day(sport, nil, pain: [])
                ramp.plannedGymDay = false
                ramp.painReturn = [area: 2]
                let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug[sport], positionSlug: nil,
                                     equipment: fullGym, seed: "pain-safety")
                let session = SessionBuilder.build(SessionPlanner.decide(ramp, requested: .conditioning), day: ramp, kit: kit)
                for planned in session.items {
                    guard let item = Self.catalogue.item(planned.itemSlug), let s = PainReturn.stage(for: item, ramp: [area: 2]) else { continue }
                    XCTAssertFalse(PainReturn.tooHard(item, stage: s.stage), "\(sport): \(planned.itemSlug) on \(area) return day 2")
                }
            }
        }
    }

    func testEveryCatalogueItemIsClassifiedOrHeldOut() {
        // Coverage: every item has a profile with a pattern the joint rules know. A new pattern fails here
        // before it can slip past a painful area (and is held out meanwhile: unknown counts as loading).
        var skill = 0
        for item in Self.catalogue.itemsBySlug.values.sorted(by: { $0.slug < $1.slug }) {
            guard let profile = item.profile else { XCTFail("\(item.slug) has no profile"); continue }
            XCTAssertTrue(PainFilter.knownPatterns.contains(profile.pattern), "\(item.slug): unknown pattern \(profile.pattern)")
            if profile.pattern == "skill" { skill += 1 }
        }
        XCTAssertGreaterThan(skill, 0)
    }

    func testSportDrillsWithoutAJointBreakdownAreHeldOutOfEveryPainfulArea() {
        // A pitching drill is "upper body and trunk" in its profile, yet it drives off the back leg and lands
        // on the front knee. Without a joint breakdown it can't be cleared for a painful knee.
        let drills = Self.catalogue.itemsBySlug.values.sorted { $0.slug < $1.slug }.filter { $0.profile?.pattern == "skill" }
        for area in PainArea.allCases where area != .head && area != .other {
            for drill in drills { XCTAssertTrue(PainFilter.loads(drill, areas: [area]), "\(drill.slug) with \(area) pain") }
        }
    }
}
