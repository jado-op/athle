import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Log out says exactly what is deleted (B170) and names the sign-in the athlete really uses (B173).
final class LogOutNoticeTests: XCTestCase {
    func testItNamesWhatIsOnlyOnThisPhone() {
        let notice = LogOutNotice(provider: .google, healthWorkouts: 12, toldWorkouts: 1, hasEmergencyCard: true)
        XCTAssertEqual(notice.onlyHere, 13)
        XCTAssertTrue(notice.message.contains("sign in with Google"))
        XCTAssertFalse(notice.message.contains("sign in with Apple"))
        XCTAssertTrue(notice.message.contains("12 workouts from Apple Health"))
        XCTAssertTrue(notice.message.contains("1 workout you told ATHLE about"))
        XCTAssertTrue(notice.message.contains("emergency card"))
        XCTAssertEqual(notice.confirmTitle, "Log out and delete these")
    }

    func testNothingOnlyHereStaysOneSentence() {
        let notice = LogOutNotice(provider: .apple)
        XCTAssertEqual(notice.message, "What's saved in your account comes back when you sign in with Apple.")
        XCTAssertEqual(notice.confirmTitle, "Log out")
    }

    func testTheBackupRowIsHonest() {
        XCTAssertEqual(LogOutNotice.backupLine(waiting: 2, onlyHere: 5), "2 waiting to upload")
        XCTAssertEqual(LogOutNotice.backupLine(waiting: 0, onlyHere: 5), "5 only on this phone")
        XCTAssertEqual(LogOutNotice.backupLine(waiting: 0, onlyHere: 0), "All saved")
    }

    func testTheSignInComesFromTheAccountKey() {
        XCTAssertEqual(LogOutNotice.Provider(accountKey: "google:123"), .google)
        XCTAssertEqual(LogOutNotice.Provider(accountKey: "001234.abc"), .apple)
        XCTAssertFalse(LogOutNotice.deleteAccountMessage(.google).contains("Apple"))
    }
}
