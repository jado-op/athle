import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The export holds what was logged, readable (B186).
final class ExportFormatTests: XCTestCase {
    func testStoredBlobsBecomeReadable() throws {
        let logs = Data(#"[{"day":"2026-12-20","sportSlug":"soccer"}]"#.utf8)
        let out = ExportFormat.grouped(["progress.practiceLogs": logs, "progress.pushUpWatchTaps": ["2026-12-20": 20], "campus.learned": "a,b",
                                        "weightUnit": "kg", "tip.seen": true, "schedule.when": Date(timeIntervalSince1970: 0), "progress.junk": Data([0xff, 0xfe])])
        let progress = try XCTUnwrap(out["progress"] as? [String: Any])
        XCTAssertEqual((progress["practiceLogs"] as? [[String: String]])?.first?["sportSlug"], "soccer")
        XCTAssertEqual(progress["pushUpWatchTaps"] as? [String: Int], ["2026-12-20": 20])
        XCTAssertNil(progress["junk"])
        XCTAssertEqual((out["app"] as? [String: String])?["weightUnit"], "kg")
        XCTAssertEqual((out["schedule"] as? [String: String])?["when"], "1970-01-01T00:00:00Z")
        XCTAssertNil(out["tip"])
        XCTAssertTrue(JSONSerialization.isValidJSONObject(out))
    }

    func testAPrivateCalendarLinkStaysOut() throws {
        let feeds = Data(#"[{"id":"f1","url":"https://calendar.example/secret.ics","name":"Team","role":"team"}]"#.utf8)
        let out = ExportFormat.grouped(["calendar.feeds": feeds])
        let feed = try XCTUnwrap(((out["calendar"] as? [String: Any])?["feeds"] as? [[String: Any]])?.first)
        XCTAssertEqual(feed["name"] as? String, "Team")
        XCTAssertNil(feed["url"])
    }

    func testTheFileNameCarriesTheDay() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        XCTAssertEqual(ExportFormat.fileName(Date(timeIntervalSince1970: 1_798_027_200), calendar: calendar), "ATHLE-export-2026-12-23.json")
    }
}
