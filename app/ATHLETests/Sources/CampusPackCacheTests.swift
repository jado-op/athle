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

#if canImport(CryptoKit)
import CryptoKit

final class CampusSignedCacheTests: XCTestCase {
    private let signer = Curve25519.Signing.PrivateKey()
    private var key: String { signer.publicKey.rawRepresentation.base64EncodedString() }
    private let release = campusPackRelease + 2
    private let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    private var slot: URL { dir.appendingPathComponent("signed-\(release)") }
    private let withdrawn = "tr-practice-counts"

    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: dir) }

    private func signed(_ bytes: Data, _ n: Int) throws -> CampusSignedCache.Envelope {
        let p = try JSONDecoder().decode(CampusPackContent.self, from: bytes)
        let json: [String: Any] = [
            "alg": "Ed25519", "bytes": bytes.count, "release": n, "schemaVersion": 1,
            "sha256": try XCTUnwrap(CampusPackCache.sha256Hex(bytes)), "minimumAppBuild": 1,
            "requires": p.requires ?? []
        ]
        let data = try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
        return .init(manifest: String(decoding: data, as: UTF8.self),
                     signature: try signer.signature(for: data).base64EncodedString())
    }

    private func seed() throws -> Data {
        let original = Data(campusPackJSON.utf8)
        try install(original, release - 1)
        var root = try XCTUnwrap(JSONSerialization.jsonObject(with: original) as? [String: Any])
        var eligibility = try XCTUnwrap(root["eligibility"] as? [String: Any])
        eligibility["revoked"] = [withdrawn]
        root["eligibility"] = eligibility
        let bytes = try JSONSerialization.data(withJSONObject: root)
        try install(bytes, release)
        return bytes
    }

    private func install(_ bytes: Data, _ n: Int) throws {
        try CampusSignedCache.commit(bytes, envelope: signed(bytes, n), in: dir, key: key, appBuild: 500)
    }

    private func verifyWithdrawal() throws {
        let p = try XCTUnwrap(CampusSignedCache.load(in: dir, key: key, appBuild: 500))
        XCTAssertFalse(CampusCatalog.visibleTopics(allCampusTopics, eligibility: p.eligibility)
            .flatMap(\.lessons).contains { $0.id == withdrawn })
        XCTAssertTrue(CampusCatalog.isHelpLesson("ps-mental-health"))
    }

    func testRepairPreservesIdentityAndRejectsReplayAndSubstitution() throws {
        let bytes = try seed()
        let original = Data(campusPackJSON.utf8)
        XCTAssertThrowsError(try install(bytes, release))
        try Data("bad".utf8).write(to: slot.appendingPathComponent("pack"))
        try verifyWithdrawal()
        XCTAssertThrowsError(try install(original, release - 1))
        XCTAssertThrowsError(try install(original, release))
        XCTAssertThrowsError(try CampusSignedCache.commit(original, envelope: signed(bytes, release),
                                                          in: dir, key: key, appBuild: 500))
        try FileManager.default.removeItem(at: slot.appendingPathComponent("pack.backup"))
        try verifyWithdrawal()
        try install(bytes, release)
        try verifyWithdrawal()
        XCTAssertEqual(try Data(contentsOf: slot.appendingPathComponent("pack")), bytes)
    }

    func testInterruptedPromotionAndLostReceiptsNeverRestoreOlderContent() throws {
        let bytes = try seed()
        let fm = FileManager.default
        try fm.moveItem(at: slot, to: dir.appendingPathComponent(".incoming-test"))
        try verifyWithdrawal()
        try install(bytes, release)
        try Data().write(to: dir.appendingPathComponent("campus-receipt"))
        try verifyWithdrawal()
        for file in ["receipt", "receipt.backup"] { try Data().write(to: slot.appendingPathComponent(file)) }
        try verifyWithdrawal()
        XCTAssertThrowsError(try install(Data(campusPackJSON.utf8), release - 1))
    }

    private func assertRecovery(_ floor: Int) throws {
        let bytes = Data(campusPackJSON.utf8)
        let next = try signed(bytes, floor + 1)
        let manifest = try XCTUnwrap(CampusSignedCache.verified(next, key: key))
        XCTAssertEqual(CampusSignedCache.load(in: dir, key: key, appBuild: 500)?.contentVersion, "unavailable")
        XCTAssertFalse(CampusSignedCache.wants(manifest, in: dir, key: key, appBuild: 0))
        XCTAssertTrue(CampusSignedCache.wants(manifest, in: dir, key: key, appBuild: 500))
        XCTAssertThrowsError(try install(bytes, floor))
        XCTAssertThrowsError(try CampusSignedCache.commit(Data(), envelope: next, in: dir, key: key, appBuild: 500))
        XCTAssertThrowsError(try CampusSignedCache.commit(bytes, envelope: next, in: dir, appBuild: 500))
        XCTAssertEqual(CampusSignedCache.load(in: dir, key: key, appBuild: 500)?.contentVersion, "unavailable")
        try install(bytes, floor + 1)
        let restored = try XCTUnwrap(CampusSignedCache.load(in: dir, key: key, appBuild: 500))
        XCTAssertFalse(restored.lessons.isEmpty)
        XCTAssertThrowsError(try install(bytes, floor))
        XCTAssertFalse(CampusSignedCache.wants(manifest, in: dir, key: key, appBuild: 500))
    }

    func testOrphanLegacyPayloadRecoversAndRetiresLegacyAndStaging() throws {
        let fm = FileManager.default
        let orphan = dir.appendingPathComponent(".incoming-abandoned")
        try fm.createDirectory(at: orphan, withIntermediateDirectories: true)
        let pack = dir.appendingPathComponent("pack.json")
        try Data(campusPackJSON.utf8).write(to: pack)
        try assertRecovery(campusPackRelease)
        XCTAssertFalse(fm.fileExists(atPath: pack.path))
        XCTAssertFalse(fm.fileExists(atPath: orphan.path))
    }

    func testUnreadableLegacyRecordRespectsPreviousRelease() throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let previous = CampusPackCache.Info(release: release, sha256: "old", schemaVersion: 1)
        try JSONEncoder().encode(previous).write(to: dir.appendingPathComponent("release.previous.json"))
        try Data().write(to: dir.appendingPathComponent("release.json"))
        try assertRecovery(release)
    }

    func testRotatedKeyHonorsUnverifiableAnchorAfterSlotLoss() throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let old = Curve25519.Signing.PrivateKey()
        let bytes = Data(campusPackJSON.utf8)
        let text = try signed(bytes, release).manifest
        let receipt = CampusSignedCache.Envelope(manifest: text,
            signature: try old.signature(for: Data(text.utf8)).base64EncodedString())
        try CampusSignedCache.commit(bytes, envelope: receipt, in: dir,
            key: old.publicKey.rawRepresentation.base64EncodedString(), appBuild: 500)
        try FileManager.default.removeItem(at: slot)
        try assertRecovery(release)
    }

    func testEmptyHigherSlotRequiresStrictlyNewerRelease() throws {
        _ = try seed()
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("signed-\(release + 1)"),
                                                withIntermediateDirectories: true)
        try assertRecovery(release + 1)
    }

    func testMalformedSlotRecoversOnlyAboveSignedHead() throws {
        _ = try seed()
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("signed-broken"),
                                                withIntermediateDirectories: true)
        try assertRecovery(release)
    }

    func testRejectsWrongSignerIncompatibleBuildAndUnverifiedLegacyRepair() throws {
        let bytes = Data(campusPackJSON.utf8)
        let value = try signed(bytes, release)
        XCTAssertThrowsError(try CampusSignedCache.commit(bytes, envelope: value, in: dir, appBuild: 500))
        XCTAssertThrowsError(try CampusSignedCache.commit(bytes, envelope: value, in: dir, key: key, appBuild: 0))
        try CampusPackCache.install(bytes, info: .init(release: release, sha256: "wrong", schemaVersion: 1), in: dir)
        XCTAssertThrowsError(try install(bytes, release))
        try verifyWithdrawal()
    }
}
#endif
