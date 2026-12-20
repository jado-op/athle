#if os(iOS) && !APP_EXTENSION
import CryptoKit
import Foundation

/// Fetches a newer Campus pack from the server (owner, 2026-12-09: "ja" to a signed pack; spec §7.10).
/// Order: the manifest's Ed25519 signature against the key built into the app → schema, release, app
/// build and size limits → the pack → its exact size and sha256 → it decodes with lessons → installed
/// (`CampusSignedCache.commit`), used from the next launch. Any failure leaves everything as it was;
/// an unverifiable policy never restores an older lesson. Nothing about the athlete is sent: two plain GETs.
enum CampusPackUpdater {
    typealias Manifest = CampusSignedCache.Manifest
    typealias Envelope = CampusSignedCache.Envelope
    static func verified(_ envelope: Envelope, key: String = CampusSignedCache.publicKey) -> Manifest? {
        CampusSignedCache.verified(envelope, key: key)
    }
    static func accepts(_ manifest: Manifest, activeRelease: Int, appBuild: Int,
                        knownFeatures: Set<String> = CampusPackContent.knownFeatures) -> Bool {
        CampusSignedCache.accepts(manifest, activeRelease: activeRelease, appBuild: appBuild, knownFeatures: knownFeatures)
    }

    static func refresh(packsBaseURL: URL, session: URLSession = .shared) async {
        do {
            var request = URLRequest(url: packsBaseURL.appending(path: "campus/manifest.json"))
            request.timeoutInterval = 15
            let (data, response) = try await session.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let envelope = try? JSONDecoder().decode(Envelope.self, from: data),
                  let manifest = verified(envelope) else { return }
            guard let dir = CampusPackCache.directory,
                  CampusSignedCache.wants(manifest, in: dir) else { return }
            var packRequest = URLRequest(url: packsBaseURL.appending(path: "campus/pack.json"))
            packRequest.timeoutInterval = 60
            let (pack, packResponse) = try await session.data(for: packRequest)
            guard (packResponse as? HTTPURLResponse)?.statusCode == 200 else { return }
            try CampusSignedCache.commit(pack, envelope: envelope, in: dir)
        } catch {
            // Offline or a bad answer: the pack in use stays.
        }
    }
}
#else
import Foundation

/// Widgets and the Watch compile the screens that call this; only the iPhone app downloads packs.
enum CampusPackUpdater {
    static func refresh(packsBaseURL: URL, session: URLSession = .shared) async {}
}
#endif
