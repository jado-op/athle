import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class CampusEvidenceTests: XCTestCase {
    private typealias Object = [String: Any]
    private func object(_ raw: String) throws -> Object {
        try XCTUnwrap(JSONSerialization.jsonObject(with: Data(raw.utf8)) as? Object)
    }

    func testGeneratedEvidenceMatchesReviewPoolAndLegacyHasNone() throws {
        let decoder = JSONDecoder()
        let old = try decoder.decode(CampusPackContent.self, from: Data(campusPackJSON.utf8))
        XCTAssertNil(old.learningEvidence)
        let bundle = try XCTUnwrap(CampusPackStore.decode(campusPackJSON))
        let registry = try XCTUnwrap(bundle.learningEvidence)
        XCTAssertEqual(registry.objectives.count, 245)
        XCTAssertEqual(registry.items.count, 236)
        let encoded = try JSONEncoder().encode(registry)
        XCTAssertEqual(try decoder.decode(CampusLearningEvidence.self, from: encoded), registry)
        var wire = try object(campusPackJSON)
        wire["learningEvidence"] = try JSONSerialization.jsonObject(with: encoded)
        let bytes = try JSONSerialization.data(withJSONObject: wire)
        XCTAssertEqual(try decoder.decode(CampusPackContent.self, from: bytes).learningEvidence, registry)
        XCTAssertNil(CampusPackStore.decode(String(decoding: bytes, as: UTF8.self)), "no unadvertised OTA registry")
        let active = CampusPackStore.shared
        if active.learningEvidence == registry {
            let review = active.lessons.flatMap { CampusCatalog.reviewItems(for: $0.id) }
            XCTAssertEqual(Set(review.map(\.id)), Set(registry.items.filter { $0.scoring == .oneBest }.map(\.id)))
        }
    }

    func testDamagedCompanionKeepsLessonsAndSafety() throws {
        let baseline = try XCTUnwrap(CampusPackStore.decode(campusPackJSON))
        for invalid in ["not JSON", #"{"version":2,"items":[],"objectives":[]}"#] {
            let decoded = try XCTUnwrap(CampusPackStore.decode(campusPackJSON, companion: invalid))
            XCTAssertNil(decoded.learningEvidence)
            XCTAssertEqual(decoded.lessons.map(\.id), baseline.lessons.map(\.id))
            let safety = decoded.lessons.flatMap(\.blocks).filter {
                if case .safety = $0 { return true }
                return false
            }
            XCTAssertFalse(safety.isEmpty)
        }
    }

    func testOneDirectLinkAndNoInferredEvidence() throws {
        let e = try XCTUnwrap(CampusPackStore.decode(campusPackJSON)?.learningEvidence)
        let shared = try XCTUnwrap(e.items.first { $0.id == "tr-practice-counts#a" })
        XCTAssertEqual(shared.mappings.count, 2)
        let responses = [shared, shared].compactMap { $0.directObjective(for: .reviewChoice(correct: true)) }
        XCTAssertEqual(Set(responses), ["obj.training-science.practice-already-counts.practice-is-training"])
        XCTAssertEqual(Set([shared, shared].map(\.id)).count, 1)
        for event in [CampusLearningEvidence.Item.Interaction.encountered, .read, .uncertain, .explored, .revealed] {
            XCTAssertNil(shared.directObjective(for: event))
        }
        for item in e.items where item.scoring != .oneBest || item.mappings.isEmpty {
            XCTAssertNil(item.directObjective(for: .reviewChoice(correct: true)))
        }
    }

    func testInvalidRegistryNeverPartiallyDecodes() throws {
        let registry = try object(campusLearningEvidenceJSON)
        var root = try object(campusPackJSON)
        func reject(_ value: Any) throws {
            root["learningEvidence"] = value
            let data = try JSONSerialization.data(withJSONObject: root)
            XCTAssertThrowsError(try JSONDecoder().decode(CampusPackContent.self, from: data))
        }
        try reject(NSNull())
        var bad = registry
        bad["version"] = 99
        try reject(bad)
        let items = try XCTUnwrap(registry["items"] as? [Object])
        let index = try XCTUnwrap(items.firstIndex { $0["id"] as? String == "tr-practice-counts#a" })
        for invalid in [Array(items.dropLast()), items + [items[0]]] {
            bad = registry
            bad["items"] = invalid
            try reject(bad)
        }
        func rejectItem(_ row: Object, at i: Int) throws {
            var rows = items
            rows[i] = row
            var value = registry
            value["items"] = rows
            try reject(value)
        }
        let fields: Object = ["id": "ghost#a", "response": "invented", "itemRevision": 0,
                              "lessonRevision": -1, "mappingRevision": "1", "scoringRevision": 0]
        for (key, value) in fields {
            var row = items[index]
            row[key] = value
            try rejectItem(row, at: index)
        }
        for (key, value) in [("role", "secondary"), ("method", "transfer"), ("objective", "unknown")] {
            var row = items[index]
            var links = try XCTUnwrap(row["mappings"] as? [Object])
            let primary = try XCTUnwrap(links.firstIndex { $0["role"] as? String == "primary" })
            links[primary][key] = value
            row["mappings"] = links
            try rejectItem(row, at: index)
        }
        let reveal = try XCTUnwrap(items.firstIndex { $0["scoring"] as? String == "self_check" })
        var row = items[reveal]
        row["scoring"] = "one_best"
        try rejectItem(row, at: reveal)
        for field in ["heldConcepts", "restricted", "revoked"] {
            var policy = try XCTUnwrap(try object(campusPackJSON)["eligibility"] as? Object)
            policy[field] = [field == "heldConcepts" ? "training-science.practice-already-counts" : "tr-practice-counts"]
            root["eligibility"] = policy
            try reject(registry)
        }
    }
}
