import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// One lesson, one page of two minutes (#40, canon 3.5): the answer first, nothing lost, no safety text folded.
final class CampusShortTests: XCTestCase {
    private var lessons: [CampusRichLesson] { CampusPackStore.shared.lessons }

    private func text(_ part: CampusShort.Part) -> String { CampusShort.words(part).joined(separator: " ") }

    func testEveryRowBelongsToItsLesson() {
        XCTAssertEqual(CampusAnswers.all.count, 91)
        XCTAssertEqual(CampusAnswers.byID.count, 91)
        for row in CampusAnswers.all {
            guard let lesson = CampusPackStore.lesson(row.id) else { XCTFail(row.id); continue }
            XCTAssertEqual(row.revision, lesson.revision, row.id)
            guard case .explanation = lesson.blocks[row.short] else { XCTFail("\(row.id): block \(row.short) is no paragraph"); continue }
            XCTAssertLessThanOrEqual(row.title.split(separator: " ").count, 9, row.title)
            for index in row.open { XCTAssertTrue(lesson.blocks.indices.contains(index), row.id) }
        }
        XCTAssertEqual(CampusAnswers.all.filter { !$0.checked }.map(\.id), [], "a sentence that doesn't match its lesson is switched off here on purpose")
        for id in CampusStart.newcomer + CampusStart.trained { XCTAssertTrue(CampusCatalog.isVisible(id), id) }
    }

    func testOnlyACheckedSentenceIsShown() throws {
        let checked = try XCTUnwrap(CampusPackStore.lesson("adaptation"))
        XCTAssertEqual(checked.short.title, "When do you actually get fitter?")
        XCTAssertEqual(checked.short.firstSentence, "Not while you train.")
        XCTAssertEqual(checked.earlierTitle, checked.title)
    }

    func testNoSafetyTextIsFolded() {
        let advice = ["get it checked", "get checked", "doctor", "medical staff", "Need to talk to someone", "someone you trust", "responsible adult",
                      "trusted adult", "telling someone", "worn out, talk", "sports dietitian"]
        for lesson in lessons {
            let short = lesson.short
            let shown = short.open.map(text).joined(separator: " ") + (short.paragraph ?? "") + (short.closing ?? "")
            for block in lesson.blocks { if case .safety(let safety, _) = block { XCTAssertTrue(shown.contains(safety), lesson.id) } }
            for part in short.rest {
                guard case .block(.explanation(_, let body, _)) = part else { continue }
                for word in advice where body.contains(word) { XCTFail("\(lesson.id) folds “\(word)”: \(body.prefix(90))") }
            }
        }
    }

    func testNothingOfALessonIsLost() {
        for lesson in lessons {
            let short = lesson.short
            var pictures = [short.picture].compactMap { $0 }
            var questions = Set(short.nodes.map(\.prompt))
            var paragraphs = Set([short.answer, short.paragraph, short.closing].compactMap { $0 })
            for part in short.open + short.rest {
                switch part {
                case .research(_, let charts): pictures += charts
                case .block(.visual(let id)): pictures.append(id)
                case .block(.scenario(let nodes, _)): questions.formUnion(nodes.map(\.prompt))
                case .block(.explanation(_, let body, _)), .block(.opening(let body)), .block(.closing(let body)): paragraphs.insert(body)
                default: break
                }
            }
            var count = 0
            for (index, block) in lesson.blocks.enumerated() {
                switch block {
                case .visual(let id): XCTAssertTrue(pictures.contains(id), "\(lesson.id) \(id)")
                case .scenario(let nodes, _):
                    count = nodes.count
                    for node in nodes where CampusAnswers.reworded[lesson.id]?["\(index).\(node.id)"] == nil { XCTAssertTrue(questions.contains(node.prompt), "\(lesson.id) \(node.id)") }
                case .explanation(_, let body, _):
                    if CampusAnswers.reworded[lesson.id]?["\(index)"] == nil { XCTAssertTrue(paragraphs.contains(body), "\(lesson.id) \(index)") }
                case .opening(let body), .closing(let body): XCTAssertTrue(paragraphs.contains(body), "\(lesson.id) \(index)")
                default: break
                }
            }
            XCTAssertGreaterThanOrEqual(questions.count, count, lesson.id)
        }
    }

    func testTheShortPartIsShort() {
        for lesson in lessons {
            XCTAssertLessThanOrEqual(lesson.short.minutes, 4, lesson.id)
            XCTAssertLessThanOrEqual(lesson.short.nodes.count, 2, lesson.id)
        }
        let two = lessons.filter { $0.short.minutes <= 2 }.count
        XCTAssertGreaterThan(two, 60, "most lessons take two minutes")
    }

    func testAChangedLessonFoldsNoAdvice() throws {
        let old = try XCTUnwrap(CampusPackStore.lesson("coach"))
        var wire = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(campusPackJSON.utf8)) as? [String: Any])
        let all = try XCTUnwrap(wire["lessons"] as? [[String: Any]])
        wire["lessons"] = all.map { lesson -> [String: Any] in
            var lesson = lesson
            if lesson["id"] as? String == "coach" { lesson["revision"] = old.revision + 1 }
            return lesson
        }
        let pack = try JSONDecoder().decode(CampusPackContent.self, from: JSONSerialization.data(withJSONObject: wire))
        let changed = try XCTUnwrap(pack.lessons.first { $0.id == "coach" })
        XCTAssertEqual(changed.shownTitle, old.title, "a title was compared with one revision only")
        XCTAssertNil(changed.earlierTitle)
        XCTAssertFalse(changed.short.hasAnswer)
        guard case .opening(let own) = changed.blocks[0] else { return XCTFail("opening") }
        XCTAssertEqual(changed.short.answer, own)
        XCTAssertFalse(changed.short.rest.contains { if case .block(.explanation) = $0 { true } else { false } })
    }

    func testResearchHasAPlainLineAndNoDoubleExampleTag() {
        for lesson in lessons {
            let short = lesson.short
            for part in short.open + short.rest {
                if case .research(.evidence(_, _, let simple, _, _), _) = part { XCTAssertNotNil(simple, lesson.id) }
                if case .block(.visual(let id)) = part { XCTAssertNotEqual(CampusPackStore.visual(id)?.chartType, "interval", "\(lesson.id) \(id)") }
                if case .block(.example(_, let body)) = part { XCTAssertFalse(body.hasPrefix("A made-up example."), lesson.id) }
            }
        }
        let recovery = CampusPackStore.lesson("bs-recovery-strain")?.short
        let all = ((recovery?.open ?? []) + (recovery?.rest ?? [])).map(text).joined(separator: " ")
        XCTAssertFalse(all.contains("34–66 Moderate") || all.contains("Moderate is normal"))
        XCTAssertFalse(all.contains("Recovered"))
        XCTAssertTrue(all.contains("How ATHLE works out Trained today"))
        for old in ["works out Strain", "Strain adds up", "Strain uses", "Strain describes", "Strain is not"] { XCTAssertFalse(all.contains(old), old) }
    }

    func testReviewQuestionsHaveThreeAnswersAndNeverPunishAReasonableOne() throws {
        for id in CampusStart.newcomer + CampusStart.trained + ["ts-specificity", "am-mobility-stability", "bs-hrv", "dg-sleep", "game-plan"] {
            let lesson = try XCTUnwrap(CampusPackStore.lesson(id))
            let node = try XCTUnwrap(lesson.short.nodes.first)
            XCTAssertGreaterThanOrEqual(node.choices.count, 3, id)
        }
        for lesson in lessons {
            for node in lesson.short.nodes {
                guard let review = CampusReviewQuestion.make(node, lesson: lesson), case .choice(_, let options, let answer, _) = review.item.question else { continue }
                XCTAssertLessThanOrEqual(options.count, 3)
                XCTAssertNil(review.acceptable[answer])
                for (index, option) in options.enumerated() where index != answer {
                    let choice = try XCTUnwrap(node.choices.first { $0.text == option })
                    XCTAssertEqual(review.acceptable[index] != nil, choice.semantics.isAcceptable, lesson.id)
                }
            }
        }
    }

    func testFirstSentence() {
        XCTAssertEqual(CampusShort.firstSentence("No. Being sore mostly means your body did something new."), "No. Being sore mostly means your body did something new.")
        XCTAssertEqual(CampusShort.firstSentence("Tie it to a moment you'll notice: \"After school, I pack my bag.\""), "Tie it to a moment you'll notice: \"After school, I pack my bag.\"")
        XCTAssertEqual(CampusShort.firstSentence("練習中ではありません。その後です。"), "練習中ではありません。")
        XCTAssertEqual(CampusShort.withoutFirstSentence("A made-up example. Maya, 16."), "Maya, 16.")
    }

    // MARK: The card

    private let lesson = CampusCard.Lesson(id: "a", title: "When?", line: "Not now.", minutes: 2)
    private let pick = CampusCard.Lesson(id: "b", title: "What?", line: "You slept less.", minutes: 2)

    func testTheCard() throws {
        var f = CampusCard.Facts()
        XCTAssertNil(CampusCard.decide(f))
        f.next = lesson
        var card = try XCTUnwrap(CampusCard.decide(f))
        XCTAssertEqual([card.label, card.title, card.line, card.button], ["Start here", "When?", "Not now.", "Read, 2 min"])
        f.read = 1
        XCTAssertEqual(CampusCard.decide(f)?.label, "Today's lesson")
        f.picked = pick; f.left = 3
        card = try XCTUnwrap(CampusCard.decide(f))
        XCTAssertEqual([card.label, card.line, card.lessonID], ["Picked for you", "You slept less.", "b"])
        XCTAssertNil(card.allowance, "no limit is announced while it doesn't matter")
        f.left = 1
        XCTAssertEqual(CampusCard.decide(f)?.allowance, "1 new lesson left today.")
        f.doneToday = true
        card = try XCTUnwrap(CampusCard.decide(f))
        XCTAssertEqual([card.label, card.title, card.link], ["Done for today", "Next: What?", "Read one more"])
        XCTAssertNil(card.button)
        f.left = 0
        XCTAssertEqual(CampusCard.decide(f)?.opensPro, true)
        f.opened = lesson
        card = try XCTUnwrap(CampusCard.decide(f))
        XCTAssertEqual(card.label, "Keep reading")
        XCTAssertFalse(card.opensPro)
        XCTAssertEqual(card.lessonID, "a")
        f.unwell = true
        card = try XCTUnwrap(CampusCard.decide(f))
        XCTAssertFalse(card.coloured)
        XCTAssertNil(card.button)
        XCTAssertEqual(card.lessonID, "a", "nothing a reading picked")
    }

    func testOnlyTheBegunLessonOpensAfterTheLimit() {
        XCTAssertTrue(CampusPlace.opens("adaptation", learned: [], left: 0, begun: "adaptation"))
        XCTAssertFalse(CampusPlace.opens("ts-soreness", learned: [], left: 0, begun: "adaptation"))
        XCTAssertFalse(CampusPlace.opens("ts-soreness", learned: [], left: 0, begun: nil))
        XCTAssertTrue(CampusPlace.opens("ts-soreness", learned: ["ts-soreness"], left: 0, begun: nil))
        XCTAssertTrue(CampusPlace.opens("ts-soreness", learned: [], left: 1, begun: nil))
        XCTAssertTrue(CampusPlace.opens("ts-soreness", learned: [], left: nil, begun: nil))
    }

    func testEveryLessonDueForReviewAsksSomething() {
        XCTAssertTrue(CampusCatalog.isReviewable("iq-decide-first"))
        for id in CampusCatalog.visibleIDs where CampusCatalog.isReviewable(id) {
            let questions = CampusReviewQuestion.forLessons([id])
            XCTAssertFalse(questions.isEmpty, id)
            XCTAssertTrue(questions.allSatisfy { $0.item.lessonID == id }, id)
        }
    }

    func testAllReadMeansEveryVisibleLesson() {
        let all = CampusCatalog.visibleIDs
        XCTAssertTrue(CampusCatalog.allRead(all.union(["gone"])))
        XCTAssertFalse(CampusCatalog.allRead(all.subtracting(["ts-soreness"])))
        // Hurt, only body lessons left: no neutral lesson, but not everything is read.
        let body = Set(campusTopics.filter { ["injury-anatomy", "body-signals", "training-science"].contains($0.id) }.flatMap(\.lessons).map(\.id))
        XCTAssertNil(CampusStart.next(learned: all.subtracting(body), regular: false, watch: true, careful: true))
        XCTAssertFalse(CampusCatalog.allRead(all.subtracting(body)))
    }

    func testTheFirstFiveCoverDifferentTopics() {
        var learned: Set<String> = []
        var order: [String] = []
        for _ in 0..<8 {
            guard let next = CampusStart.next(learned: learned, regular: false, watch: false) else { break }
            order.append(next.id)
            learned.insert(next.id)
        }
        XCTAssertEqual(Array(order.prefix(5)), CampusStart.newcomer)
        XCTAssertFalse(order.contains { $0.hasPrefix("bs-") }, "watch lessons wait for a watch")
        let areas = Set(order.suffix(3).compactMap { GrowArea.of(lesson: $0) })
        XCTAssertGreaterThan(areas.count, 1)
        XCTAssertEqual(CampusStart.next(learned: [], regular: true, watch: false)?.id, "ts-sets-reps")
        let careful = CampusStart.next(learned: [], regular: false, watch: true, careful: true)?.id
        XCTAssertEqual(careful, "sr-how-much")
        // Everything read but the watch lessons: they come last.
        let rest = Set(campusTopics.filter { $0.id != "body-signals" }.flatMap(\.lessons).map(\.id))
        XCTAssertEqual(CampusStart.next(learned: rest, regular: false, watch: false).map { $0.id.hasPrefix("bs-") }, true)
    }

    func testThePlaceIsKeptUntilTheLessonIsDone() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "CampusShortTests"))
        defaults.removePersistentDomain(forName: "CampusShortTests")
        CampusPlace.keep("a", block: "question", defaults)
        XCTAssertEqual(CampusPlace.lesson(defaults), "a")
        XCTAssertEqual(CampusPlace.block(in: "a", defaults), "question")
        XCTAssertNil(CampusPlace.block(in: "b", defaults))
        CampusPlace.done("b", defaults)
        XCTAssertEqual(CampusPlace.lesson(defaults), "a")
        CampusPlace.done("a", defaults)
        XCTAssertNil(CampusPlace.lesson(defaults))
    }
}

/// Long reads start with what to do this week (#40, decision 15).
final class LongReadsTests: XCTestCase {
    private func words(_ id: String) throws -> LongReads.Words {
        LongReads.words(for: try XCTUnwrap(AcademyContent.briefing(id)), family: .general)
    }

    func testEveryLongReadHasThreeStepsAndAHelpLine() throws {
        XCTAssertFalse(AcademyContent.briefings.isEmpty)
        for briefing in AcademyContent.briefings {
            XCTAssertNotNil(LongReads.byID[briefing.id], briefing.id)
            let short = LongReads.words(for: briefing, family: .general)
            XCTAssertEqual(short.steps.count, 3, briefing.id)
            for text in [short.title, short.line, short.help ?? "", short.helpAlways, short.emptyChart, short.withoutChart ?? ""] + short.steps {
                XCTAssertFalse(text.contains("{"), text)
            }
            XCTAssertLessThanOrEqual(short.title.split(separator: " ").count, 8)
            // The paragraph after the chart has a version for somebody without one, when it is about the chart.
            for chapter in briefing.chapters {
                for (index, block) in chapter.blocks.enumerated() where block.kind == .yourData {
                    let next = chapter.blocks.indices.contains(index + 1) ? chapter.blocks[index + 1] : nil
                    if next?.kind == .p { XCTAssertNotNil(short.withoutChart, briefing.id) }
                }
            }
            XCTAssertFalse(briefing.chapters.flatMap(\.blocks).contains { ($0.text ?? "").contains("bars dip") }, "the chart is a line (N063)")
        }
        XCTAssertEqual(try words("sleep-before-games").title, "Sleep before a big game")
    }

    func testTrainingStepsWaitWhileSomethingHurts() throws {
        XCTAssertTrue(LongReads.steps(try words("strength-into-speed"), held: true).isEmpty)
        XCTAssertEqual(LongReads.steps(try words("strength-into-speed"), held: false).count, 3)
        XCTAssertEqual(LongReads.steps(try words("sleep-before-games"), held: true).count, 3)
        for briefing in AcademyContent.briefings {
            let short = LongReads.words(for: briefing, family: .general)
            XCTAssertEqual(short.helpAlways, "If something hurts, or something feels heavy for a while, talk to a parent, your coach or a doctor.", briefing.id)
            XCTAssertNotNil(short.help, "its own line stays too: \(briefing.id)")
        }
    }

    func testReadOnesMoveToTheEnd() {
        let all = AcademyContent.briefings
        guard all.count >= 3 else { return XCTFail("long reads") }
        let order = LongReads.ordered(all, read: [all[0].id], assigned: [all[2].id]).map(\.id)
        XCTAssertEqual(order.first, all[2].id)
        XCTAssertEqual(order.last, all[0].id)
    }

    func testTheChartSaysItsNumbers() throws {
        let day = Date(timeIntervalSince1970: 1_790_000_000)
        let points = [7.5, 8, 6.5, 7.75, 6].enumerated().map { TwinPoint(date: day.addingTimeInterval(Double($0.offset) * 86_400), value: $0.element, marked: [2, 4].contains($0.offset)) }
        let evidence = TwinEvidence(style: .bars, points: points, unit: "h", caption: "")
        let reading = try XCTUnwrap(LongReads.reading(evidence))
        XCTAssertEqual(reading.usual, 7.75)
        XCTAssertEqual(reading.marked, 6.25)
        XCTAssertEqual(LongReads.text(3, unit: "/5"), "3 of 5")
        XCTAssertEqual(LongReads.text(4.2, unit: "%"), "+4 %")
        XCTAssertNil(LongReads.reading(TwinEvidence(style: .bars, points: points.filter { !$0.marked }, unit: "h", caption: "")))
    }
}
