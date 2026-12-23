import XCTest
#if canImport(Engine)
@testable import Engine
#endif

final class MeLogicTests: XCTestCase {
    func testStreakAppearsFromDayThree() {
        XCTAssertFalse(MeLogic.showsStreak(0))
        XCTAssertFalse(MeLogic.showsStreak(2))
        XCTAssertTrue(MeLogic.showsStreak(3))
    }

    func testFirstMissingFollowsTheOrder() {
        XCTAssertEqual(MeLogic.firstMissing(experienceAnswered: false, weekSet: false, equipmentSet: false, goalsSet: false), .experience)
        XCTAssertEqual(MeLogic.firstMissing(experienceAnswered: true, weekSet: false, equipmentSet: false, goalsSet: false), .week)
        XCTAssertEqual(MeLogic.firstMissing(experienceAnswered: true, weekSet: true, equipmentSet: false, goalsSet: false), .equipment)
        XCTAssertEqual(MeLogic.firstMissing(experienceAnswered: true, weekSet: true, equipmentSet: true, goalsSet: false), .goals)
        XCTAssertNil(MeLogic.firstMissing(experienceAnswered: true, weekSet: true, equipmentSet: true, goalsSet: true))
    }

    func testEquipmentValue() {
        XCTAssertEqual(MeLogic.equipmentValue(picked: 0, everAnswered: false), .notSet)
        XCTAssertEqual(MeLogic.equipmentValue(picked: 0, everAnswered: true), .nothing)
        XCTAssertEqual(MeLogic.equipmentValue(picked: 15, everAnswered: true), .items(15))
    }

    func testGuestNeverWaitsToUpload() {
        XCTAssertEqual(MeLogic.backup(isGuest: true, unsyncedFinishedSessions: 12, unsyncedCheckIns: 3), .onlyOnPhone)
        XCTAssertEqual(MeLogic.backup(isGuest: false, unsyncedFinishedSessions: 0, unsyncedCheckIns: 0), .allSaved)
        XCTAssertEqual(MeLogic.backup(isGuest: false, unsyncedFinishedSessions: 2, unsyncedCheckIns: 1), .waiting(3))
    }

    func testParentRowByAge() {
        XCTAssertEqual(MeLogic.parentSlot(age: 14), .afterTeam)
        XCTAssertEqual(MeLogic.parentSlot(age: 17), .afterTeam)
        XCTAssertEqual(MeLogic.parentSlot(age: 18), .last)
    }

    func testProviderFromAccountKey() {
        XCTAssertEqual(MeLogic.provider(accountKey: "google:123"), .google)
        XCTAssertEqual(MeLogic.provider(accountKey: "001234.abc"), .apple)
        XCTAssertEqual(MeLogic.provider(accountKey: nil), .apple)
    }

    func testIPhoneLanguage() {
        XCTAssertEqual(MeLogic.iPhoneLanguageCode(globalLanguages: ["de-DE", "en-US"]), "de")
        XCTAssertEqual(MeLogic.iPhoneLanguageCode(globalLanguages: ["pt-BR"]), "pt")
        XCTAssertNil(MeLogic.iPhoneLanguageCode(globalLanguages: nil))
        XCTAssertNil(MeLogic.iPhoneLanguageCode(globalLanguages: []))
    }

    func testRecentPicks() {
        XCTAssertEqual(MeLogic.remember("c", in: ["a", "b"]), ["c", "a", "b"])
        XCTAssertEqual(MeLogic.remember("b", in: ["a", "b", "c"]), ["b", "a", "c"])
        XCTAssertEqual(MeLogic.remember("d", in: ["a", "b", "c"]), ["d", "a", "b"])
    }

    func testOldNamesStillFind() {
        XCTAssertTrue(MeLogic.oldNames(for: "Settings").contains("weight units"))
        XCTAssertTrue(MeLogic.oldNames(for: "Twin").contains("digital twin"))
        XCTAssertEqual(MeLogic.oldNames(for: "Unknown"), [])
    }

    func testLibraryStatus() {
        XCTAssertEqual(LibraryShelves.status(loaded: false, count: 0), .loading)
        XCTAssertEqual(LibraryShelves.status(loaded: true, count: 0), .empty)
        XCTAssertEqual(LibraryShelves.status(loaded: true, count: 9), .ready(9))
    }

    func testSportKitKeepsOtherSportsGearOut() {
        XCTAssertTrue(SportKit.others(sportSlug: "soccer").contains("puck"))
        XCTAssertFalse(SportKit.others(sportSlug: "ice-hockey").contains("puck"))
        XCTAssertTrue(SportKit.own(sportSlug: "baseball").contains("bat"))
        XCTAssertTrue(SportKit.own(sportSlug: nil).isEmpty)
        // "Full gym" leaves other sports' gear out, so a sport's own gear must never count as another's.
        XCTAssertFalse(SportKit.others(sportSlug: "basketball").contains("goal"))
        XCTAssertFalse(SportKit.others(sportSlug: "racquetball").contains("racket"))
        XCTAssertFalse(SportKit.others(sportSlug: "golf").contains("stick"))
        XCTAssertFalse(SportKit.others(sportSlug: "soccer").contains("hurdle"))
        let known = Set(allSports.map(\.slug))
        for entry in SportKit.byTag {
            XCTAssertNotNil(equipmentLevelByTag[entry.tag], entry.tag)
            for slug in entry.slugs { XCTAssertTrue(known.contains(slug), slug) }
        }
    }
}
