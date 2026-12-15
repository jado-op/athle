#if os(iOS)
import CryptoKit
import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// The app's own check of a downloaded Campus manifest (Project 3.1 §3): valid, invalid and tampered
/// signatures, and every build/feature combination the pack contract allows or refuses.
final class CampusPackUpdaterTests: XCTestCase {
    private let key = Curve25519.Signing.PrivateKey()
    private var publicKey: String { key.publicKey.rawRepresentation.base64EncodedString() }

    private func manifestText(release: Int = campusPackRelease + 1, minimumAppBuild: Int = 0, requires: [String] = [],
                              schemaVersion: Int = CampusPackCache.schemaVersion, alg: String = "Ed25519") -> String {
        let requiresJSON = requires.map { "\"\($0)\"" }.joined(separator: ",")
        return """
        {"release":\(release),"schemaVersion":\(schemaVersion),"sha256":"\(String(repeating: "a", count: 64))",\
        "bytes":1000,"minimumAppBuild":\(minimumAppBuild),"requires":[\(requiresJSON)],"alg":"\(alg)"}
        """
    }

    private func envelope(_ text: String, signedBy signer: Curve25519.Signing.PrivateKey? = nil) throws -> CampusPackUpdater.Envelope {
        let signature = try (signer ?? key).signature(for: Data(text.utf8))
        return CampusPackUpdater.Envelope(manifest: text, signature: signature.base64EncodedString())
    }

    func testAValidSignatureIsAccepted() throws {
        XCTAssertNotNil(CampusPackUpdater.verified(try envelope(manifestText()), key: publicKey))
    }

    func testATamperedManifestIsRefused() throws {
        let signed = try envelope(manifestText(minimumAppBuild: 999))
        // The same signature over a changed manifest (the minimum build lowered) must fail.
        let tampered = CampusPackUpdater.Envelope(manifest: signed.manifest.replacingOccurrences(of: "999", with: "0"),
                                                  signature: signed.signature)
        XCTAssertNil(CampusPackUpdater.verified(tampered, key: publicKey))
    }

    func testAnotherKeyOrAGarbageSignatureIsRefused() throws {
        XCTAssertNil(CampusPackUpdater.verified(try envelope(manifestText(), signedBy: Curve25519.Signing.PrivateKey()), key: publicKey))
        XCTAssertNil(CampusPackUpdater.verified(.init(manifest: manifestText(), signature: "not base64"), key: publicKey))
        XCTAssertNil(CampusPackUpdater.verified(.init(manifest: manifestText(), signature: Data(count: 64).base64EncodedString()), key: publicKey))
    }

    func testTheBuiltInKeyRefusesATestSignature() throws {
        XCTAssertNil(CampusPackUpdater.verified(try envelope(manifestText())), "only the server's key is trusted")
    }

    private func manifest(_ text: String) throws -> CampusPackUpdater.Manifest {
        try XCTUnwrap(CampusPackUpdater.verified(try envelope(text), key: publicKey))
    }

    func testBuildAndFeatureCombinations() throws {
        let active = campusPackRelease
        // No required feature, no minimum: every build may install it.
        XCTAssertTrue(CampusPackUpdater.accepts(try manifest(manifestText()), activeRelease: active, appBuild: 1))
        // A minimum build: one below is refused, the build itself and later accepted.
        let min280 = try manifest(manifestText(minimumAppBuild: 280, requires: ["eligibility"]))
        XCTAssertFalse(CampusPackUpdater.accepts(min280, activeRelease: active, appBuild: 279))
        XCTAssertTrue(CampusPackUpdater.accepts(min280, activeRelease: active, appBuild: 280))
        XCTAssertTrue(CampusPackUpdater.accepts(min280, activeRelease: active, appBuild: 400))
        // A feature this build doesn't know is refused whatever the build number says.
        let unknown = try manifest(manifestText(minimumAppBuild: 1, requires: ["eligibility", "a-future-feature"]))
        XCTAssertFalse(CampusPackUpdater.accepts(unknown, activeRelease: active, appBuild: 10_000))
        XCTAssertFalse(CampusPackUpdater.accepts(min280, activeRelease: active, appBuild: 400, knownFeatures: []),
                       "a build that doesn't know eligibility never installs a pack requiring it")
        // Not newer, another schema or another algorithm: refused.
        XCTAssertFalse(CampusPackUpdater.accepts(try manifest(manifestText(release: active)), activeRelease: active, appBuild: 400))
        XCTAssertFalse(CampusPackUpdater.accepts(try manifest(manifestText(schemaVersion: 99)), activeRelease: active, appBuild: 400))
        XCTAssertFalse(CampusPackUpdater.accepts(try manifest(manifestText(alg: "none")), activeRelease: active, appBuild: 400))
    }

    func testAnOlderServerWithoutRequiresStillDecodes() throws {
        let text = """
        {"release":\(campusPackRelease + 1),"schemaVersion":\(CampusPackCache.schemaVersion),"sha256":"x","bytes":10,"minimumAppBuild":0,"alg":"Ed25519"}
        """
        let m = try manifest(text)
        XCTAssertNil(m.requires)
        XCTAssertTrue(CampusPackUpdater.accepts(m, activeRelease: campusPackRelease, appBuild: 1))
    }
}
#endif
