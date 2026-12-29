import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// "Why this one?" in plain words (#40: F084, F096, F166, F252, DE02): each question once, the body never folded away, whole
/// sentences, no trainer's words.
final class PlanExplanationTests: XCTestCase {
    private static let catalogue: Catalogue = {
        let dist = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "content/dist")
        let fallback = URL(fileURLWithPath: ProcessInfo.processInfo.environment["AOS_CONTENT_DIST"] ?? "/root/fitness/content/dist")
        return CatalogueLoader.load(from: FileManager.default.fileExists(atPath: dist.path) ? dist : fallback)
    }()
    private let gym: Set<String> = ["dumbbell", "barbell", "rack", "bench", "pull-up-bar", "band", "box", "med-ball", "wall", "kettlebell", "weight-plate",
                                    "trap-bar", "cable-machine", "lat-pulldown", "foam-roller", "jump-rope", "space-run", "space-jump", "space-throw"]

    private func day(_ change: (inout TrainingDay) -> Void = { _ in }) -> TrainingDay {
        var day = TrainingDay(date: Date(timeIntervalSince1970: 1_790_000_000), phase: .offSeason, age: 16, experience: .intermediate,
                              demands: SportDemandsTable.demands(sport: Self.catalogue.sportsBySlug["soccer"], position: nil), plannedGymDay: true)
        change(&day)
        return day
    }

    private func why(_ day: TrainingDay, requested: SessionType? = nil) -> (GeneratedSession, PlanExplanation) {
        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug["soccer"], equipment: gym, seed: "t")
        let session = SessionBuilder.build(SessionPlanner.decide(day, requested: requested), day: day, kit: kit)
        return (session, session.explanation!)
    }

    /// Somebody new may have lifted yesterday, somewhere else: ATHLE says what it plans, never what they didn't do.
    func testNobodyNewIsToldThatTheirLegsNeverLifted() {
        func said(_ trained: Bool) -> String {
            var decision = SessionPlanner.decide(day { $0.hasTrainedBefore = trained }, requested: .afterPractice)
            decision.reasons = [.weeklyHeavyLegs]
            let one = day { $0.hasTrainedBefore = trained }
            return PlanExplanation.summary(decision, day: one, conditioning: nil, easing: []) + " "
                + PlanExplanation.reasonLines(decision, day: one).map(\.line).joined(separator: " ")
        }
        XCTAssertTrue(said(true).contains("for a week"), said(true))
        XCTAssertFalse(said(false).contains("for a week"), said(false))
        XCTAssertTrue(said(false).contains("One leg lift for strength this week."), said(false))
    }

    private var days: [TrainingDay] {
        [day(), day { $0.practice = .normal }, day { $0.practice = .hard }, day { $0.daysToNextGame = 1 }, day { $0.daysToNextGame = 2 },
         day { $0.said = [.gym] }, day { $0.said = [.light] }, day { $0.said = [.rest] }, day { $0.painAreas = [.knee] },
         day { $0.painReturn = [.knee: 2] }, day { $0.pullBehind = true }, day { $0.setsFull = [.upper] }, day { $0.deloadWeek = true },
         day { $0.legCardio = LegCardio(activity: "Run", daysAgo: 1, recoveryDays: 2) }, day { $0.readiness = .belowNormal }, day { $0.travelling = true },
         day { $0.twin = [.shortSleepRun, .flatDays] }, day { $0.gymComeback = true }, day { $0.plannedGymDay = false },
         day { $0.context.fatigue[.lower] = 2; $0.said = [.gym] }]
    }

    func testEveryQuestionStandsThereOnce() {
        for d in days {
            let (_, e) = why(d)
            let questions: [String] = e.parts.map(\.question)
            XCTAssertEqual(questions.count, Set(questions).count, "\(questions)")
        }
        // Told and chosen on one day (F166): one answer with both.
        let both = why(day { $0.context.fatigue[.lower] = 2; $0.said = [.gym] }, requested: .gymDevelopment).1
        let told = both.parts.first { $0.question == "What did you tell ATHLE?" }?.answer ?? ""
        XCTAssertTrue(told.contains("You said: ") && told.contains("tired"), told)
    }

    func testNoTrainerWordsWhereEverybodyReads() {
        let banned = ["anchor", "primer", "conditioning", "readiness", "strain", "trunk", "movement prep", "programmed", "baseline", "evidence",
                      "all-out", "exposure", "reps left", "deload"]
        for d in days {
            let (session, e) = why(d)
            var said: [String] = [session.title, e.summary]
            for part in e.parts { said += [part.question, part.answer] }
            for line in e.today ?? [] { said.append(line.line) }
            for item in session.items { said += [item.rationale, item.effort ?? "", item.block?.title ?? ""] }
            let text = said.joined(separator: " ").lowercased()
            for word in banned { XCTAssertFalse(text.contains(word), "“\(word)”: \(text)") }
        }
    }

    func testTheBodyIsNeverFoldedAwayAndPainComesFirst() {
        let hurt = why(day { $0.painAreas = [.knee]; $0.readiness = .belowNormal; $0.pullBehind = true; $0.said = [.gym]; $0.daysToNextGame = 2 }, requested: .gymDevelopment).1
        XCTAssertTrue(hurt.pain?.first?.contains("Knee") ?? false)
        XCTAssertEqual(hurt.parts.first?.question, "What about the pain?")
        for d in days {
            let (session, e) = why(d)
            let reasons = Set(session.decision?.reasons ?? [])
            guard let decision = session.decision else { continue }
            for reason in PlanReason.shown where reasons.contains(reason) {
                guard let line = reason.line(day: d, decision: decision), line.fromBody else { continue }
                XCTAssertTrue(e.today?.contains { $0.line == line.line } ?? false, "\(line.line) is hidden")
            }
        }
    }

    func testTheSentenceFitsTheExercise() {
        // N019: "Throws…" only above a throw. N020: no "after running" on a bike day.
        for d in days {
            for item in why(d).0.items {
                let info = Self.catalogue.item(item.itemSlug)
                if item.itemSlug.contains("push-up") { XCTAssertFalse(item.rationale.lowercased().contains("throws "), "\(item.itemSlug): \(item.rationale)") }
                if item.rationale.lowercased().contains("throws") { XCTAssertEqual(info?.planProfile.pattern, "throw", "\(item.itemSlug): \(item.rationale)") }
                XCTAssertFalse(item.rationale.contains("after running"))
                if item.rationale.contains("Push-ups") { XCTAssertTrue(item.itemSlug.contains("push-up"), item.itemSlug) }
            }
        }
    }

    func testPrivateReasonsStayOffTheLockScreen() {
        // "It starts light" says nothing about anybody's body.
        for reason in PlanReason.allCases where reason != .firstSessionsBack {
            guard let line = reason.line(day: day { $0.legCardio = LegCardio(activity: "Run", daysAgo: 1, recoveryDays: 2) },
                                         decision: SessionPlanner.decide(day())), line.fromBody else { continue }
            XCTAssertNil(PlanExplanation.lockScreenBecause([reason]), "\(reason) tells about the body")
        }
    }

    func testEasingBackHasAShortLineForTheWorkout() {
        XCTAssertEqual(PainReturn.shortLine(area: .knee, day: 2), "Knee: day 2 of 10 back. Light work only.")
        XCTAssertNil(PainReturn.shortLine(area: .knee, day: 11))
    }

    func testAFastPushUpIsNeverCalledAThrow() {
        XCTAssertNotNil(Self.catalogue.item("plyo-push-up"))
        for why in [FastWorkReason.throwing, FastWorkReason.fewThrows] {
            XCTAssertEqual(FastWorkReason.fitting(why, slug: "plyo-push-up"), "Fast push-ups train power without tiring your legs.")
            XCTAssertEqual(FastWorkReason.fitting(why, slug: "med-ball-slam"), why)
        }
    }

    /// An explanation saved by an older build has only a summary and parts; a new one is still readable by it.
    func testAnOlderExplanationStillDecodes() throws {
        let old = Data(#"{"summary":"S","parts":[{"question":"Q","answer":"A"}]}"#.utf8)
        let read = try JSONDecoder().decode(PlanExplanation.self, from: old)
        XCTAssertEqual(read.parts.first?.answer, "A")
        XCTAssertNil(read.today)
    }
}
