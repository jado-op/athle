import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Dictionaries in the backup, carried in a way older apps ignore.
final class BackupDictionariesTests: XCTestCase {
    func testDictionariesTravelTogetherAndComeBackWithTheirTypes() throws {
        let values: [String: Any] = ["schedule.practiceKinds": ["2": "On snow"], "progress.pushUpWatchTaps": ["2026-12-20": 20],
                                     "safety.assumedItems": ["2026-12-20": ["sleep"]], "schedule.isSet": true, "schedule.empty": [String: String](),
                                     BackupDictionaries.key(group: "schedule"): ["old": "x"]]
        let pack = try XCTUnwrap(BackupDictionaries.pack(values))
        XCTAssertEqual(pack, BackupDictionaries.pack(values), "the same bytes every time")
        let back = BackupDictionaries.unpack(pack)
        XCTAssertEqual(Set(back.keys), ["schedule.practiceKinds", "progress.pushUpWatchTaps", "safety.assumedItems"])
        XCTAssertEqual(back["progress.pushUpWatchTaps"] as? [String: Int], ["2026-12-20": 20])
        XCTAssertEqual(back["safety.assumedItems"] as? [String: [String]], ["2026-12-20": ["sleep"]])
    }

    func testNothingToCarryIsNoValue() {
        XCTAssertNil(BackupDictionaries.pack(["schedule.isSet": true, "a": ["when": Date()]]))
        XCTAssertTrue(BackupDictionaries.unpack(Data("junk".utf8)).isEmpty)
    }
}
