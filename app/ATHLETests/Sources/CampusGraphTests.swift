import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Campus's knowledge graph (Phase 3.1): it decodes from the pack, skips what it doesn't know, and Read next
/// follows it — an unread base first, then the next step — only through lessons the library can show.
final class CampusGraphTests: XCTestCase {
    private let json = """
    {"version":1,
     "concepts":{
       "ts.adapt":{"lessons":["adaptation"],"contexts":["after-a-hard-day"]},
       "ts.effort":{"lessons":["ts-sets-reps"]},
       "ts.progress":{"lessons":["ts-more-less"]},
       "ts.vary":{"lessons":["ts-vary"]},
       "bs.usual":{"lessons":["bs-trends"]},
       "ts.noise":{"lessons":["what-matters","hidden-lesson"]}
     },
     "edges":[
       ["ts.progress","ts.adapt","builds_on"],
       ["ts.progress","ts.effort","builds_on"],
       ["ts.vary","ts.progress","deepens"],
       ["ts.noise","ts.progress","deepens"],
       ["bs.usual","ts.noise","same_mechanism"],
       ["ts.adapt","ts.vary","a_relation_from_a_later_pack"]
     ],
     "pathways":[{"id":"how-training-works","steps":["ts.adapt","ts.effort","ts.progress","ts.vary"]}]}
    """

    private func graph() throws -> CampusGraph {
        try JSONDecoder().decode(CampusGraph.self, from: Data(json.utf8))
    }

    func testDecodesAndSkipsAnEdgeTypeThisBuildDoesntKnow() throws {
        let g = try graph()
        XCTAssertEqual(g.concepts.count, 6)
        XCTAssertEqual(g.edges.count, 5, "the unknown relation is skipped, not fatal")
        XCTAssertEqual(g.concepts["ts.adapt"]?.contexts, ["after-a-hard-day"])
        XCTAssertEqual(g.pathways.first?.steps.count, 4)
    }

    func testAnUnreadBaseComesFirstThenTheNextStep() throws {
        let g = try graph()
        let next = g.next(after: "ts-more-less", learned: [], visible: { _ in true })
        XCTAssertEqual(next.map(\.lessonID), ["adaptation", "ts-sets-reps"])
        XCTAssertEqual(next.map(\.why), [.readFirst, .readFirst])
        // Once the base is read, the next steps lead.
        let later = g.next(after: "ts-more-less", learned: ["adaptation", "ts-sets-reps"], visible: { _ in true })
        XCTAssertEqual(later.map(\.lessonID), ["what-matters", "ts-vary"])
        XCTAssertEqual(later.map(\.why), [.nextStep, .nextStep])
    }

    func testOnlyLessonsTheLibraryCanShowAndNeverTheLessonItself() throws {
        let g = try graph()
        let next = g.next(after: "bs-trends", learned: [], visible: { $0 != "what-matters" })
        XCTAssertEqual(next.map(\.lessonID), ["hidden-lesson"], "a hidden first lesson falls through to the concept's next one")
        XCTAssertTrue(g.next(after: "bs-trends", learned: [], visible: { _ in false }).isEmpty)
        XCTAssertTrue(g.next(after: "not-in-the-graph", learned: [], visible: { _ in true }).isEmpty)
        for s in g.next(after: "adaptation", learned: [], visible: { _ in true }, limit: 10) { XCTAssertNotEqual(s.lessonID, "adaptation") }
    }

    func testAPathwayIsCutToWhatCanBeShown() throws {
        let g = try graph()
        let path = try XCTUnwrap(g.pathways.first)
        XCTAssertEqual(g.lessons(on: path, visible: { _ in true }), ["adaptation", "ts-sets-reps", "ts-more-less", "ts-vary"])
        XCTAssertEqual(g.lessons(on: path, visible: { $0 != "ts-vary" }), ["adaptation", "ts-sets-reps", "ts-more-less"])
        XCTAssertNil(g.lessons(on: path, visible: { $0 == "adaptation" }), "fewer than three steps: no pathway")
    }

    func testAPackWithoutAGraphStillDecodes() throws {
        let old = #"{"contentVersion":"1","schemaVersion":1,"checked":"","reviewNote":"","lessons":[],"claims":[],"visuals":[],"sources":[]}"#
        let pack = try JSONDecoder().decode(CampusPackContent.self, from: Data(old.utf8))
        XCTAssertNil(pack.graph)
    }

    func testTheBundledPackCarriesTheGraphWithCodeKeysOnly() throws {
        let graph = try XCTUnwrap(CampusPackStore.shared.graph, "the built pack carries the graph")
        XCTAssertFalse(graph.edges.isEmpty)
        let code = try NSRegularExpression(pattern: "^[a-z0-9][a-z0-9._-]*$")
        func isCode(_ s: String) -> Bool { code.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil }
        for (key, concept) in graph.concepts {
            XCTAssertTrue(isCode(key), key)
            XCTAssertFalse(concept.lessons.isEmpty, "\(key): a shipped concept has a lesson")
            XCTAssertFalse(key.hasPrefix("nutrition.") || key.hasPrefix("supplements.") || key.hasPrefix("substances."),
                           "\(key): held domains never reach the app's graph")
        }
        XCTAssertNil(graph.concepts["injury-anatomy.pain-is-a-separate-signal"])
        for edge in graph.edges {
            XCTAssertNotNil(graph.concepts[edge.from], edge.from)
            XCTAssertNotNil(graph.concepts[edge.to], edge.to)
        }
    }

    func testReadNextNeverOffersARestrictedLesson() {
        guard let graph = CampusPackStore.shared.graph else { return XCTFail("no graph") }
        for (_, concept) in graph.concepts {
            for id in concept.lessons {
                for lesson in CampusLinks.next(after: id, learned: [], graph: graph) {
                    XCTAssertNotNil(LessonPicker.lesson(lesson.id), "\(id) → \(lesson.id) is shown in the library")
                    XCTAssertNotEqual(lesson.id, id)
                }
            }
        }
    }
}

/// Phase 3.1B H and G: Read next shows the authored reason of the connection and may offer nothing; pathways
/// are browsable lists with no progress, and a held step is only counted.
final class CampusReadNextAndPathwayTests: XCTestCase {
    func testEveryShippedEdgeHasItsAuthoredReason() {
        let pack = CampusPackStore.shared
        guard let graph = pack.graph else { return XCTFail("no graph") }
        let reasons = pack.edgeReasons ?? [:]
        XCTAssertEqual(Set(reasons.keys), Set(graph.edges.map(\.key)), "a reason for exactly the shipped edges")
        for (key, reason) in reasons {
            XCTAssertFalse(reason.isEmpty, key)
            XCTAssertNil(reason.range(of: "need to learn", options: .caseInsensitive), "\(key): reading is never required")
        }
    }

    func testGraphSuggestionsCarryTheirReason() {
        let pack = CampusPackStore.shared
        guard let graph = pack.graph else { return XCTFail("no graph") }
        let reasons = pack.edgeReasons ?? [:]
        var withReason = 0
        for (_, concept) in graph.concepts {
            for id in concept.lessons {
                for suggestion in graph.next(after: id, learned: [], visible: { LessonPicker.lesson($0) != nil }) {
                    XCTAssertNotNil(reasons[suggestion.edge], "\(id) → \(suggestion.lessonID) via \(suggestion.edge)")
                }
                withReason += CampusLinks.suggestions(after: id, learned: [], graph: graph, reasons: reasons).filter { $0.reason != nil }.count
            }
        }
        XCTAssertGreaterThan(withReason, 0)
    }

    func testReadNextMayBeEmpty() {
        // No graph and no hand-picked link: nothing is offered (shared tags are no longer filler).
        let id = "ts-power"
        XCTAssertNil(CampusLinks.explicit[id])
        XCTAssertTrue(CampusLinks.suggestions(after: id, learned: [], graph: nil).isEmpty)
        let empty = CampusGraph(concepts: [:], edges: [])
        XCTAssertTrue(CampusLinks.suggestions(after: id, learned: [], graph: empty).isEmpty)
    }

    func testPathwaysAreShownWithTitlesAndNoHeldStep() {
        let shown = CampusPathways.shown()
        XCTAssertFalse(shown.isEmpty)
        for pathway in shown {
            XCTAssertFalse(pathway.title.isEmpty)
            XCTAssertFalse(pathway.summary.isEmpty)
            XCTAssertGreaterThanOrEqual(pathway.lessons.count, 3)
            for lesson in pathway.lessons { XCTAssertTrue(CampusCatalog.isVisible(lesson.id), "\(pathway.id): \(lesson.id)") }
        }
        // Moving well: its held first step (bones, joints and tendons) waits for review and is only counted.
        let moving = shown.first { $0.id == "moving-well" }
        XCTAssertEqual(moving?.waiting, 1)
        XCTAssertFalse(moving?.lessons.contains { ["pain", "body-basics", "am-joints"].contains($0.id) } ?? true)
    }

    func testAPathwayWithoutWordsIsNotShown() {
        let graph = CampusGraph(concepts: [:], edges: [], pathways: [CampusGraph.Pathway(id: "x", steps: ["a", "b", "c"])])
        XCTAssertTrue(CampusPathways.shown(graph: graph, texts: [:], visible: { _ in true }).isEmpty)
    }
}
