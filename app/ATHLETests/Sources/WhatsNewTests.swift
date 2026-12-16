import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// "What's new" shows on the first launch and on the first launch after an update, never otherwise.
final class WhatsNewTests: XCTestCase {
    private let item = { (t: String) in WhatsNewItem(symbol: "star", title: t, detail: t) }
    private var releases: [WhatsNewRelease] {
        [WhatsNewRelease(build: 290, items: [item("c")]),
         WhatsNewRelease(build: 285, items: [item("b")]),
         WhatsNewRelease(build: 280, items: [item("a")])]
    }

    func testFirstLaunchShowsTheNewestReleaseThisBuildHas() {
        XCTAssertEqual(WhatsNew.items(currentBuild: 286, lastSeenBuild: nil, releases: releases)?.map(\.title), ["b"])
        XCTAssertNil(WhatsNew.items(currentBuild: 279, lastSeenBuild: nil, releases: releases))
    }

    func testAnUpdateShowsEverythingSinceTheLastSeenBuild() {
        XCTAssertEqual(WhatsNew.items(currentBuild: 291, lastSeenBuild: 281, releases: releases)?.map(\.title), ["c", "b"])
        XCTAssertNil(WhatsNew.items(currentBuild: 284, lastSeenBuild: 281, releases: releases), "an update with nothing to tell")
    }

    func testTheSameBuildOrAnOlderOneShowsNothing() {
        XCTAssertNil(WhatsNew.items(currentBuild: 290, lastSeenBuild: 290, releases: releases))
        XCTAssertNil(WhatsNew.items(currentBuild: 285, lastSeenBuild: 290, releases: releases))
    }

    func testTakingRecordsTheBuildSoItShowsOnce() {
        let defaults = UserDefaults(suiteName: "WhatsNewTests")!
        defaults.removePersistentDomain(forName: "WhatsNewTests")
        let newest = WhatsNew.releases.map(\.build).max() ?? 1
        let info: [String: Any] = ["CFBundleVersion": "\(newest)"]
        XCTAssertNotNil(WhatsNew.takeItems(info: info, defaults: defaults))
        XCTAssertNil(WhatsNew.takeItems(info: info, defaults: defaults))
        XCTAssertEqual(defaults.integer(forKey: WhatsNew.lastSeenKey), newest)
    }

    func testLocalBuildNumbers() {
        XCTAssertEqual(WhatsNew.build(from: "255.1"), 255)
        XCTAssertEqual(WhatsNew.build(from: "282"), 282)
        XCTAssertNil(WhatsNew.build(from: nil))
    }
}
