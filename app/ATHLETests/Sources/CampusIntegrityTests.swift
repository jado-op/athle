import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Project 3, Phase 3.0 (docs/CAMPUS-INTEGRITY-3.0.md): one eligibility mechanism, pain on the safety path,
/// scenario semantics, review scoring with stable ids, questions told to ATHLE.
final class CampusIntegrityTests: XCTestCase {
    /// Restricted by the pack (content/src/campus/legacy.js): never shown, never picked.
    let restricted = ["pain", "nu-protein", "su-creatine", "sub-alcohol", "fuel-basics", "hydration", "rc-caffeine-sleep", "am-joints"]

    func testThePackCarriesEligibilityAndHeldLessonsAreHiddenEverywhere() throws {
        let eligibility = try XCTUnwrap(CampusCatalog.eligibility, "the built pack has an eligibility block")
        XCTAssertEqual(eligibility.restricted.count, 44, "36 + 5 retired + 3 held legacy lessons (Phase 3.1B)")
        XCTAssertTrue(eligibility.revoked.isEmpty)
        let shown = Set(campusTopics.flatMap(\.lessons).map(\.id))
        for id in restricted {
            XCTAssertTrue(eligibility.restricted.contains(id), id)
            XCTAssertFalse(shown.contains(id), "\(id) is not in the library")
            XCTAssertNil(LessonPicker.lesson(id), "\(id) can't be opened by id")
            XCTAssertEqual(CampusCatalog.status(of: id), .underReview, id)
            XCTAssertTrue(CampusCatalog.reviewItems(for: id).isEmpty, "\(id) never comes back in review")
        }
        XCTAssertEqual(CampusCatalog.status(of: "no-such-lesson"), .unknown)
        XCTAssertEqual(CampusCatalog.status(of: "sleep-power"), .available)
        for topic in campusTopics where CampusCatalog.reviewRequiredTopics.contains(topic.id) {
            XCTAssertTrue(topic.lessons.allSatisfy { CampusPackStore.lesson($0.id) != nil },
                          "\(topic.id): only reviewed (published) pack lessons may show")
        }
    }

    func testWithoutAnEligibilityBlockItFailsClosed() {
        let open = CampusCatalog.visibleTopics(allCampusTopics, eligibility: nil)
        let ids = Set(open.flatMap(\.lessons).map(\.id))
        XCTAssertFalse(ids.contains("pain"))
        XCTAssertFalse(ids.contains("su-creatine"))
        XCTAssertFalse(ids.contains("sub-alcohol"))
        XCTAssertTrue(ids.contains("sleep-power"), "the rest of Campus stays open")
        let withRevoked = CampusCatalog.visibleTopics(allCampusTopics, eligibility: .init(revoked: ["sleep-power"]))
        XCTAssertFalse(withRevoked.flatMap(\.lessons).contains { $0.id == "sleep-power" }, "a revoked lesson leaves at once")
    }

    func testPainIsNeverAnsweredWithALesson() {
        XCTAssertNil(LessonPicker.forToday(.init(sleepHours: 5, pain: true)))
        XCTAssertNil(CampusRecommend.pick(body: .init(hrvLow: true), day: .init(pain: true)))
    }

    func testNoRecommenderPicksARestrictedLesson() {
        let days: [LessonPicker.Context] = [
            .init(sleepHours: 5.5), .init(daysToGame: 1), .init(examWeek: true), .init(gameYesterday: true),
            .init(hardDayYesterday: true), .init(shortNights: 4), .init(lowConfidence: true), .init(inSeason: true),
            .init(trainingToday: ["power"]), .init(trainingToday: ["strength"]), .init(trainingToday: ["speed"]),
            .init(planReasons: ["PRACTICE_COVERED_CONDITIONING"]), .init(planReasons: ["GAME_TOMORROW"]),
        ]
        let held = Set(CampusCatalog.eligibility?.restricted ?? [])
        for day in days {
            if let id = LessonPicker.forToday(day)?.id { XCTAssertFalse(held.contains(id), id) }
            for body in [CampusRecommend.Body(hrvLow: true), .init(restingRaised: true), .init(lastNight: 5.8, usualNight: 7.5), .init(recoveryPercent: 20)] {
                if let id = CampusRecommend.pick(body: body, day: day)?.id { XCTAssertFalse(held.contains(id), id) }
            }
        }
    }

    func testScenarioSemanticsFallBackToTheVerdict() {
        XCTAssertEqual(CampusChoiceSemantics(kind: "misconception", verdict: .moreInfo), .misconception)
        XCTAssertEqual(CampusChoiceSemantics(kind: "potentially_unsafe", verdict: .unsafe), .potentiallyUnsafe)
        XCTAssertEqual(CampusChoiceSemantics(kind: nil, verdict: .moreInfo), .needsMoreInformation, "older pack: the verdict")
        XCTAssertEqual(CampusChoiceSemantics(kind: "something_new", verdict: .best), .appropriate, "unknown kind: the verdict")
        XCTAssertEqual(CampusChoiceSemantics(kind: "appropriate", verdict: .unsafe), .potentiallyUnsafe, "a disagreeing kind never softens")
        XCTAssertTrue(CampusChoiceSemantics.needsMoreInformation.isAcceptable)
        XCTAssertTrue(CampusChoiceSemantics.reasonableAlternative.isAcceptable)
        XCTAssertTrue(CampusChoiceSemantics.misconception.scoresAsWrong)
        XCTAssertEqual(Set(CampusChoiceSemantics.allCases.map(\.label)).count, 6)
    }

    func testEveryPackChoiceHasAnAgreeingKind() {
        var count = 0
        for lesson in CampusPackStore.shared.lessons {
            for block in lesson.blocks {
                guard case .scenario(let nodes, _) = block else { continue }
                for node in nodes {
                    for choice in node.choices {
                        count += 1
                        XCTAssertNotNil(choice.kind, "\(lesson.id)/\(node.id)")
                        if let kind = choice.kind {
                            XCTAssertTrue(CampusChoiceSemantics(rawValue: kind)?.agrees(with: choice.verdict) == true, "\(lesson.id)/\(node.id): \(kind)")
                        }
                    }
                }
            }
        }
        XCTAssertGreaterThan(count, 300)
    }

    func testReviewItemsHaveStableIdsAndNeverScoreAnAcceptableChoiceWrong() throws {
        let packLesson = try XCTUnwrap(CampusPackStore.shared.lessons.first { !CampusPackStore.reviewItems(for: $0.id).isEmpty })
        let items = CampusPackStore.reviewItems(for: packLesson.id)
        XCTAssertEqual(Set(items.map(\.id)).count, items.count, "ids are unique")
        XCTAssertTrue(items.allSatisfy { $0.id.hasPrefix(packLesson.id + "#") && $0.lessonID == packLesson.id })
        XCTAssertEqual(items.map(\.id), CampusPackStore.reviewItems(for: packLesson.id).map(\.id), "ids are stable")
        let old = CampusCatalog.reviewItems(for: "sleep-power")
        if let first = old.first { XCTAssertEqual(first.id, "sleep-power#q0") }
    }

    func testAWrongOrUnknownAnswerNeverAdvances() {
        let a = CampusQuestion.trueFalse(statement: "A", answer: true, explain: "")
        let b = CampusQuestion.trueFalse(statement: "B", answer: true, explain: "")
        let stray = CampusQuestion.trueFalse(statement: "C", answer: true, explain: "")
        let items = [
            CampusReviewItem(id: "x#q0", lessonID: "x", revision: 1, responseType: .trueFalse, question: a),
            CampusReviewItem(id: "y#q0", lessonID: "y", revision: 1, responseType: .trueFalse, question: b),
        ]
        XCTAssertEqual(CampusCatalog.reviewOutcome(items: items, wrong: []).advanced, ["x", "y"])
        let one = CampusCatalog.reviewOutcome(items: items, wrong: [a])
        XCTAssertEqual(one.advanced, ["y"])
        XCTAssertEqual(one.missed, ["x"])
        XCTAssertEqual(CampusCatalog.reviewOutcome(items: items, wrong: [stray]).advanced, [], "an answer that can't be traced holds everything back")
    }

    func testCountedLearnedDropsHeldLessons() {
        XCTAssertEqual(CampusCatalog.countedLearned(["sleep-power", "su-creatine", "pain"]), ["sleep-power"])
    }

    func testAQuestionToldToAthleFindsALessonNotAChange() {
        let found = CampusCatalog.lessons(answering: "Why are rest days important?")
        XCTAssertFalse(found.isEmpty)
        XCTAssertTrue(found.allSatisfy { CampusCatalog.isVisible($0.id) })
        XCTAssertTrue(CampusCatalog.lessons(answering: "Should I take creatine?").allSatisfy { !$0.id.hasPrefix("su-") },
                      "held supplement lessons never come up")
        XCTAssertTrue(CampusCatalog.lessons(answering: "why?").isEmpty)
    }

    // §15: the countries behind the app's languages have a real help line; dialable digits only.
    func testHelpLinesForEveryLanguageCountry() {
        for region in ["DE", "AT", "CH", "US", "GB", "FR", "ES", "IT", "BR", "CA", "AU", "JP"] {
            let line = SupportResources.resource(region: region)
            XCTAssertNotEqual(line, SupportResources.fallback, region)
            XCTAssertTrue(line.phone?.allSatisfy(\.isNumber) ?? false, region)
            XCTAssertFalse(line.emergency.isEmpty, region)
        }
        XCTAssertEqual(SupportResources.resource(region: "fr").phone, "3114")
    }

    // §14: a lesson is translated whole or shown wholly in English, marked so the reader can say so.
    func testUntranslatedLessonStaysWholeAndIsMarked() {
        // No content translations in the test bundle: a lesson with shown text is incomplete, code-only data is complete.
        XCTAssertTrue(ContentL10n.complete(["id": "x-1", "tags": ["sleep"], "kind": "appropriate"], key: nil))
        XCTAssertFalse(ContentL10n.complete(["id": "x-1", "title": "Sleep and recovery"], key: nil))
        XCTAssertTrue(ContentL10n.complete(["sources": [["title": "A paper title"]]], key: nil), "the bibliography stays English")
        let root: [String: Any] = ["lessons": [["id": "x-1", "title": "Sleep and recovery"]], "name": "Campus"]
        let out = ContentL10n.wholeLessons(root) as? [String: Any]
        let lesson = (out?["lessons"] as? [[String: Any]])?.first
        XCTAssertEqual(lesson?["title"] as? String, "Sleep and recovery")
        XCTAssertEqual(lesson?[ContentL10n.englishMark] as? Bool, true)
        XCTAssertEqual(out?["name"] as? String, "Campus")
    }
}

/// §16: a question to learn from is never a change to the plan; pain in it still goes first.
final class TellQuestionTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2
        return calendar
    }()
    private var now: Date { calendar.date(from: DateComponents(year: 2026, month: 11, day: 18, hour: 18))! }
    private func parse(_ text: String) -> TellParser.Result { TellParser.parse(text, now: now, calendar: calendar) }

    func testQuestionsChangeNothing() {
        for text in ["Why are rest days important?", "Why do I need rest days?", "What should I eat before a game?",
                     "How much sleep do I need", "Do I need a rest day tomorrow?", "Warum sind Ruhetage wichtig?",
                     "Should I skip the gym today?"] {
            let result = parse(text)
            XCTAssertTrue(result.proposals.isEmpty, "\(text): \(result.proposals)")
            XCTAssertEqual(result.questions.count, 1, text)
            XCTAssertTrue(result.unread.isEmpty, "\(text): a question is not 'not understood'")
        }
    }

    func testStatementsAndRequestsStillChangeThePlan() {
        XCTAssertFalse(parse("I want to rest today.").proposals.isEmpty, "a wish is a change request")
        XCTAssertFalse(parse("I can't train today.").proposals.isEmpty)
        XCTAssertFalse(parse("Can you add a game on Saturday?").proposals.isEmpty, "a request phrased as a question")
        XCTAssertFalse(parse("What a game, we won 3-1.").proposals.isEmpty, "an exclamation is not a question")
    }

    func testMixedTextSplitsAndPainComesFirst() {
        let result = parse("My knee hurts. What should I do?")
        XCTAssertTrue(result.proposals.contains { if case .pain(let areas, _) = $0 { areas.contains("knee") } else { false } })
        XCTAssertEqual(result.questions.count, 1)
        let inQuestion = parse("Why does my knee hurt so much?")
        XCTAssertTrue(inQuestion.proposals.allSatisfy { if case .pain = $0 { true } else { false } }, "only pain is read out of a question")
        XCTAssertFalse(inQuestion.proposals.isEmpty, "pain in a question still takes the safety path")
        let head = parse("I hit my head, is that bad?")
        XCTAssertTrue(head.proposals.contains(.headKnock))
        XCTAssertNotNil(head.safety)
        let mixed = parse("Exams next week. Why is sleep important?")
        XCTAssertTrue(mixed.proposals.contains { if case .examWeek = $0 { true } else { false } })
        XCTAssertEqual(mixed.questions.count, 1)
    }
}

final class CampusRouteLocalizationTests: XCTestCase {
    func testCampusCodesNeverBecomeTranslatedText() {
        for route in ["checkin", "support", "emergency"] {
            XCTAssertFalse(ContentL10n.translatable(key: "personalRoute", value: route))
            XCTAssertFalse(ContentL10n.translatable(key: "route", value: route))
        }
        XCTAssertTrue(ContentL10n.skippedSubtrees.contains("learningEvidence"))
        XCTAssertTrue(ContentL10n.translatable(key: "text", value: "Someone to talk to"))
    }

    #if os(iOS)
    func testAllBundledLanguagesKeepHelpRoutesAndMetadata() throws {
        let resources = try XCTUnwrap(Bundle(for: CampusRouteLocalizationTests.self).resourceURL)
        func routes(_ pack: CampusPackContent) -> [String: String] {
            var out: [String: String] = [:]
            for lesson in pack.lessons {
                for (index, block) in lesson.blocks.enumerated() {
                    let key = "\(lesson.id)#\(index)"
                    if case .scenario(_, let route) = block { out[key] = route?.rawValue }
                    if case .safety(_, let route) = block { out[key] = route.rawValue }
                }
            }
            return out
        }
        let raw = Data(campusPackJSON.utf8)
        let baseline = try JSONDecoder().decode(CampusPackContent.self, from: raw)
        let expected = routes(baseline)
        XCTAssertTrue(expected.values.contains("support"))
        var fixture = try XCTUnwrap(JSONSerialization.jsonObject(with: raw) as? [String: Any])
        let registry = ["lesson": "confidence", "method": "application"]
        fixture["learningEvidence"] = registry
        let sample = try JSONSerialization.data(withJSONObject: fixture)
        for code in AppLanguage.supported {
            let bytes: Data
            if code == "en" {
                bytes = sample
            } else {
                let directory = resources.appendingPathComponent(code + ".lproj")
                let tables = try XCTUnwrap(Bundle(url: directory), code)
                for table in ["Content", "Localizable"] {
                    XCTAssertNotNil(tables.url(forResource: table, withExtension: "strings"), code)
                }
                bytes = ContentL10n.localize(sample) { AppLanguage.Store.content($0, in: tables) }
            }
            let result = try XCTUnwrap(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
            let lessons = try XCTUnwrap(result["lessons"] as? [[String: Any]])
            XCTAssertFalse(lessons.contains { $0[ContentL10n.englishMark] as? Bool == true }, code)
            var payload = result
            payload.removeValue(forKey: "learningEvidence")
            let pack = try JSONDecoder().decode(CampusPackContent.self, from: JSONSerialization.data(withJSONObject: payload))
            if code != "en" {
                XCTAssertNotEqual(pack.lessons.map(\.title), baseline.lessons.map(\.title), code)
            }
            XCTAssertEqual(routes(pack), expected, code)
            XCTAssertEqual(result["learningEvidence"] as? [String: String], registry, code)
        }
    }
    #endif
}
