import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// "Delete twin" offline, then log out: the deletion waits for the same account, never for another one.
final class TwinDeletionKeptTests: XCTestCase {
    private let day = Date(timeIntervalSince1970: 1_797_000_000)

    func testOnlyTheSameAccountGetsItsDeletion() {
        let kept = TwinDeletionKept.forLogOut(account: "a", waitingSince: day, kept: nil)
        XCTAssertEqual(TwinDeletionKept.due(account: "a", kept: kept), day)
        XCTAssertNil(TwinDeletionKept.due(account: "b", kept: kept))
        XCTAssertNil(TwinDeletionKept.due(account: "a", kept: nil))
    }

    func testALaterLogOutOfAnotherAccountKeepsIt() {
        let kept = TwinDeletionKept(account: "a", deletedAt: day)
        XCTAssertEqual(TwinDeletionKept.forLogOut(account: "b", waitingSince: nil, kept: kept), kept)
        XCTAssertNil(TwinDeletionKept.forLogOut(account: "a", waitingSince: nil, kept: nil))
    }

    func testStoredAndReadBack() throws {
        let name = "TwinDeletionKeptTests"
        let suite = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { suite.removePersistentDomain(forName: name) }
        let kept = TwinDeletionKept(account: "a", deletedAt: day)
        kept.save(suite)
        XCTAssertEqual(TwinDeletionKept.load(suite), kept)
    }
}
