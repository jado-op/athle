import SwiftData
import XCTest

/// Project 1: "Tell ATHLE once. See what changes. Try it before you decide." The journeys of the brief that a test can
/// make, on the production stores and planner with the real exercise library. Synthetic athletes only. Practice is every day
/// but yesterday's weekday, so no result depends on the weekday the test runs on and nobody is due a day off.
@MainActor
final class DayChangesTests: XCTestCase {
    private var saved: [String: Any] = [:]
    private var packs: URL?
    /// The days whose reminders were taken off the phone.
    private var cancelled: [Date] = []
    private var cancelReminders: (([Date]) -> Void)?
    private let calendar = Calendar.current

    override func setUp() async throws {
        saved = UserDefaults.standard.dictionaryRepresentation().filter { Self.mine($0.key) }
        for key in saved.keys { UserDefaults.standard.removeObject(forKey: key) }
        cancelled = []
        cancelReminders = DayChanges.cancelReminders
        DayChanges.cancelReminders = { [weak self] in self?.cancelled += $0 }
    }

    override func tearDown() async throws {
        for key in UserDefaults.standard.dictionaryRepresentation().keys where Self.mine(key) { UserDefaults.standard.removeObject(forKey: key) }
        for (key, value) in saved { UserDefaults.standard.set(value, forKey: key) }
        if let cancelReminders { DayChanges.cancelReminders = cancelReminders }
        if let packs { try? FileManager.default.removeItem(at: packs) }
        packs = nil
    }

    private nonisolated static func mine(_ key: String) -> Bool {
        ["schedule.", "calendar", "profile.", "safety.", "progress.", "mindset.", "academyTwin.", "health.", "sleep.", "season.",
         "checkin.", "openWorkout", "dayStatus", "gym.", "day.", "context.", "plan.", "workout."].contains { key.hasPrefix($0) }
    }

    /// Everything the app has stored, so "nothing was saved" means nothing at all and not only the keys this test thought of.
    private func stored() -> NSDictionary {
        NSDictionary(dictionary: UserDefaults.standard.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "") ?? [:])
    }

    private static var kept: [ModelContext] = []
    private func athlete(_ sport: String = "soccer") throws -> Athlete {
        let context = ModelContext(try AthleteStore.makeContainer(inMemory: true))
        let athlete = Athlete(appleUserId: "changes-\(sport)", birthDate: calendar.date(byAdding: .year, value: -17, to: .now)!)
        athlete.equipmentAvailable = ["barbell", "dumbbell", "bench", "band", "kettlebell", "pull-up-bar"]
        // Two months here: the first days after joining have their own, gentler rules (`StarterRules`), tested elsewhere.
        athlete.createdAt = day(-60)
        context.insert(athlete)
        let season = SeasonDefaults.dates(for: allSportsBySlug[sport]!, now: .now)
        context.insert(AthleteSport(sportSlug: sport, seasonStart: season.start, seasonEnd: season.end, isPrimary: true, athlete: athlete))
        try context.save()
        TrainingExperience.saved = .experienced
        PracticeSchedule.weekdays = Set(1...7).subtracting([calendar.component(.weekday, from: day(-1))])
        Self.kept.append(context)
        return athlete
    }

    private var dist: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "content/dist")
    }
    private func library() throws -> Catalogue {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: dist.path), "content/dist isn't built")
        return CatalogueLoader.load(from: dist)
    }
    /// The same library where the app itself looks for it (the Watch and the plan of record load it from there).
    private func installedLibrary() throws -> Catalogue {
        _ = try library()
        let folder = AppConfig.packsDirectory()
        if !FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.copyItem(at: dist, to: folder)
            packs = folder
        }
        return CatalogueLoader.load(from: folder)
    }

    private func day(_ offset: Int) -> Date { calendar.startOfDay(for: calendar.date(byAdding: .day, value: offset, to: .now)!) }
    /// The scenario of the brief: practice is off, 25 minutes, no gym.
    private func brief(on offset: Int = 0) -> [DayChange] {
        [DayChange(.practice(on: false), day: day(offset)), DayChange(.minutes(25), day: day(offset)), DayChange(.noGym, day: day(offset))]
    }
    private func plan(_ athlete: Athlete, _ library: Catalogue) -> PlanSnapshot {
        DayChanges.snapshot(PlanStore.work(out: athlete, catalogue: library), athlete: athlete, catalogue: library)
    }
    private func told(_ kind: ContextKind, on date: Date) -> [AthleteContextEvent] {
        AthleteContextStore.all.filter { $0.status == .open && $0.kind == kind && $0.covers(date, calendar: calendar) }
    }

    // MARK: 1, 3, 4, 12 · the changes themselves

    /// The live page: the plan comes before its reasons, a tried answer is remembered, and both say what a fresh look says.
    func testLivePreviewShowsThePlanFirstAndRemembersWhatWasTried() async throws {
        let library = try library(), athlete = try athlete(), before = stored()
        // The same answers each time: every answer carries when it was said.
        let tried = DayChanges.Tried(), said = brief(), one = [DayChange(.noGym, day: day(0))]
        var first: DayChanges.Preview?
        let look = await DayChanges.look(said, on: day(0), tried: tried, athlete: athlete, catalogue: library) { first = $0 }
        let live = try XCTUnwrap(look)
        let fresh = await DayChanges.preview(said, athlete: athlete, catalogue: library)
        XCTAssertEqual(first?.after, live.after, "what the athlete sees first is what they get")
        XCTAssertEqual(live, fresh)
        let again = await DayChanges.look(said, on: day(0), tried: tried, athlete: athlete, catalogue: library)
        XCTAssertEqual(again, live)
        let less = await DayChanges.look(one, on: day(0), tried: tried, athlete: athlete, catalogue: library)
        let lessFresh = await DayChanges.preview(one, athlete: athlete, catalogue: library)
        XCTAssertEqual(less, lessFresh, "a remembered plan must never stand in for another answer")
        XCTAssertEqual(stored(), before, "looking saves nothing")
    }

    /// Remembered plans never reach the saved plan: keeping checks the day itself.
    func testAPlanRememberedFromBeforeTheDayMovedIsNotKept() async throws {
        let library = try library(), athlete = try athlete(), tried = DayChanges.Tried()
        let changes = [DayChange(.minutes(25), day: day(0))]
        _ = await DayChanges.look(changes, tried: tried, athlete: athlete, catalogue: library)
        BusyDays.toggle(day(0))
        let old = await DayChanges.look(changes, tried: tried, athlete: athlete, catalogue: library)
        guard case .stale = await DayChanges.confirm(try XCTUnwrap(old), athlete: athlete, catalogue: library) else {
            return XCTFail("a plan from before the day moved was kept")
        }
        XCTAssertNil(DayChanges.last)
    }

    /// Equipment is named, so the athlete can see what was understood.
    func testEquipmentSaysWhatItIs() {
        XCTAssertTrue(DayChange(.equipment(["dumbbell"]), day: day(0)).title.contains("dumbbells"))
        XCTAssertTrue(DayChange(.equipment([]), day: day(0)).title.contains("bodyweight"))
    }

    func testPracticeOffTwentyFiveMinutesNoGymGivesAWorkoutThatFits() async throws {
        let library = try library(), athlete = try athlete()
        let shown = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        XCTAssertEqual(shown.today, .ahead)
        let workout = try XCTUnwrap(shown.after.day(.now)?.workout, "a cancelled practice left the athlete without a workout")
        XCTAssertLessThanOrEqual(workout.minutes, 28, "\"\(workout.title)\" takes \(workout.minutes) of 25 minutes")
        XCTAssertFalse(workout.needsEquipment, "no gym, but: \(workout.exercises.filter { ex in (library.item(ex.slug)?.equipment ?? []).contains { equipmentLevelByTag[$0, default: .full] != .none } }.map(\.name))")
        XCTAssertFalse(shown.changesNothing)
        for difference in shown.differences { XCTAssertNotNil(difference.cause, "\(difference.kind) has no cause") }
        let what = shown.after.day(.now)?.items.map(\.kind) ?? []
        XCTAssertFalse(what.contains(.practice), "practice is off but the day still shows it")
    }

    func testEachChangeAloneReachesThePlan() async throws {
        let library = try library(), athlete = try athlete()
        let short = await DayChanges.preview([DayChange(.minutes(15), day: day(0))], athlete: athlete, catalogue: library)
        XCTAssertLessThanOrEqual(short.after.day(.now)?.workout?.minutes ?? 0, 18)
        let empty = await DayChanges.preview([DayChange(.noGym, day: day(0))], athlete: athlete, catalogue: library)
        XCTAssertEqual(empty.after.day(.now)?.workout?.needsEquipment ?? false, false)
        let off = await DayChanges.preview([DayChange(.cantTrain, day: day(0))], athlete: athlete, catalogue: library)
        XCTAssertNil(off.after.day(.now)?.workout, "can't train, but a workout is planned")
        for shown in [short, empty, off] {
            for difference in shown.differences { XCTAssertEqual(difference.cause, .because(shown.changes[0]), "one thing said: it is the cause") }
        }
    }

    /// "No legs today": the gym workout trains something else, looked at before it is saved, and Undo brings the old one back.
    func testAnotherFocusIsSeenKeptAndTakenBack() async throws {
        let library = try library(), athlete = try athlete(), today = day(0)
        // Off-season without practice: an experienced athlete lifts Monday to Saturday, so only a Sunday has nothing to change.
        PracticeSchedule.weekdays = []
        let played = try XCTUnwrap(athlete.sports.first)
        played.seasonStart = day(120)
        played.seasonEnd = day(210)
        let usual = plan(athlete, library), before = stored()
        var seen: [GymFocus: DayChanges.Preview] = [:]
        for focus in GymFocus.choices { seen[focus] = await DayChanges.preview([DayChange(.focus(focus), day: today)], athlete: athlete, catalogue: library) }
        XCTAssertEqual(stored(), before, "looking saves nothing")
        try XCTSkipIf(calendar.component(.weekday, from: today) == 1, "Sunday: no gym workout to change")
        for (focus, shown) in seen { XCTAssertEqual(shown.after.day(today)?.workout?.focus, focus) }
        func legs(_ focus: GymFocus) -> Int {
            (seen[focus]?.after.day(today)?.workout?.exercises ?? []).filter { $0.counts && ["squat", "hinge", "unilateral-lower"].contains(library.item($0.slug)?.planProfile.pattern ?? "") }.count
        }
        XCTAssertLessThan(legs(.upper), legs(.lower), "an upper-body day has as much leg work as a leg day")

        let shown = try XCTUnwrap(seen.values.first { !$0.changesNothing })
        guard case .focus(let wanted)? = shown.changes.first?.what else { return XCTFail("the change got lost") }
        let outcome = await DayChanges.confirm(shown, athlete: athlete, catalogue: library)
        XCTAssertEqual(outcome, .kept)
        XCTAssertEqual(plan(athlete, library).day(today)?.workout?.focus, wanted)
        XCTAssertFalse(GymChoiceStore.pickedOnGymPage(on: today, calendar: calendar), "said in words: nobody went to the gym page")
        XCTAssertTrue(DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete))
        XCTAssertNil(GymChoiceStore.choice(on: today, calendar: calendar))
        XCTAssertEqual(plan(athlete, library), usual)
    }

    /// The length picked on the gym page stays when only the focus is told, and Undo puts the whole pick back.
    func testAToldFocusKeepsThePickedLength() throws {
        _ = try athlete()
        GymChoiceStore.save(.init(focus: .lower, length: .quick), on: day(0), calendar: calendar)
        DayChanges.keep([DayChange(.focus(.upper), day: day(0))])
        XCTAssertEqual(GymChoiceStore.choice(on: day(0), calendar: calendar), .init(focus: .upper, length: .quick))
        DayChanges.takeBack(try XCTUnwrap(DayChanges.last))
        XCTAssertEqual(GymChoiceStore.choice(on: day(0), calendar: calendar), .init(focus: .lower, length: .quick))
        XCTAssertTrue(GymChoiceStore.pickedOnGymPage(on: day(0), calendar: calendar))
    }

    // MARK: 16 · looking saves nothing

    func testAPreviewSavesNothingAndGivesTheSameAnswerTwice() async throws {
        let library = try library(), athlete = try athlete()
        // What the planner itself keeps while planning (its month of anchors) is there before the athlete looks.
        _ = plan(athlete, library)
        let before = stored(), record = PlanStore.shared.record, revision = AthleteContextStore.revision
        let first = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        let after = stored()
        for key in Set(before.allKeys.compactMap { $0 as? String }).union(after.allKeys.compactMap { $0 as? String }).sorted()
        where !((before[key] as? NSObject) == (after[key] as? NSObject)) {
            XCTFail("only looking changed what is stored under \"\(key)\"")
        }
        XCTAssertEqual(PlanStore.shared.record, record)
        XCTAssertEqual(AthleteContextStore.revision, revision)
        XCTAssertFalse(athlete.modelContext?.hasChanges ?? false, "only looking changed the athlete's history")
        XCTAssertNil(DayChanges.last)
        let second = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        XCTAssertEqual(first.after, second.after)
        XCTAssertEqual(plan(athlete, library), first.before, "the real plan moved while only looking")
    }

    // MARK: 14 · what was shown is what is kept, also after a restart

    func testTheKeptPlanIsTheOneShownAndSurvivesARestart() async throws {
        let library = try library(), athlete = try athlete()
        for offset in [0, 1] {
            let shown = await DayChanges.preview(brief(on: offset), athlete: athlete, catalogue: library)
            let outcome = await DayChanges.confirm(shown, athlete: athlete, catalogue: library)
            XCTAssertEqual(outcome, .kept)
            XCTAssertEqual(plan(athlete, library), shown.after, "day +\(offset): the kept plan is not the one shown")
        }
        // A restart keeps nothing in memory: every value here is read from what is stored.
        XCTAssertEqual(DayChanges.records.count, 2)
        XCTAssertEqual(DayChanges.last?.changes.map(\.what), brief(on: 1).map(\.what))
        XCTAssertEqual(DayChanges.last?.changes.first?.source, .tapped)
    }

    // MARK: 13 · offline

    /// Every connection fails: looking, keeping, reading it again and taking it back work as ever.
    func testNothingHereNeedsAConnection() async throws {
        StubURLProtocol.handler = { _ in throw URLError(.notConnectedToInternet) }
        URLProtocol.registerClass(StubURLProtocol.self)
        defer { URLProtocol.unregisterClass(StubURLProtocol.self); StubURLProtocol.handler = nil }
        do {
            _ = try await URLSession.shared.data(from: XCTUnwrap(URL(string: "https://example.invalid")))
            XCTFail("the network is not off, so this test proves nothing")
        } catch {}
        let library = try library(), athlete = try athlete(), usual = plan(athlete, library)
        let shown = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        XCTAssertFalse(shown.changesNothing)
        let outcome = await DayChanges.confirm(shown, athlete: athlete, catalogue: library)
        XCTAssertEqual(outcome, .kept)
        XCTAssertEqual(plan(athlete, library), shown.after)
        XCTAssertTrue(DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete))
        XCTAssertEqual(plan(athlete, library), usual)
    }

    /// A new phone without a connection has no exercises yet. What the athlete says is kept, and counts once they are there.
    func testWhatIsSaidBeforeTheExercisesArriveCountsWhenTheyDo() async throws {
        let library = try library(), athlete = try athlete(), usual = plan(athlete, library)
        let expected = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        let early = await DayChanges.preview(brief(), athlete: athlete, catalogue: Catalogue())
        let outcome = await DayChanges.confirm(early, athlete: athlete, catalogue: Catalogue())
        XCTAssertEqual(outcome, .kept)
        XCTAssertEqual(plan(athlete, library), expected.after)
        XCTAssertTrue(DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete))
        XCTAssertEqual(plan(athlete, library), usual)
    }

    /// Pages that are already open hear that the exercises arrived, and only then.
    func testOnlyANewPackIsAnnounced() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder); StubURLProtocol.handler = nil }
        _ = try library()
        let manifest = try JSONDecoder().decode(PackManifest.self, from: Data(contentsOf: dist.appending(path: "manifest.json")))
        let core = try XCTUnwrap(manifest.packs.first { $0.slug == "core" }), pack = try Data(contentsOf: dist.appending(path: core.file))
        StubURLProtocol.handler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, pack)
        }
        final class Count: @unchecked Sendable { var value = 0 }
        let heard = Count()
        let ear = NotificationCenter.default.addObserver(forName: CatalogueLoader.changed, object: nil, queue: nil) { _ in heard.value += 1 }
        defer { NotificationCenter.default.removeObserver(ear) }
        let downloader = PackDownloader(client: APIClient(baseURL: URL(string: "https://example.invalid")!, session: StubURLProtocol.makeSession()),
                                        packsDirectory: folder)
        try await downloader.download(slug: "core", manifest: manifest)
        XCTAssertEqual(heard.value, 1)
        XCTAssertTrue(TodayEngine.isAvailable(CatalogueLoader.load(from: folder)))
        try await downloader.download(slug: "core", manifest: manifest)
        XCTAssertEqual(heard.value, 1, "nothing new was written")
    }

    // MARK: 8, 15 · corrections and undo

    /// The line over the changed workout says what the change did, measured against the plan without it, also after a correction.
    func testTheKeptLineSaysWhatTheWorkoutWas() async throws {
        let library = try library(), athlete = try athlete()
        let usual = try XCTUnwrap(plan(athlete, library).day(.now)?.workout?.minutes)
        let shown = await DayChanges.preview([DayChange(.minutes(15), day: day(0))], athlete: athlete, catalogue: library)
        _ = await DayChanges.confirm(shown, athlete: athlete, catalogue: library)
        let first = try XCTUnwrap(DayChanges.last)
        XCTAssertEqual(first.minutesBefore, usual)
        XCTAssertEqual(first.minutesAfter, shown.after.day(.now)?.workout?.minutes)
        XCTAssertGreaterThanOrEqual(abs(usual - (first.minutesAfter ?? usual)), 5, "the example no longer changes the length")
        XCTAssertTrue(DayChanges.facts(first).hasSuffix("was \(usual) min"), DayChanges.facts(first))

        let corrected = await DayChanges.preview([DayChange(.minutes(25), day: day(0))], instead: first, athlete: athlete, catalogue: library)
        _ = await DayChanges.confirm(corrected, athlete: athlete, catalogue: library)
        XCTAssertEqual(DayChanges.last?.minutesBefore, usual, "measured against the first version of the change")

        var close = first
        close.minutesAfter = usual - 4
        XCTAssertEqual(DayChanges.facts(close), DayChanges.facts(close.changes))
    }

    func testUndoGivesTheOldPlanBack() async throws {
        let library = try library(), athlete = try athlete()
        let original = plan(athlete, library)
        let shown = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        _ = await DayChanges.confirm(shown, athlete: athlete, catalogue: library)
        XCTAssertNotEqual(plan(athlete, library), original)
        XCTAssertEqual(cancelled, [], "the day is without a gym: its reminders stay")
        XCTAssertTrue(DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete))
        XCTAssertEqual(cancelled, [day(0)], "the gym is back, a reminder still says it isn't")
        XCTAssertEqual(plan(athlete, library), original)
        XCTAssertNil(DayChanges.last, "it could be taken back twice")
        XCTAssertNil(PracticeOverride.hasPractice(on: DayKey.of(.now)))
        XCTAssertFalse(NoGymDays.contains(.now))
        XCTAssertTrue(told(.time, on: .now).isEmpty)
    }

    func testACorrectionReplacesTheEarlierAnswerAndUndoBringsItBack() throws {
        _ = try athlete()
        DayChanges.keep([DayChange(.minutes(25), day: day(0))])
        DayChanges.keep([DayChange(.minutes(45), day: day(0))])
        XCTAssertEqual(told(.time, on: .now).map(\.minutes), [45], "both answers count")
        XCTAssertTrue(DayChanges.takeBack(try XCTUnwrap(DayChanges.last)))
        XCTAssertEqual(told(.time, on: .now).map(\.minutes), [25], "the earlier answer was lost")
    }

    func testUndoLeavesWhatTheAthleteChangedSince() throws {
        _ = try athlete()
        DayChanges.keep([DayChange(.practice(on: false), day: day(0)), DayChange(.noGym, day: day(0))])
        let record = try XCTUnwrap(DayChanges.last)
        // Later the coach moves it back, and the athlete says so somewhere else.
        PracticeOverride.set(true, on: DayKey.of(.now))
        XCTAssertFalse(DayChanges.takeBack(record), "it must say that something was left alone")
        XCTAssertEqual(PracticeOverride.hasPractice(on: DayKey.of(.now)), true, "undo went over a newer answer")
        XCTAssertFalse(NoGymDays.contains(.now))
    }

    func testOneDaySaidDifferentlyKeepsTheRestOfALongerNote() throws {
        _ = try athlete()
        AthleteContextStore.add(AthleteContextEvent(createdAt: .now, from: day(0), until: day(4), kind: .equipment, source: .tellATHLE,
                                                    reported: ["Only dumbbells"], equipment: ["dumbbell"]))
        DayChanges.keep([DayChange(.equipment(["none"]), day: day(2))])
        for (offset, expected) in [(0, ["dumbbell"]), (1, ["dumbbell"]), (2, ["none"]), (3, ["dumbbell"]), (4, ["dumbbell"])] {
            XCTAssertEqual(told(.equipment, on: day(offset)).map(\.equipment), [expected], "day +\(offset)")
        }
        DayChanges.takeBack(try XCTUnwrap(DayChanges.last))
        for offset in 0...4 { XCTAssertEqual(told(.equipment, on: day(offset)).map(\.equipment), [["dumbbell"]], "after undo, day +\(offset)") }
    }

    func testUndoWorksInsideANoteThatBeganBeforeToday() throws {
        _ = try athlete()
        AthleteContextStore.add(AthleteContextEvent(createdAt: day(-2), from: day(-2), until: day(4), kind: .equipment, source: .tellATHLE,
                                                    reported: ["Only dumbbells"], equipment: ["dumbbell"]))
        DayChanges.keep([DayChange(.equipment(["none"]), day: day(0))])
        XCTAssertEqual(told(.equipment, on: day(0)).map(\.equipment), [["none"]])
        XCTAssertTrue(DayChanges.takeBack(try XCTUnwrap(DayChanges.last)), "the part that is over is not a newer answer")
        for offset in [0, 1, 4] { XCTAssertEqual(told(.equipment, on: day(offset)).map(\.equipment), [["dumbbell"]], "after undo, day +\(offset)") }
    }

    /// "I can't train today. … Actually I have 30 minutes."
    func testTimeToTrainIsTheLaterWordOnADayOff() async throws {
        let library = try library(), athlete = try athlete()
        BusyDays.toggle(day(0))
        DayChoiceStore.set(DayAnswer(choices: [.rest]))
        let shown = await DayChanges.preview([DayChange(.minutes(30), day: day(0))], athlete: athlete, catalogue: library)
        XCTAssertTrue(BusyDays.contains(day(0)), "looking changed the day")
        guard case .kept = await DayChanges.confirm(shown, athlete: athlete, catalogue: library) else { return XCTFail("not kept") }
        XCTAssertFalse(BusyDays.contains(day(0)))
        XCTAssertNil(DayChoiceStore.answer())
        XCTAssertEqual(plan(athlete, library), shown.after)
        XCTAssertTrue(DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete))
        XCTAssertTrue(BusyDays.contains(day(0)))
        XCTAssertEqual(DayChoiceStore.answer()?.choices, [.rest])
    }

    func testRemindersGoOnlyForDaysThatHaveAGymAgain() throws {
        _ = try athlete()
        DayChanges.keep([DayChange(.noGym, day: day(1)), DayChange(.noGym, day: day(2)), DayChange(.minutes(20), day: day(3))])
        let record = try XCTUnwrap(DayChanges.last)
        XCTAssertEqual(DayChanges.daysWithGymAgain(record), [], "still without a gym: the reminders stay")
        XCTAssertTrue(DayChanges.takeBack(record))
        XCTAssertEqual(DayChanges.daysWithGymAgain(record), [day(1), day(2)])
    }

    // MARK: The athlete's own version of a workout

    /// Theirs as long as it fits what they said about the day; saved either way.
    func testTheirOwnVersionFollowsTheTimeAndTheGym() throws {
        let library = try library()
        PlanCustomizationStore.setWorkout(nil, for: .gym(0))
        defer { PlanCustomizationStore.setWorkout(nil, for: .gym(0)) }
        _ = try athlete()
        let squat = try XCTUnwrap(library.itemsBySlug.values.filter { $0.equipment.contains("barbell") }.min { $0.slug < $1.slug })
        let mine = CustomWorkout(title: "My leg day", items: [CustomItem(itemSlug: squat.slug, dose: Dose(kind: "reps", sets: 5, reps: 5), restSec: 180)])
        PlanCustomizationStore.setWorkout(mine, for: .gym(0))
        func now() -> CustomWorkout? { TodayEngine.ownVersion(.gym(0), on: day(0), catalogue: library) }
        XCTAssertEqual(now()?.title, "My leg day", "nothing was said")
        DayChanges.keep([DayChange(.minutes(5), day: day(0))])
        XCTAssertNil(now(), "it takes longer than the time there is")
        XCTAssertNotNil(TodayEngine.ownVersion(.gym(0), on: day(1), catalogue: library), "only that day")
        DayChanges.takeBack(try XCTUnwrap(DayChanges.last))
        XCTAssertNotNil(now())
        DayChanges.keep([DayChange(.noGym, day: day(0))])
        XCTAssertNil(now(), "a barbell without a gym")
        XCTAssertNotNil(PlanCustomizationStore.load().workout(for: .gym(0)), "it stays saved")
    }

    // MARK: A competition moved, one answer taken back, meant for another day

    private func compete(_ athlete: Athlete, on offset: Int, id: String = "game-1") throws {
        let at = calendar.date(byAdding: .hour, value: 15, to: day(offset))!
        athlete.modelContext?.insert(Competition(id: id, sportSlug: "soccer", date: at, kind: .game, isHome: false, notes: "vs North", athlete: athlete))
        try athlete.modelContext?.save()
    }
    private func games(_ athlete: Athlete) -> [String] {
        athlete.competitions.map { "\($0.id) \(DayKey.of($0.date)) \($0.notes ?? "") \($0.isHome)" }.sorted()
    }
    /// "The match tomorrow was moved to in four days."
    private func moved(_ from: Int, _ to: Int) -> [DayChange] {
        [DayChange(.noGame("Match"), day: day(from)),
         DayChange(.game(.init(kind: "GAME", word: "Match", at: calendar.date(byAdding: .hour, value: 15, to: day(to))!, hasTime: false)), day: day(to))]
    }

    func testLookingAtAMovedGameLeavesTheCalendarAlone() async throws {
        let library = try library(), athlete = try athlete()
        try compete(athlete, on: 1)
        let before = games(athlete), saved = stored()
        let shown = await DayChanges.preview(moved(1, 4), athlete: athlete, catalogue: library)
        XCTAssertFalse(shown.changesNothing, "a game tomorrow that goes changes the plan")
        XCTAssertTrue(shown.before.day(day(1))?.items.contains { $0.kind == .game } ?? false)
        XCTAssertFalse(shown.after.day(day(1))?.items.contains { $0.kind == .game } ?? true, "the old day still has the game")
        XCTAssertTrue(shown.after.day(day(4))?.items.contains { $0.kind == .game } ?? false, "the new day has no game")
        XCTAssertEqual(games(athlete), before, "looking moved the real game")
        XCTAssertEqual(stored(), saved, "looking saves nothing")
    }

    func testAMovedGameIsKeptAndComesBackAsItWas() async throws {
        let library = try library(), athlete = try athlete()
        try compete(athlete, on: 1)
        let before = games(athlete), original = plan(athlete, library)
        let shown = await DayChanges.preview(moved(1, 4), athlete: athlete, catalogue: library)
        guard case .kept = await DayChanges.confirm(shown, athlete: athlete, catalogue: library) else { return XCTFail("not kept") }
        XCTAssertEqual(athlete.competitions.map { DayKey.of($0.date) }, [DayKey.of(day(4))])
        XCTAssertEqual(plan(athlete, library), shown.after, "what was shown is what was kept")
        XCTAssertTrue(DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete))
        XCTAssertEqual(games(athlete), before, "the game lost its day, its note or its id (its results hang on it)")
        XCTAssertEqual(plan(athlete, library), original)
    }

    /// The one that moves keeps what the athlete had on it, and another competition that day stays where it is.
    func testAMovedCompetitionStaysTheSameOne() async throws {
        let library = try library(), athlete = try athlete()
        try compete(athlete, on: 1)
        athlete.modelContext?.insert(Competition(id: "cup", sportSlug: "soccer", date: day(1).addingTimeInterval(10 * 3600), kind: .tournament, athlete: athlete))
        try athlete.modelContext?.save()
        CompetitionStore.save(CompetitionOutlook(id: "game-1", chance: 70))
        defer { CompetitionStore.forget("game-1") }
        let before = games(athlete)
        let move = [DayChange(.noGame("Match", id: "game-1"), day: day(1)),
                    DayChange(.game(.init(kind: "GAME", word: "Match", at: day(4).addingTimeInterval(12 * 3600), hasTime: false, note: "vs North",
                                          moved: .init(id: "game-1", isHome: false, sport: "soccer"))), day: day(4))]
        let shown = await DayChanges.preview(move, athlete: athlete, catalogue: library)
        guard case .kept = await DayChanges.confirm(shown, athlete: athlete, catalogue: library) else { return XCTFail("not kept") }
        XCTAssertEqual(plan(athlete, library), shown.after)
        XCTAssertTrue(athlete.competitions.contains { $0.id == "cup" }, "the tournament went with the match")
        let new = try XCTUnwrap(athlete.competitions.first { $0.kind == .game })
        XCTAssertEqual([new.notes, DayKey.of(new.date)], ["vs North", DayKey.of(day(4))])
        XCTAssertFalse(new.isHome, "an away match became a home match")
        XCTAssertEqual(CompetitionStore.outlooks()[new.id]?.chance, 70)
        CompetitionStore.forget(new.id)
        XCTAssertTrue(DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete))
        XCTAssertEqual(games(athlete), before)
    }

    /// The athlete says it first, the calendar follows: one match, not two.
    func testTheCalendarCatchesUpWithAMoveTheAthleteTold() throws {
        let athlete = try athlete(), context = try XCTUnwrap(athlete.modelContext)
        func feed(_ offset: Int) -> ScheduleEvent {
            ScheduleEvent(id: "feed-\(offset)", title: "Game vs. Tigers", start: day(offset).addingTimeInterval(15 * 3600), kind: .game)
        }
        let old = CalendarSync.competitionID(for: feed(2)), new = CalendarSync.competitionID(for: feed(3))
        defer { ScheduleStore.hiddenGameIDs.remove(old); CompetitionStore.forget(new) }
        CalendarSync.applyGames(ImportedSchedule(byFeed: ["feed": [feed(2)]]), athlete: athlete, context: context)
        CompetitionStore.save(CompetitionOutlook(id: old, chance: 60))
        DayChanges.keep([DayChange(.noGame("Match", id: old), day: day(2)),
                         DayChange(.game(.init(kind: "GAME", word: "Match", at: day(3).addingTimeInterval(12 * 3600), hasTime: false,
                                               moved: .init(id: old, isHome: true, sport: "soccer"))), day: day(3))], athlete: athlete)
        CalendarSync.applyGames(ImportedSchedule(byFeed: ["feed": [feed(2)]]), athlete: athlete, context: context)
        XCTAssertEqual(athlete.competitions.map { DayKey.of($0.date) }, [DayKey.of(day(3))], "the calendar's old day came back")
        CalendarSync.applyGames(ImportedSchedule(byFeed: ["feed": [feed(3)]]), athlete: athlete, context: context)
        XCTAssertEqual(athlete.competitions.map(\.id), [new], "the same match is there twice")
        XCTAssertEqual(CompetitionStore.outlooks()[new]?.chance, 60)
        CompetitionStore.forget(old)
    }

    /// The safety rules see the game where it would be, not where it is stored: a practice today and a game tomorrow leave no
    /// room for a workout after it. Asking for the gym puts one there on any weekday, so this doesn't wait for a Sunday.
    func testTheSafetyRulesSeeAMovedGameBeforeItIsKept() async throws {
        let library = try library()
        for (from, to) in [(1, 4), (4, 1)] {
            let athlete = try athlete()
            DayChoiceStore.set(DayAnswer(choices: [.practice, .gym], practice: .normal))
            try compete(athlete, on: from)
            let shown = await DayChanges.preview(moved(from, to), athlete: athlete, catalogue: library)
            XCTAssertEqual(shown.before.day(.now)?.workout == nil, from == 1, "before, day +\(from)")
            XCTAssertEqual(shown.after.day(.now)?.workout == nil, to == 1, "after, day +\(to)")
            guard case .kept = await DayChanges.confirm(shown, athlete: athlete, catalogue: library) else { return XCTFail("not kept") }
            XCTAssertEqual(plan(athlete, library), shown.after, "what was shown is what was kept, +\(from) to +\(to)")
            DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete)
            XCTAssertEqual(plan(athlete, library), shown.before, "undone, +\(from) to +\(to)")
        }
    }

    func testUndoLeavesAGameChangedAgainSince() async throws {
        let library = try library(), athlete = try athlete()
        try compete(athlete, on: 1)
        let shown = await DayChanges.preview(moved(1, 4), athlete: athlete, catalogue: library)
        _ = await DayChanges.confirm(shown, athlete: athlete, catalogue: library)
        athlete.competitions.first?.notes = "Final"
        try athlete.modelContext?.save()
        XCTAssertFalse(DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete), "it must say that something was left alone")
        XCTAssertTrue(athlete.competitions.contains { $0.notes == "Final" }, "undo went over a newer edit")
    }

    /// One of three answers taken back after saving: the others stay, and it ends exactly where the two alone would.
    func testOneAnswerCanGoAfterSavingWhileTheOthersStay() async throws {
        let library = try library(), athlete = try athlete(), all = brief(), two = Array(all.prefix(2))
        let wanted = await DayChanges.preview(two, athlete: athlete, catalogue: library).after
        let first = await DayChanges.preview(all, athlete: athlete, catalogue: library)
        _ = await DayChanges.confirm(first, athlete: athlete, catalogue: library)
        let record = try XCTUnwrap(DayChanges.last), saved = stored()
        let shown = await DayChanges.preview(two, instead: record, athlete: athlete, catalogue: library)
        XCTAssertEqual(shown.after, wanted)
        XCTAssertEqual(stored(), saved, "looking saves nothing")
        guard case .kept = await DayChanges.confirm(shown, athlete: athlete, catalogue: library) else { return XCTFail("not kept") }
        XCTAssertFalse(NoGymDays.contains(.now), "the answer that was taken back still counts")
        XCTAssertEqual(told(.time, on: .now).map(\.minutes), [25])
        XCTAssertEqual(DayChanges.records.count, 1, "the old record would undo things twice")
        XCTAssertTrue(DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete))
        XCTAssertNil(PracticeOverride.hasPractice(on: DayKey.of(.now)))
        XCTAssertTrue(told(.time, on: .now).isEmpty)
    }

    /// "I meant tomorrow, not today."
    func testAChangeMeantForTomorrowLeavesTodayAsItWas() async throws {
        let library = try library(), athlete = try athlete(), original = plan(athlete, library)
        let first = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        _ = await DayChanges.confirm(first, athlete: athlete, catalogue: library)
        let shown = await DayChanges.preview(brief(on: 1), instead: try XCTUnwrap(DayChanges.last), athlete: athlete, catalogue: library)
        XCTAssertEqual(shown.after.day(day(0))?.workout, original.day(day(0))?.workout, "today isn't what it was")
        _ = await DayChanges.confirm(shown, athlete: athlete, catalogue: library)
        XCTAssertFalse(NoGymDays.contains(.now))
        XCTAssertTrue(NoGymDays.contains(day(1)))
        XCTAssertEqual(cancelled, [day(0)], "only today's reminder goes")
        XCTAssertEqual(PracticeOverride.hasPractice(on: DayKey.of(day(1))), false)
    }

    /// Pain is never part of a day change, so no change and no undo can lift it.
    func testPainHoldsThroughLookingKeepingAndTakingBack() async throws {
        let library = try library(), athlete = try athlete()
        PainStore.set(PainReport(day: DayKey.of(.now), areas: [.knee], level: .little), on: .now)
        let loads = { (snapshot: PlanSnapshot) in
            (snapshot.day(self.day(0))?.workout?.exercises ?? []).filter { known in
                library.item(known.slug).map { PainFilter.loads($0, areas: [.knee]) } ?? false
            }.map(\.slug)
        }
        XCTAssertEqual(loads(plan(athlete, library)), [])
        let shown = await DayChanges.preview([DayChange(.practice(on: false), day: day(0)), DayChange(.minutes(45), day: day(0))], athlete: athlete, catalogue: library)
        XCTAssertEqual(loads(shown.after), [], "the preview loads what hurts")
        _ = await DayChanges.confirm(shown, athlete: athlete, catalogue: library)
        XCTAssertEqual(loads(plan(athlete, library)), [])
        DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete)
        XCTAssertEqual(loads(plan(athlete, library)), [])
    }

    /// A freed day that can only hold easy movement (here: pain in many places and no gym) doesn't use up a gym day of the week.
    func testAFreedDayThatCannotHoldTheGymSessionLeavesTheOtherGymDays() async throws {
        let library = try library(), athlete = try athlete()
        PainStore.set(PainReport(day: DayKey.of(.now), areas: [.knee, .hip, .back, .shoulder], level: .little), on: .now)
        let later = { (week: GeneratedWeek) in week.sessions.map(\.date).filter { $0 >= self.day(1) }.map { DayKey.of($0) } }
        let usual = try XCTUnwrap(WeeklyPlan.generate(for: athlete, catalogue: library))
        let shown = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        _ = await DayChanges.confirm(shown, athlete: athlete, catalogue: library)
        let week = try XCTUnwrap(WeeklyPlan.generate(for: athlete, catalogue: library))
        if let today = week.sessions.first(where: { calendar.isDateInToday($0.date) }) {
            XCTAssertTrue(WeekPlacement.isEasy(today), "\"\(today.title)\" with everything hurting")
        }
        XCTAssertEqual(later(week), later(usual))
    }

    // MARK: 2, 7, 17 · the day moves while the athlete looks

    private func assertStale(_ shown: DayChanges.Preview, _ athlete: Athlete, _ library: Catalogue, _ what: String, line: UInt = #line) async {
        let outcome = await DayChanges.confirm(shown, athlete: athlete, catalogue: library)
        guard case .stale(let new) = outcome else { return XCTFail("\(what): an old comparison was kept", line: line) }
        XCTAssertNil(PracticeOverride.hasPractice(on: DayKey.of(.now)), "\(what): something was saved", line: line)
        XCTAssertNil(DayChanges.last, line: line)
        let again = await DayChanges.confirm(new, athlete: athlete, catalogue: library)
        XCTAssertEqual(again, .kept, "\(what): the new comparison can't be kept", line: line)
    }

    func testACompetitionMovedWhileLookingAsksAgain() async throws {
        let library = try library(), athlete = try athlete()
        let match = Competition(sportSlug: "soccer", date: day(5).addingTimeInterval(15 * 3600), kind: .game, athlete: athlete)
        athlete.modelContext?.insert(match)
        let shown = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        match.date = day(1).addingTimeInterval(15 * 3600)
        await assertStale(shown, athlete, library, "a match moved to tomorrow")
    }

    func testACalendarChangeWhileLookingAsksAgain() async throws {
        let library = try library(), athlete = try athlete()
        let shown = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        PracticeSchedule.weekdays = [calendar.component(.weekday, from: .now)]
        await assertStale(shown, athlete, library, "the practice days changed")
    }

    func testAShortNightArrivingLateFromTheWatchAsksAgain() async throws {
        let library = try library(), athlete = try athlete()
        let shown = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        MeasuredSleepStore.save(4)
        let now = plan(athlete, library)
        try XCTSkipIf(now == shown.before, "a 4 h night changes nothing for this athlete")
        await assertStale(shown, athlete, library, "a 4 h night")
    }

    // MARK: 5, 9 · calendars and time zones

    /// One door (docs/project-one/ONE-DOOR.md, corrected 28 December): a practice that is off is never asked about in the evening,
    /// because there is none. "Didn't go" is the athlete's own answer and is never written for them, looked at or kept.
    func testPracticeOffAlsoSettlesTheEveningAndUndoBringsItBack() async throws {
        let library = try library(), athlete = try athlete(), today = DayKey.of(.now)
        let shown = await DayChanges.preview([DayChange(.practice(on: false), day: day(0))], athlete: athlete, catalogue: library)
        XCTAssertFalse(EveningPractice.skipped(on: today), "trying it out saved the evening's answer")
        guard case .kept = await DayChanges.confirm(shown, athlete: athlete, catalogue: library) else { return XCTFail("not kept") }
        XCTAssertFalse(PracticeSchedule.hasPractice(on: .now), "practice is off, the evening would still ask about it")
        XCTAssertFalse(EveningPractice.skipped(on: today), "\"Didn't go\" was answered for the athlete")
        XCTAssertTrue(DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete))
        XCTAssertFalse(EveningPractice.skipped(on: today))
        XCTAssertTrue(PracticeSchedule.hasPractice(on: .now))
    }

    /// Every store the planner reads a day's answer from is the copy's while something is tried out.
    func testNothingWrittenWhileTryingReachesThePhone() throws {
        _ = try athlete()
        let before = stored()
        DaySandbox.run {
            PainStore.set(PainReport(day: DayKey.of(.now), areas: [.knee], level: .some))
            PainFollowUp.markResolved(areas: [.knee])
            IllnessStore.set(.yes)
            IllnessReturn.markRecovered()
            PracticeSkip.set()
            ScheduleStore.setManualExamWeek(.now, true)
            OneTapCheckIns.set(true, on: .now)
            XCTAssertEqual(IllnessStore.answer(), .yes)
        }
        XCTAssertEqual(stored(), before)
        XCTAssertNil(IllnessStore.answer())
        XCTAssertNil(PainStore.report())
    }

    /// "Exams are over" ends this week and the marked ones right after it; a later exam week stays.
    func testExamsOverEndsTheMarkedWeeksInARow() {
        func week(_ n: Int) -> Date { Calendar.current.date(byAdding: .day, value: 7 * n, to: .now)! }
        DaySandbox.run {
            for n in [0, 1, 3] { ScheduleStore.setManualExamWeek(week(n), true) }
            ScheduleStore.endExams(from: .now)
            XCTAssertEqual((0...3).map { ScheduleStore.isManualExamWeek(week($0)) }, [false, false, false, true])
            ScheduleStore.setManualExamWeek(.now, true)
            ScheduleStore.endExams(from: week(3))
            XCTAssertEqual((0...3).map { ScheduleStore.isManualExamWeek(week($0)) }, [true, false, false, false])
        }
    }

    /// "25 minutes" kept in the morning, "No gym today" at noon: both stand together, and one Undo is the way back for both.
    func testALaterAnswerJoinsWhatWasKeptToday() async throws {
        let library = try library(), athlete = try athlete(), original = plan(athlete, library)
        let morning = await DayChanges.preview([DayChange(.minutes(25), day: day(0))], athlete: athlete, catalogue: library)
        _ = await DayChanges.confirm(morning, athlete: athlete, catalogue: library)
        let kept = try XCTUnwrap(DayChanges.toJoin), both = DayChanges.adding(DayChange(.noGym, day: day(0)), to: kept.changes)
        let noon = await DayChanges.preview(both, instead: kept, athlete: athlete, catalogue: library)
        XCTAssertEqual(noon.before, morning.after, "it is compared with the day as it is now")
        guard case .kept = await DayChanges.confirm(noon, athlete: athlete, catalogue: library) else { return XCTFail("not kept") }
        XCTAssertEqual(DayChanges.last?.changes.map(\.what), [.minutes(25), .noGym])
        XCTAssertTrue(DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete))
        XCTAssertNil(DayChanges.last)
        XCTAssertEqual(plan(athlete, library), original)
    }

    func testAKeptCompetitionIsNeverSavedAgainByALaterAnswer() throws {
        let athlete = try athlete(), at = day(3).addingTimeInterval(15 * 3600)
        DayChanges.keep([DayChange(.game(.init(kind: CompetitionKind.game.rawValue, word: "Match", at: at, hasTime: true)), day: day(3))], athlete: athlete)
        XCTAssertNotNil(DayChanges.last, "it can still be taken back")
        XCTAssertNil(DayChanges.toJoin)
    }

    func testCantTrainSaysItAllForItsDayOnly() {
        let day = day(0), time = DayChange(.minutes(25), day: day), off = DayChange(.practice(on: false), day: day)
        let tomorrow = DayChange(.noGym, day: self.day(1)), cant = DayChange(.cantTrain, day: day)
        let all = DayChanges.adding(cant, to: [time, off, tomorrow])
        XCTAssertEqual(all.map(\.what), [.practice(on: false), .noGym, .cantTrain], "practice is a fact of its own, tomorrow another day")
        XCTAssertEqual(DayChanges.adding(time, to: all).map(\.what), [.practice(on: false), .noGym, .minutes(25)], "time to train is the later word")
        XCTAssertEqual(DayChanges.adding(DayChange(.practice(on: true), day: day), to: all).map(\.what), [.noGym, .cantTrain, .practice(on: true)])
    }

    /// The time as a workout's own page says it: the notes for today go, a new one comes.
    private func timeOnTheWorkoutPage(_ minutes: Int?) {
        for event in told(.time, on: .now) { AthleteContextStore.remove(event.id) }
        guard let minutes else { return }
        AthleteContextStore.add(AthleteContextEvent(from: day(0), until: day(0), kind: .time, source: .tellATHLE, reported: ["Time"], minutes: minutes))
    }

    /// A time told again elsewhere is the later word: the line stops naming the kept one, everything else stays.
    func testATimeSaidElsewhereLeavesTheKeptLine() throws {
        _ = try athlete()
        DayChanges.keep([DayChange(.minutes(25), day: day(0)), DayChange(.noGym, day: day(0))])
        timeOnTheWorkoutPage(40)
        XCTAssertEqual(DayChanges.last?.changes.map(\.what), [.noGym])
        DayChanges.keep([DayChange(.minutes(30), day: day(0))])
        timeOnTheWorkoutPage(nil)
        XCTAssertEqual(DayChanges.last?.changes.map(\.what), [.noGym], "a change that only said the time is gone")
    }

    /// "Only dumbbells this week", then "25 min, no gym" today, then another time on the workout's page: Undo still brings the
    /// dumbbells back, and the time said last stays.
    func testUndoBringsTheEquipmentBackAfterTheTimeWasSaidAgain() throws {
        _ = try athlete()
        AthleteContextStore.add(AthleteContextEvent(createdAt: .now, from: day(0), until: day(4), kind: .equipment, source: .tellATHLE,
                                                    reported: ["Only dumbbells"], equipment: ["dumbbell"]))
        for minutes in [40, nil] {
            DayChanges.keep([DayChange(.minutes(25), day: day(0)), DayChange(.noGym, day: day(0))])
            XCTAssertEqual(told(.equipment, on: day(0)).map(\.equipment), [["none"]])
            timeOnTheWorkoutPage(minutes)
            DayChanges.takeBack(try XCTUnwrap(DayChanges.last))
            for offset in 0...4 { XCTAssertEqual(told(.equipment, on: day(offset)).map(\.equipment), [["dumbbell"]], "after undo, day +\(offset)") }
            XCTAssertEqual(told(.time, on: day(0)).map(\.minutes), minutes.map { [$0] } ?? [], "undo went over the later time")
            XCTAssertFalse(NoGymDays.contains(.now))
            XCTAssertNil(DayChanges.last)
        }
    }

    /// Two days in a row inside a longer note: the second cuts what the first left over, and Undo still puts the note back whole.
    func testUndoOfTwoDaysInsideALongerNote() throws {
        _ = try athlete()
        AthleteContextStore.add(AthleteContextEvent(createdAt: .now, from: day(0), until: day(4), kind: .equipment, source: .tellATHLE,
                                                    reported: ["Only dumbbells"], equipment: ["dumbbell"]))
        DayChanges.keep([DayChange(.equipment(["none"]), day: day(1)), DayChange(.equipment(["none"]), day: day(2))])
        for offset in 0...4 {
            XCTAssertEqual(told(.equipment, on: day(offset)).map(\.equipment), [(1...2).contains(offset) ? ["none"] : ["dumbbell"]], "day +\(offset)")
        }
        XCTAssertTrue(DayChanges.takeBack(try XCTUnwrap(DayChanges.last)))
        for offset in 0...4 { XCTAssertEqual(told(.equipment, on: day(offset)).map(\.equipment), [["dumbbell"]], "after undo, day +\(offset)") }
    }

    /// "Back to normal" on Change today ends what was kept on the live page too: no line says "Can't train" any more. Practice
    /// the athlete called off themselves stays off, and its line stays with its undo.
    func testBackToNormalClearsAKeptCantTrain() throws {
        _ = try athlete()
        DayChanges.keep([DayChange(.cantTrain, day: day(0)), DayChange(.practice(on: false), day: day(0))])
        DayReset.backToNormal()
        XCTAssertFalse(BusyDays.contains(.now))
        XCTAssertFalse(PracticeSchedule.hasPractice(on: .now), "a cancelled practice came back")
        XCTAssertEqual(DayChanges.last?.changes.map(\.what), [.practice(on: false)])
        XCTAssertTrue(DayChanges.takeBack(try XCTUnwrap(DayChanges.last)), "nothing was said again since")
        XCTAssertTrue(PracticeSchedule.hasPractice(on: .now))
        XCTAssertFalse(BusyDays.contains(.now))
    }

    /// "I'm back" on Home: a holiday told ahead doesn't come back tomorrow, and none of its reminders arrives any more.
    func testImBackEndsAHolidayToldAhead() throws {
        _ = try athlete()
        DayStatusStore.schedule(.holiday, from: day(0), days: 4, now: day(-3))
        XCTAssertEqual(DayStatusStore.status(), .holiday)
        DayReset.backToNormal()
        for offset in 0...3 { XCTAssertEqual(DayStatusStore.status(on: day(offset)), .active, "away again on day +\(offset)") }
        XCTAssertEqual(cancelled.map { DayKey.of($0) }, (0...3).map { DayKey.of(day($0)) })
    }

    /// Practice comes back with "I can train after all" only when "Can't train today" had skipped it, and as it was before.
    func testTrainingAfterAllBringsBackOnlyThePracticeItSkipped() throws {
        _ = try athlete()
        let key = DayKey.of(.now)
        defer { UserDefaults.standard.removeObject(forKey: PracticeSkip.withDayKey) }
        for before in [nil, true] as [Bool?] {
            PracticeOverride.set(before, on: key)
            PracticeSkip.cantTrain(skipPractice: true)
            BusyDays.toggle(.now)
            XCTAssertFalse(PracticeSchedule.hasPractice(on: .now))
            DayReset.backToNormal()
            XCTAssertEqual(PracticeOverride.hasPractice(on: key), before)
            XCTAssertFalse(EveningPractice.skipped(on: key))
        }
        // Called off on its own, before "Can't train today".
        PracticeSkip.set()
        PracticeSkip.cantTrain(skipPractice: false)
        BusyDays.toggle(.now)
        DayReset.backToNormal()
        XCTAssertFalse(PracticeSchedule.hasPractice(on: .now), "a cancelled practice came back")
        XCTAssertTrue(EveningPractice.skipped(on: key), "the evening asks about a practice that was off")
    }

    /// "Moved to Thursday" is said only while Thursday still has a workout, under the name it has there now.
    func testMovedToIsSaidOnlyWhileItIsTrue() {
        defer { MovedWorkoutStore.save(nil) }
        let there = day(2)
        func planned(_ items: [TrainingCalendar.Item]) -> (Date) -> PlannedDay? { { PlannedDay(date: $0, items: items) } }
        MovedWorkoutStore.save((date: there, title: "Legs"))
        XCTAssertEqual(MovedWorkoutStore.today(plan: planned([.init(kind: .workout, state: .planned, title: "Legs")]))?.title, "Legs")
        XCTAssertEqual(MovedWorkoutStore.today(plan: planned([.init(kind: .workout, state: .planned, title: "Upper body")]))?.title, "Upper body")
        XCTAssertNil(MovedWorkoutStore.today(plan: planned([.init(kind: .off, state: .planned, title: "Day off")])))
        XCTAssertNil(MovedWorkoutStore.today(plan: { _ in nil }))
    }

    /// Sick, paused, a head injury and pain that stops training never pass through the live page.
    func testTheLivePageStaysClosedWhileTrainingIsHeld() throws {
        XCTAssertFalse(DayChanges.staysClosed)
        IllnessStore.set(.yes)
        XCTAssertTrue(DayChanges.staysClosed)
        IllnessStore.set(nil)
        DayStatusStore.set(.concussion, days: nil)
        XCTAssertTrue(DayChanges.staysClosed)
        DayStatusStore.set(.active, days: nil)
        PainStore.set(PainReport(day: DayKey.of(.now), areas: [.head], level: .some))
        XCTAssertTrue(DayChanges.staysClosed)
    }

    func testACancelledPracticeIsNotBroughtBackByTheCalendar() throws {
        _ = try athlete()
        DayChanges.keep([DayChange(.practice(on: false), day: day(0))])
        let start = day(0).addingTimeInterval(17 * 3600)
        let practice = ScheduleEvent(id: "a", title: "Practice", start: start, end: start.addingTimeInterval(5400), kind: .practice)
        var twice = practice
        twice.id = "b"
        ScheduleStore.imported = ImportedSchedule(byFeed: ["team": [practice], "school": [twice]], fetchedAt: .now)
        XCTAssertFalse(PracticeSchedule.hasPractice(on: .now), "the calendar brought a practice back the athlete said is off")
        DayChanges.takeBack(try XCTUnwrap(DayChanges.last))
        XCTAssertTrue(PracticeSchedule.hasPractice(on: .now))
    }

    func testTheSamePracticeInTwoCalendarsIsOnePractice() async throws {
        let library = try library(), athlete = try athlete()
        let start = day(1).addingTimeInterval(17 * 3600)
        let practice = ScheduleEvent(id: "a", title: "Practice", start: start, end: start.addingTimeInterval(5400), kind: .practice)
        var twice = practice
        twice.id = "b"
        ScheduleStore.imported = ImportedSchedule(byFeed: ["team": [practice], "school": [twice]], fetchedAt: .now)
        let items = plan(athlete, library).day(day(1))?.items ?? []
        XCTAssertEqual(items.filter { $0.kind == .practice }.count, 1, "\(items)")
    }

    /// What the planner saw today, for a failure nobody can look at on a phone.
    private func seen(_ athlete: Athlete, _ library: Catalogue) -> String {
        let gate = PlanningRules.today(athlete, sessions: athlete.sessions)
        let gymDays = WeeklyPlan.generate(for: athlete, catalogue: library)?.sessions.map { DayKey.of($0.date) } ?? []
        let planned = gymDays.contains(DayKey.of(.now))
        let decided = TodayEngine.decision(athlete: athlete, sessions: athlete.sessions, catalogue: library, plannedGymDay: planned)
        return "rules \(gate.decision) \(gate.reasonCodes), days in a row \(decided?.1.daysTrainedInARow ?? -1), gym days \(gymDays), "
            + "decision \(decided.map { "\($0.0.sessionType) \($0.0.reasons.map(\.rawValue))" } ?? "none")"
    }

    /// "Didn't go", then practice after all: the later word counts, trying it saves nothing, and Undo brings "Didn't go" back.
    func testPracticeAfterAllCountsAfterDidntGo() async throws {
        let library = try library(), athlete = try athlete(), key = DayKey.of(.now)
        PracticeOverride.set(false, on: key)
        EveningPractice.setSkipped(true, on: key)
        XCTAssertNil(TodayEngine.practiceRead(on: .now))
        let change = [DayChange(.practice(on: true), day: day(0))]
        let shown = await DayChanges.preview(change, athlete: athlete, catalogue: library)
        XCTAssertTrue(EveningPractice.skipped(on: key), "only looking took \"Didn't go\" away")
        XCTAssertEqual(PracticeOverride.hasPractice(on: key), false)
        XCTAssertTrue(shown.after.day(.now)?.items.contains { $0.kind == .practice } ?? false)
        DayChanges.keep(change)
        XCTAssertNotNil(TodayEngine.practiceRead(on: .now), "the plan still reads the day without practice")
        XCTAssertTrue(DayChanges.takeBack(try XCTUnwrap(DayChanges.last)))
        XCTAssertTrue(EveningPractice.skipped(on: key))
        XCTAssertNil(TodayEngine.practiceRead(on: .now))
    }

    /// Practice is off: the plan is the same whether the team calendar or the athlete says it.
    func testACancelledPracticeCountsTheSameWhoeverSaysIt() throws {
        let library = try library(), athlete = try athlete()
        let yesterday = calendar.component(.weekday, from: day(-1))
        DayChanges.keep([DayChange(.practice(on: false), day: day(0))])
        let bySelf = plan(athlete, library).day(.now)
        XCTAssertNotNil(bySelf?.workout, seen(athlete, library))
        DayChanges.takeBack(try XCTUnwrap(DayChanges.last))
        let week = try XCTUnwrap(calendar.dateInterval(of: .weekOfYear, for: .now))
        ScheduleStore.imported = ImportedSchedule(byFeed: ["team": (0..<7).compactMap { offset -> ScheduleEvent? in
            let start = calendar.date(byAdding: .day, value: offset, to: week.start)!.addingTimeInterval(17 * 3600)
            guard calendar.component(.weekday, from: start) != yesterday else { return nil }
            var practice = ScheduleEvent(id: "\(offset)", title: "Practice", start: start, end: start.addingTimeInterval(5400), kind: .practice)
            practice.cancelled = calendar.isDateInToday(start)
            return practice
        }], fetchedAt: .now)
        let byTeam = plan(athlete, library).day(.now)
        XCTAssertEqual(byTeam?.workout?.exercises.map(\.slug), bySelf?.workout?.exercises.map(\.slug))
        XCTAssertEqual(byTeam?.workout?.minutes, bySelf?.workout?.minutes)
    }

    /// Practice every day of the last week: today is the day off, however little the athlete says they have time for.
    func testNoChangeBringsAWorkoutOnTheSeventhDayInARow() async throws {
        let library = try library(), athlete = try athlete()
        PracticeSchedule.weekdays = Set(1...7)
        let ways: [(String, [DayChange])] = [
            ("practice off", [DayChange(.practice(on: false), day: day(0))]),
            ("practice off, 25 min", Array(brief().prefix(2))),
            ("practice off, no gym", [brief()[0], brief()[2]]),
            ("practice off, 25 min, no gym", brief()),
        ]
        for (name, changes) in ways {
            DayChanges.keep(changes)
            let kept = plan(athlete, library).day(.now)?.workout?.title
            XCTAssertNil(kept, "\(name), kept: \(seen(athlete, library))")
            DayChanges.takeBack(try XCTUnwrap(DayChanges.last))
            let shown = await DayChanges.preview(changes, athlete: athlete, catalogue: library)
            XCTAssertNil(shown.after.day(.now)?.workout?.title, "\(name), tried: \(seen(athlete, library))")
        }
    }

    /// A day the athlete wants to rest doesn't pull a gym day onto it.
    func testARestDayIsNotACancelledPractice() throws {
        _ = try athlete()
        let week = try XCTUnwrap(calendar.dateInterval(of: .weekOfYear, for: .now))
        DayChoiceStore.set(DayAnswer(choices: [.rest]), on: .now)
        XCTAssertEqual(PracticeSchedule.cancelledDays(in: week), [])
        DayChoiceStore.set(DayAnswer(choices: [.gym]), on: .now)
        XCTAssertEqual(PracticeSchedule.cancelledDays(in: week), [day(0)])
    }

    func testANoteStaysOnItsDayInAnotherTimeZone() throws {
        _ = try athlete()
        DayChanges.keep([DayChange(.minutes(25), day: day(1))])
        let note = try XCTUnwrap(told(.time, on: day(1)).first)
        let parts = calendar.dateComponents([.year, .month, .day], from: day(1))
        for hours in [-9, -5, 0, 5, 9] {
            var there = Calendar(identifier: .gregorian)
            there.timeZone = TimeZone(secondsFromGMT: TimeZone.current.secondsFromGMT() + hours * 3600)!
            let sameDate = there.date(from: parts)!
            XCTAssertTrue(note.covers(sameDate, calendar: there), "\(hours) h away the note is on another day")
            XCTAssertFalse(note.covers(there.date(byAdding: .day, value: 1, to: sameDate)!, calendar: there), "\(hours) h away it covers two days")
        }
    }

    // MARK: 6, 13, 18 · nothing from a watch, nothing from the network, a long break

    func testWithoutAnyWatchDataAndAfterALongBreakTheChangesStillWork() async throws {
        let library = try library(), athlete = try athlete()
        let old = Session(startedAt: day(-60).addingTimeInterval(16 * 3600), endedAt: day(-60).addingTimeInterval(17 * 3600), minutes: 60, source: .phone, athlete: athlete)
        athlete.modelContext?.insert(old)
        let shown = await DayChanges.preview([DayChange(.practice(on: false), day: day(0))], athlete: athlete, catalogue: library)
        let before = shown.before.day(.now)?.workout?.reasons.contains(.firstSessionsBack) ?? false
        let after = shown.after.day(.now)?.workout?.reasons.contains(.firstSessionsBack) ?? false
        XCTAssertTrue(!before || after, "saying practice is off switched the careful start after a break off")
        let outcome = await DayChanges.confirm(shown, athlete: athlete, catalogue: library)
        XCTAssertEqual(outcome, .kept)
    }

    // MARK: 10, 19 · a workout under way or done

    func testAWorkoutUnderWayOrDoneIsNotPlannedAgain() async throws {
        let library = try library(), athlete = try athlete()
        let open = Session(startedAt: .now, source: .phone, athlete: athlete)
        athlete.modelContext?.insert(open)
        let set = SetLog(itemSlug: "push-up", setIndex: 0, reps: 8, session: open)
        athlete.modelContext?.insert(set)
        let underWay = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        XCTAssertEqual(underWay.today, .underWay)
        XCTAssertNil(underWay.after.day(.now)?.workout)
        XCTAssertFalse(underWay.differences.contains { calendar.isDateInToday($0.day) && $0.kind != .workout }, "\(underWay.differences)")
        open.endedAt = .now
        open.minutes = 30
        let done = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        XCTAssertEqual(done.today, .done)
        XCTAssertNil(done.after.day(.now)?.workout)
        XCTAssertFalse(done.differences.contains { calendar.isDateInToday($0.day) }, "a day with a workout in it was called a rest day: \(done.differences)")
    }

    // MARK: 11 · safety holds, whatever is tried

    func testNothingTriedOrKeptLiftsASafetyHold() async throws {
        let library = try library(), athlete = try athlete()
        IllnessStore.set(.yes)
        let shown = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        guard case .held(let why) = shown.today else { return XCTFail("ill, but the change says today is \(shown.today)") }
        XCTAssertFalse(why.isEmpty)
        XCTAssertNil(shown.after.day(.now)?.workout, "ill, and a cancelled practice brings a workout")
        _ = await DayChanges.confirm(shown, athlete: athlete, catalogue: library)
        XCTAssertNotNil(TodayEngine.trainingHold(), "keeping a change lifted the hold")
        XCTAssertNil(plan(athlete, library).day(.now)?.workout)
        DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete)
        XCTAssertNotNil(TodayEngine.trainingHold(), "undo lifted the hold")
        XCTAssertNil(plan(athlete, library).day(.now)?.workout)
    }

    func testTheComparisonNamesOpenPain() async throws {
        let library = try library(), athlete = try athlete()
        PainStore.set(PainReport(day: DayKey.of(.now), areas: [.knee], level: .little), on: .now)
        let shown = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        XCTAssertNotNil(shown.after.day(.now)?.workout)
        XCTAssertEqual(shown.stillCounts.first, "Pain: Knee")
    }

    func testIllnessSaidWhileLookingStopsTheOldComparison() async throws {
        let library = try library(), athlete = try athlete()
        let shown = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        IllnessStore.set(.yes)
        await assertStale(shown, athlete, library, "ill since the comparison")
        XCTAssertNil(plan(athlete, library).day(.now)?.workout)
    }

    // MARK: 20 · every screen reads the same day

    func testHomeWorkoutCalendarWatchAndWidgetShowTheKeptPlan() async throws {
        let library = try installedLibrary(), athlete = try athlete()
        let shown = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        let outcome = await DayChanges.confirm(shown, athlete: athlete, catalogue: library)
        XCTAssertEqual(outcome, .kept)
        let workout = try XCTUnwrap(shown.after.day(.now)?.workout)
        // Home and the Workout tab both ask this one question.
        let pick = try XCTUnwrap(TodayEngine.todaysPick(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: library))
        XCTAssertEqual(pick.session.title, workout.title)
        XCTAssertEqual(pick.session.items.map(\.itemSlug), workout.exercises.map(\.slug))
        // The plan of record: Home's days ahead, the calendar, the Lock Screen card.
        let today = try XCTUnwrap(PlanStore.shared.day(on: .now))
        XCTAssertEqual(today.minutes, workout.minutes)
        XCTAssertEqual(today.items, shown.after.day(.now)?.items)
        let watch = WatchTodayPayload.make(athlete: athlete, week: PlanStore.shared.thisWeek)
        XCTAssertEqual(watch.sessionTitle, workout.title)
        XCTAssertEqual(watch.items.map(\.itemSlug), workout.exercises.map(\.slug))
        XCTAssertEqual(watch.days?.first?.items, today.items)
        let widget = WidgetSnapshotWriter.snapshot(for: athlete, week: PlanStore.shared.thisWeek)
        XCTAssertEqual(widget.sessionTitle, workout.title)
        XCTAssertEqual(widget.sessionMinutes, workout.minutes)
        XCTAssertEqual(widget.exerciseCount, workout.exercises.count)
    }

    /// A new phone whose exercises haven't arrived: the week still has its gym days, but nothing says "0 min", and no
    /// screen calls a planned day a rest day while another offers to start it (seen on the Workout tab, 2026-12-27).
    func testWithoutTheExercisesNoScreenInventsAWorkout() async throws {
        let athlete = try athlete(), none = Catalogue(itemsBySlug: [:])
        let plan = PlanStore.work(out: athlete, catalogue: none)
        XCTAssertFalse(plan.weeks.flatMap(\.sessions).isEmpty, "the days are known without the exercises")
        XCTAssertTrue(plan.weeks.flatMap(\.sessions).allSatisfy { $0.items.isEmpty && $0.knownMinutes == nil })
        for day in plan.days {
            XCTAssertNil(day.minutes, day.title)
            XCTAssertFalse(day.items.contains { $0.detail == "About 0 min" }, day.title)
        }
        // Today says the same in the calendar and on Home and Workout.
        let pick = TodayEngine.todaysPick(athlete: athlete, week: plan.thisWeek, catalogue: none)
        let today = try XCTUnwrap(plan.days.first)
        XCTAssertEqual(pick != nil, today.items.contains { $0.kind == .workout && $0.state == .planned })
        XCTAssertNil(pick?.session.knownMinutes)
        // The same week once they are here: real minutes again.
        let ready = PlanStore.work(out: athlete, catalogue: try library())
        XCTAssertTrue(ready.weeks.flatMap(\.sessions).allSatisfy { ($0.knownMinutes ?? 0) > 0 })
    }

    /// Three short nights: the twin says it makes today's session shorter. The athlete then can't train: it stops saying so,
    /// and undo brings it back.
    func testTheTwinTalksOnlyOfASessionThatIsThere() async throws {
        let library = try installedLibrary(), athlete = try athlete()
        let context = try XCTUnwrap(athlete.modelContext)
        for back in 0..<24 {
            let morning = try XCTUnwrap(calendar.date(byAdding: .hour, value: 1, to: day(-back)))
            context.insert(CheckIn(date: morning, sleepQuality: 4, soreness: 2, energy: 4, stress: 2, athlete: athlete))
            MeasuredSleepStore.save(back < 3 ? 6.8 : 8.2, on: morning)
        }
        try context.save()
        PlanStore.shared.rebuild(for: athlete, announce: false)
        let says = { TwinKnowledgeStore.planEffects(athlete, history: nil).contains { $0.id == "agent.sleep" } }
        XCTAssertTrue(PlanStore.shared.day(on: .now)?.items.contains { $0.kind == .workout } == true, "a workout today")
        XCTAssertTrue(says())
        let shown = await DayChanges.preview([DayChange(.cantTrain, day: day(0))], athlete: athlete, catalogue: library)
        let outcome = await DayChanges.confirm(shown, athlete: athlete, catalogue: library)
        XCTAssertEqual(outcome, .kept)
        XCTAssertFalse(says(), "no session today, so none that is shorter")
        XCTAssertTrue(DayChanges.undo(try XCTUnwrap(DayChanges.last), athlete: athlete))
        XCTAssertTrue(says())
    }

    /// Said in words or tapped on the page: the same three changes, the same new plan.
    func testTellingItInWordsShowsTheSamePlanAsTappingIt() async throws {
        let library = try library(), athlete = try athlete()
        let tapped = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        for text in ["Practice is cancelled today, I only have 25 minutes and no gym", "Heute kein Training, ich habe nur 25 Minuten und kein Gym"] {
            let changes = try TellParser.parse(text).proposals.flatMap { try XCTUnwrap(TellView.dayChanges($0), "\($0) doesn't open the comparison") }
            XCTAssertEqual(Set(changes.map(\.what)), Set(brief().map(\.what)), text)
            let told = await DayChanges.preview(changes, athlete: athlete, catalogue: library)
            XCTAssertEqual(told.after, tapped.after, text)
            XCTAssertEqual(told.before, tapped.before, text)
        }
    }

    // MARK: Every sport

    /// The brief's scenario for a few very different sports: always inside the time and without equipment, or no workout at all.
    func testTheScenarioFitsInOtherSports() async throws {
        let library = try library()
        for sport in ["basketball", "swimming", "alpine-skiing", "golf", "wrestling", "track-and-field"] where allSportsBySlug[sport] != nil {
            for key in UserDefaults.standard.dictionaryRepresentation().keys where Self.mine(key) { UserDefaults.standard.removeObject(forKey: key) }
            let athlete = try athlete(sport)
            let shown = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
            guard let workout = shown.after.day(.now)?.workout else { continue }
            XCTAssertLessThanOrEqual(workout.minutes, 28, "\(sport): \(workout.title)")
            XCTAssertFalse(workout.needsEquipment, "\(sport): \(workout.title) needs equipment")
        }
    }

    // MARK: How long the athlete waits

    func testLookingIsNotSlow() async throws {
        let library = try library(), athlete = try athlete()
        _ = plan(athlete, library)
        let start = Date.now
        _ = await DayChanges.preview(brief(), athlete: athlete, catalogue: library)
        let seconds = Date.now.timeIntervalSince(start)
        print("DAY-CHANGE preview of three changes: \(String(format: "%.2f", seconds)) s")
        XCTAssertLessThan(seconds, 8, "a preview of three changes took \(seconds) s on the test machine")
    }

    /// Something hurts today: the later days whose workouts load that place are known, the others stay quiet, and the plan
    /// itself isn't touched.
    func testLaterDaysThatLoadASoreSpotAreKnown() throws {
        let library = try installedLibrary(), athlete = try athlete()
        PlanStore.shared.rebuild(for: athlete, announce: false)
        let before = PlanStore.shared.record?.days
        func facts() -> DayFacts { DayFactsBuilder.build(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: library) }
        XCTAssertTrue((1...6).allSatisfy { facts().painAheadLine(on: day($0)) == nil }, "nothing hurts, and the week speaks of pain")

        let sore: Set<PainArea> = [.knee, .hip, .back, .shoulder]
        PainStore.set(PainReport(day: DayKey.of(.now), areas: Array(sore), level: .little), on: .now)
        let told = facts()
        for offset in 1...6 {
            let date = day(offset)
            let workout = PlanStore.shared.record?.day(on: date, calendar: calendar)?.items.contains { $0.kind == .workout && $0.state == .planned } ?? false
            let items = PlanStore.shared.planned(on: date, calendar: calendar)?.items ?? []
            let loads = workout && items.contains { library.item($0.itemSlug).map { PainFilter.loads($0, areas: sore) } ?? false }
            XCTAssertEqual(told.painAheadLine(on: date) != nil, loads, "day \(offset)")
        }
        XCTAssertTrue((1...6).contains { told.painAheadLine(on: day($0)) != nil }, "knee, hip, back and shoulder hurt, and no workout ahead is said to load them")
        XCTAssertEqual(PlanStore.shared.record?.days, before, "looking changed the plan")
    }
}
