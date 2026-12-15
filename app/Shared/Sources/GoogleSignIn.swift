import Foundation

/// What a Google sign-in hands to our server: Google's ID token and the raw nonce its hash went into.
struct GoogleSignInResult: Sendable {
    let idToken: String
    let rawNonce: String
}

enum GoogleSignInFailure: Error {
    case cancelled
    case refused
    case network
}

#if os(iOS) && !APP_EXTENSION
import AuthenticationServices
import CryptoKit
import Security
import UIKit

/// Sign in with Google for the ATHLE account (owner, 2026-12-15), next to Sign in with Apple. The system browser,
/// PKCE, the `openid` scope only — no email, no name, no profile — and a nonce, so the ID token Google returns
/// carries nothing but its `sub`. The phone hands that token to our server (`POST /auth/google`), which checks it
/// like Apple's. Same iOS client as Google Health; nothing from the sign-in is kept on the phone.
@MainActor
final class GoogleSignIn: NSObject, ASWebAuthenticationPresentationContextProviding {
    static var isAvailable: Bool { GoogleHealthSync.isAvailable }

    /// Keeps the browser session alive while it is on screen.
    private var session: ASWebAuthenticationSession?

    func signIn() async throws -> GoogleSignInResult {
        let verifier = Self.randomURLSafe(64)
        let challenge = Data(SHA256.hash(data: Data(verifier.utf8))).urlSafeBase64
        let state = Self.randomURLSafe(24)
        let rawNonce = Self.randomURLSafe(32)
        // Google puts the nonce into the ID token as is; the server compares it with sha256(rawNonce), like Apple's.
        let nonce = SHA256.hash(data: Data(rawNonce.utf8)).map { String(format: "%02x", $0) }.joined()
        var components = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
        components.queryItems = [
            .init(name: "client_id", value: GoogleHealthSync.clientID),
            .init(name: "redirect_uri", value: GoogleHealthSync.redirect),
            .init(name: "response_type", value: "code"), .init(name: "scope", value: "openid"),
            .init(name: "code_challenge", value: challenge), .init(name: "code_challenge_method", value: "S256"),
            .init(name: "state", value: state), .init(name: "nonce", value: nonce),
            .init(name: "prompt", value: "select_account"),
        ]
        guard let url = components.url else { throw GoogleSignInFailure.network }
        let callback: URL
        do {
            callback = try await open(url)
        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
            throw GoogleSignInFailure.cancelled
        }
        let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
        guard items.first(where: { $0.name == "state" })?.value == state,
              let code = items.first(where: { $0.name == "code" })?.value else {
            throw items.contains { $0.name == "error" } ? GoogleSignInFailure.refused : GoogleSignInFailure.network
        }
        var request = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Self.form([
            "grant_type": "authorization_code", "code": code, "code_verifier": verifier,
            "client_id": GoogleHealthSync.clientID, "redirect_uri": GoogleHealthSync.redirect,
        ])
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let token = try? JSONDecoder().decode(TokenResponse.self, from: data),
              let idToken = token.id_token else {
            throw GoogleSignInFailure.network
        }
        // Only the ID token is used; the access token (openid only) goes back to Google at once.
        if let access = token.access_token { Task { await Self.revoke(access) } }
        return GoogleSignInResult(idToken: idToken, rawNonce: rawNonce)
    }

    private struct TokenResponse: Decodable {
        var id_token: String?
        var access_token: String?
    }

    private func open(_ url: URL) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(url: url, callbackURLScheme: GoogleHealthSync.scheme) { callback, error in
                if let callback { continuation.resume(returning: callback) } else { continuation.resume(throwing: error ?? URLError(.cancelled)) }
            }
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = false
            self.session = session
            if !session.start() { continuation.resume(throwing: URLError(.cannotConnectToHost)) }
        }
    }

    nonisolated func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        MainActor.assumeIsolated {
            UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first ?? ASPresentationAnchor()
        }
    }

    private static func revoke(_ token: String) async {
        var request = URLRequest(url: URL(string: "https://oauth2.googleapis.com/revoke")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = form(["token": token])
        _ = try? await URLSession.shared.data(for: request)
    }

    private static func form(_ fields: [String: String]) -> Data {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return Data(fields.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")" }
            .joined(separator: "&").utf8)
    }

    private static func randomURLSafe(_ count: Int) -> String {
        var bytes = [UInt8](repeating: 0, count: count)
        _ = SecRandomCopyBytes(kSecRandomDefault, count, &bytes)
        return Data(bytes).urlSafeBase64
    }
}

private extension Data {
    var urlSafeBase64: String {
        base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
#else
/// The Watch app and the widgets don't sign in: the same names, switched off.
@MainActor
final class GoogleSignIn {
    static var isAvailable: Bool { false }
    func signIn() async throws -> GoogleSignInResult { throw GoogleSignInFailure.cancelled }
}
#endif
