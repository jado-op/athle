import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Serious bugs that were corrected in December and had no test, or only half of one (docs/technical-excellence/REGRESSION.md).
/// Each test is named after the bug it keeps away. They check the rule behind a screen, never the screen itself.
final class CorrectedBugsTests: XCTestCase {
    private static let library: Catalogue = {
        let dist = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "content/dist")
        let fallback = URL(fileURLWithPath: ProcessInfo.processInfo.environment["AOS_CONTENT_DIST"] ?? "/root/fitness/content/dist")
        return CatalogueLoader.load(from: FileManager.default.fileExists(atPath: dist.path) ? dist : fallback)
    }()

    private func item(_ slug: String, _ order: Int, sets: Int = 3) -> GeneratedPlannedItem {
        GeneratedPlannedItem(itemSlug: slug, order: order, dose: Dose(kind: "reps", sets: sets, reps: 8), restSec: 60, rationale: "", quality: "")
    }

    private func actions(_ card: NowCard) -> [NowCard.Action] { (card.buttons + [card.link].compactMap { $0 }).map(\.action) }

    // MARK: Home

    /// "Check in" did nothing (B001), or led to a page without a check-in when sick or away (B002).
    func testB001B002TheCheckInButtonAlwaysOpensTheCheckIn() {
        var offered = 0
        for status in [DayFacts.Status.normal, .sick, .paused, .travel, .holiday] {
            for minute in stride(from: 0, to: 24 * 60, by: 30) {
                for (usual, sore) in [(false, false), (true, false), (false, true)] {
                    var facts = DayFacts(minute: minute)
                    facts.status = status
                    facts.usualDayKnown = usual
                    if sore { facts.pain = .init(open: [.knee]) }
                    let card = NowCard.decide(facts)
                    for choice in card.buttons + [card.link].compactMap({ $0 }) where choice.label == "Check in" {
                        XCTAssertEqual(choice.action, .checkIn, "\(status) at \(minute)")
                        offered += 1
                    }
                    if card.state == .checkIn {
                        XCTAssertEqual(card.buttons.map(\.action), [usual ? .normalDay : .checkIn], "\(status) at \(minute)")
                    }
                    if status == .sick || status == .paused {
                        XCTAssertFalse(actions(card).contains(.checkIn), "\(status) at \(minute)")
                        // By day the card still leads somewhere.
                        if minute >= NowCard.nightEnd { XCTAssertTrue(actions(card).contains(status == .sick ? .feelBetter : .headInjury), "\(status) at \(minute)") }
                    }
                }
            }
        }
        XCTAssertGreaterThan(offered, 0, "a morning without a check-in offers it")
    }

    // MARK: Check-in

    /// "You're feeling good, train as planned" right after "I'm ill". Good answers alone do say that, so the illness rule has
    /// to rank above it: the result page shows the rule's sentence instead once the decision is above `modifyOptionalWork`.
    func testB067IllnessOutranksGoodAnswers() throws {
        let good = MorningAnswers(sleepQuality: 5, sleepHours: 9, energy: 5, soreness: 1, stress: 1)
        XCTAssertEqual(ReadinessRule.readiness(answers: good, personalBand: nil, pain: nil, yesterday: nil)?.level, .normal)
        var context = PlanningContext()
        context.checkedInToday = true
        XCTAssertFalse(PlanningRules.evaluate(context).decision > .modifyOptionalWork, "a healthy day keeps the good sentence")
        context.illness = .yes
        let ruling = PlanningRules.evaluate(context)
        XCTAssertGreaterThan(ruling.decision, .modifyOptionalWork)
        XCTAssertFalse(try XCTUnwrap(ruling.explanation).isEmpty)
        // Home after it: rest, and nothing that starts a workout.
        var facts = DayFacts(minute: 10 * 60)
        facts.checkedIn = true
        facts.illness = .yes
        facts.workout = .init(title: "Upper body", minutes: 30)
        XCTAssertFalse(actions(NowCard.decide(facts)).contains(.start))
    }

    // MARK: Live workout

    /// Everything else is done and one exercise was skipped: going back to it opens it, instead of "Every set done."
    func testB073TheLastSkippedExerciseCanStillBeDone() {
        var queue = LiveQueue(items: [item("push-up", 0, sets: 1), item("goblet-squat", 1), item("split-squat", 2, sets: 1)])
        queue.skip(1)
        queue.log(0)
        queue.log(2)
        XCTAssertTrue(queue.allClosed)
        XCTAssertTrue(queue.select(1))
        XCTAssertFalse(queue.allClosed)
        XCTAssertEqual(queue.current?.item.itemSlug, "goblet-squat")
        XCTAssertEqual(queue.current?.isClosed, false)
    }

    /// A workout carried on keeps what is left of it, also when it isn't the one Home offers today.
    func testB074ResumeKeepsTheRestOfTheWorkout() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "CorrectedBugsTests.resume"))
        defaults.removePersistentDomain(forName: "CorrectedBugsTests.resume")
        let items = [item("push-up", 0), item("goblet-squat", 1), item("split-squat", 2), item("plank", 3)]
        OpenWorkoutStore.save(OpenWorkout(sessionID: "mine", title: "My own", items: items, skipped: [1], lastActive: .now), defaults)
        let open = try XCTUnwrap(OpenWorkoutStore.load(sessionID: "mine", defaults)).resumed(at: .now)
        // As LiveSessionView.start builds it: one exercise is logged, three were never touched.
        let queue = LiveQueue(items: open.items, skipped: Set(open.skipped), logged: ["push-up": 3])
        XCTAssertEqual(queue.items.map(\.itemSlug), ["push-up", "goblet-squat", "split-squat", "plank"])
        XCTAssertEqual(queue.current?.item.itemSlug, "split-squat")
        XCTAssertEqual(queue.skippedPositions, [1])
        XCTAssertEqual(queue.totalLogged, 3)
    }

    // MARK: Head injury and illness

    /// A head injury or a sick day holds every workout, whoever made it.
    func testB090NoWorkoutStartsWhilePausedOrSick() {
        var head = PlanningContext()
        head.trainingPausedAfterHeadInjury = true
        let holds = [TrainingGate.hold(PlanningRules.evaluate(head), sickToday: false),
                     TrainingGate.hold(PlanningRules.evaluate(PlanningContext()), sickToday: true)]
        for hold in holds {
            XCTAssertNotNil(hold)
            for source in [WorkoutSource.engine, .own, .coach] {
                for type in [SessionType?.none, .gymDevelopment, .conditioning, .mobility, .recovery, .travel, .afterPractice] {
                    for slug in ["push-up", "goblet-squat", "cat-camel"] {
                        XCTAssertTrue(TrainingGate.check([item(slug, 0)], type: type, source: source, hold: hold, hurting: [], easing: [:], age: 17,
                                                         trainsUnderCoach: true, done: [], catalogue: Self.library).isBlocked,
                                      "\(source.rawValue) \(type?.rawValue ?? "any") \(slug)")
                    }
                }
            }
        }
    }

    /// One Save in "What kind of day is it?" lifted the pause. Now the sheet has no rows at all, and Home's card leads only to the
    /// head injury page. (That the store refuses too is `SafetyGateTests.testAHeadInjuryHoldsUntilItIsLiftedAndThenLetsGo`, Mac.)
    func testB150NothingOnTheDayLiftsAHeadInjuryPause() {
        for flags in 0..<32 {
            XCTAssertEqual(ChangeToday.rows(status: .paused, ill: flags & 1 > 0, cantTrain: flags & 2 > 0, workoutPending: flags & 4 > 0,
                                            held: flags & 8 > 0, over: flags & 16 > 0), [])
        }
        for minute in stride(from: 0, to: 24 * 60, by: 30) {
            var facts = DayFacts(minute: minute)
            facts.status = .paused
            facts.workout = .init(title: "Upper body", minutes: 30)
            XCTAssertEqual(actions(NowCard.decide(facts)), [.headInjury], "at \(minute)")
        }
    }

    // MARK: Pain

    /// The mobility session loaded the sore knee: deep squats and lunges held as a stretch, because their muscles say "adductors".
    /// The positions are written out here on purpose. Asking `PainFilter` would only repeat its own answer.
    func testN074NoKindOfSessionPutsASoreKneeUnderABentLeg() throws {
        try XCTSkipIf(Self.library.itemsBySlug.isEmpty, "content/dist isn't built here")
        let positions = ["squat", "lunge", "couch-stretch", "pigeon", "knee-to-wall", "worlds-greatest-stretch"]
        let kit: Set<String> = ["dumbbell", "band", "bench", "pull-up-bar", "box", "wall", "foam-roller", "mini-band"]
        var inMobilityWithoutPain = 0, checked = 0
        for sport in ["soccer", "basketball", "volleyball"] {
            let info = Self.library.sportsBySlug[sport]
            func bent(_ kind: SessionType, _ pain: Set<PainArea>, _ seed: Int) -> [String] {
                let day = TrainingDay(date: Date(timeIntervalSince1970: 1_790_000_000 + Double(seed) * 86_400), phase: .offSeason, age: 17, experience: .experienced,
                                      demands: SportDemandsTable.demands(sport: info, position: nil), readiness: .normal, painAreas: pain, plannedGymDay: true)
                let athlete = AthleteKit(catalogue: Self.library, sport: info, positionSlug: nil, equipment: kit, seed: "corrected-\(seed)")
                let items = SessionBuilder.build(SessionPlanner.decide(day, requested: kind), day: day, kit: athlete).items.compactMap { Self.library.item($0.itemSlug) }
                checked += items.count
                return items.filter { item in positions.contains { "\(item.slug) \(item.startPose) \(item.endPose)".contains($0) } }.map(\.slug)
            }
            for seed in 0..<4 {
                inMobilityWithoutPain += bent(.mobility, [], seed).count
                for kind in [SessionType.mobility, .recovery, .afterPractice, .travel, .gymDevelopment] {
                    XCTAssertEqual(bent(kind, [.knee], seed), [], "\(sport) \(kind.rawValue), seed \(seed)")
                }
            }
        }
        XCTAssertGreaterThan(checked, 0, "the library is there")
        XCTAssertGreaterThan(inMobilityWithoutPain, 0, "without pain the mobility session does use these positions, so the check above means something")
    }

    /// Pain without a body part was dropped without a word.
    func testF189PainWithoutAPlaceIsNeverDropped() {
        func parse(_ text: String) -> TellParser.Result { TellParser.parse(text, now: Date(timeIntervalSince1970: 1_797_430_000), calendar: .current, locale: Locale(identifier: "en_US")) }
        for text in ["It hurts", "I got injured", "everything hurts", "Es tut weh"] {
            let read = parse(text)
            XCTAssertNotNil(read.safety, text)
            XCTAssertTrue(read.asks.contains { if case .painPlace = $0 { true } else { false } }, "\(text): asks where")
        }
        for text in ["I fainted", "I can't breathe", "I have chest pain"] {
            XCTAssertEqual(parse(text).safety, TellSafety.emergency, text)
        }
    }
}
