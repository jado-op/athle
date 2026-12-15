import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Phase 3.1B §B8: the downloaded Campus pack on the phone. Each failure keeps a usable pack: the last good
/// download, else the built-in one. Complements CampusPackTests (newer / intact / schema) and
/// CampusPackUpdaterTests (signature, build and feature checks before download).
final class CampusPackCacheTests: XCTestCase {
    private var root: URL!

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("campus-cache-\(UUID().uuidString)")
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: root)
    }

    private var bundled: Data { Data(campusPackJSON.utf8) }

    /// The bundled pack with one more required feature this build doesn't know.
    private func requiringUnknownFeature() -> Data {
        var json = campusPackJSON
        if json.contains("\"requires\":[") {
            json = json.replacingOccurrences(of: "\"requires\":[", with: "\"requires\":[\"a-future-feature\",")
                .replacingOccurrences(of: "\"a-future-feature\",]", with: "\"a-future-feature\"]")
        } else {
            json = "{\"requires\":[\"a-future-feature\"]," + json.dropFirst()
        }
        return Data(json.utf8)
    }

    func testAPackRequiringAnUnknownFeatureIsNeverUsedAndTheLastGoodOneStays() throws {
        let data = bundled
        guard let hash = CampusPackCache.sha256Hex(data) else { return } // Linux harness: no downloads
        let future = requiringUnknownFeature()
        let futureHash = try XCTUnwrap(CampusPackCache.sha256Hex(future))
        XCTAssertEqual(CampusPackStore.decode(String(decoding: future, as: UTF8.self))?.isSupported, false)
        let schema = CampusPackCache.schemaVersion
        // Alone: nothing usable is downloaded, so the built-in pack is used (load returns nil).
        let alone = root.appendingPathComponent("alone")
        try CampusPackCache.install(future, info: .init(release: campusPackRelease + 1, sha256: futureHash, schemaVersion: schema), in: alone)
        XCTAssertNil(CampusPackCache.load(from: alone))
        // After a good pack: the good one stays in use.
        let after = root.appendingPathComponent("after")
        try CampusPackCache.install(data, info: .init(release: campusPackRelease + 1, sha256: hash, schemaVersion: schema), in: after)
        try CampusPackCache.install(future, info: .init(release: campusPackRelease + 2, sha256: futureHash, schemaVersion: schema), in: after)
        XCTAssertNotNil(CampusPackCache.load(from: after))
    }

    /// A crash between moving the current pack aside and putting the new one in place leaves no pack.json:
    /// the previous pack is still read, never a half-written one.
    func testAnInterruptedInstallFallsBackToThePreviousPack() throws {
        let data = bundled
        guard let hash = CampusPackCache.sha256Hex(data) else { return }
        let schema = CampusPackCache.schemaVersion
        let dir = root.appendingPathComponent("interrupted")
        try CampusPackCache.install(data, info: .init(release: campusPackRelease + 1, sha256: hash, schemaVersion: schema), in: dir)
        try CampusPackCache.install(data, info: .init(release: campusPackRelease + 2, sha256: hash, schemaVersion: schema), in: dir)
        // Simulate the crash: the current file gone, a partial incoming file left behind.
        try FileManager.default.removeItem(at: dir.appendingPathComponent("pack.json"))
        try Data("{\"lessons\":[".utf8).write(to: dir.appendingPathComponent("pack.incoming.json"))
        XCTAssertNotNil(CampusPackCache.load(from: dir), "the kept previous pack is used")
        // A truncated current pack (its hash no longer matches its record) is never decoded either.
        try data.prefix(data.count / 2).write(to: dir.appendingPathComponent("pack.json"))
        XCTAssertNotNil(CampusPackCache.load(from: dir), "a truncated pack falls back to the previous one")
    }

    /// A downloaded pack older than (or equal to) the built-in one is ignored, even when intact.
    func testAnOlderDownloadNeverReplacesANewerBuiltInPack() throws {
        let data = bundled
        guard let hash = CampusPackCache.sha256Hex(data) else { return }
        let dir = root.appendingPathComponent("older")
        try CampusPackCache.install(data, info: .init(release: max(1, campusPackRelease - 1), sha256: hash,
                                                      schemaVersion: CampusPackCache.schemaVersion), in: dir)
        XCTAssertNil(CampusPackCache.load(from: dir))
    }

    /// A manifest without the server's signature changes nothing on the phone.
    func testAnUnsignedDownloadLeavesThePackInUseUntouched() async throws {
        let before = CampusPackCache.info()
        StubURLProtocol.handler = { request in
            let body = #"{"manifest":"{\"release\":999999,\"schemaVersion\":1,\"sha256\":\"x\",\"bytes\":1,\"minimumAppBuild\":0,\"alg\":\"Ed25519\"}","signature":"AAAA"}"#
            return (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data(body.utf8))
        }
        defer { StubURLProtocol.handler = nil }
        #if os(iOS)
        await CampusPackUpdater.refresh(packsBaseURL: URL(string: "https://example.invalid/packs")!, session: StubURLProtocol.makeSession())
        #endif
        XCTAssertEqual(CampusPackCache.info(), before)
    }

    /// Phase 3.1B: a pathway says how many held steps it left out; older packs without the field read 0.
    func testPathwayWaitingDecodes() throws {
        let json = #"{"version":1,"concepts":{},"edges":[],"pathways":[{"id":"moving-well","steps":["a","b","c"],"waiting":1},{"id":"p","steps":["a","b","c"]}]}"#
        let graph = try JSONDecoder().decode(CampusGraph.self, from: Data(json.utf8))
        XCTAssertEqual(graph.pathways.map(\.waiting), [1, 0])
        if let shipped = CampusPackStore.shared.graph?.pathways.first(where: { $0.id == "moving-well" }) {
            XCTAssertFalse(shipped.steps.contains("injury-anatomy.bones-joints-and-tendons"), "held content never ships")
            XCTAssertEqual(shipped.waiting, 1)
        }
    }
}
