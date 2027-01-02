import Foundation

/// Why the server no longer takes this phone's sign-in. Nothing on the phone is lost by it: what wasn't backed up waits
/// until the athlete signs in again, and is never wiped because of an answer like this.
public enum SessionEnd: String, Sendable, Equatable {
    /// Logged out from another device.
    case signedOut = "signed_out"
    /// The account was deleted.
    case accountGone = "account_gone"
    /// Too old.
    case expired

    /// nil for every other failure: no connection, a server fault, a missing parent's OK.
    public init?(_ error: Error) {
        guard case APIClient.APIError.http(status: 401, let code?) = error, let end = SessionEnd(rawValue: code) else { return nil }
        self = end
    }
}

/// Why the backup isn't getting through, kept until it does. A sign-in that ended used to look like no connection: the
/// backup stopped and nobody was told. No words here; what a screen must show is in docs/technical-excellence/SIGN-IN.md.
public enum BackupProblem: String, Codable, Sendable, Equatable, CaseIterable {
    /// No connection. Nothing to do: it goes on by itself.
    case offline
    /// The server answered, but couldn't do it now. It goes on by itself.
    case server
    /// Under 16 in the EU: waits for a parent's yes.
    case parentNeeded
    /// The sign-in is too old, or the server doesn't know it any more. The athlete signs in again.
    case signInExpired
    /// Logged out from another device. Never renewed by itself: the athlete signs in again.
    case signedOut
    /// The account was deleted. What is on this phone stays until the athlete decides.
    case accountGone
    /// The stored sign-in belongs to another account than this phone's athlete: nothing is sent.
    case otherAccount

    /// Only the athlete can end these; no later "no connection" hides them.
    public var needsSignIn: Bool {
        switch self {
        case .signInExpired, .signedOut, .accountGone, .otherAccount: true
        case .offline, .server, .parentNeeded: false
        }
    }

    /// nil: cancelled, which says nothing.
    init?(_ error: Error) {
        if error is CancellationError { return nil }
        guard let error = error as? APIClient.APIError else { self = .offline; return }
        switch error {
        case .http(status: 401, let code):
            switch code.flatMap(SessionEnd.init(rawValue:)) {
            case .signedOut: self = .signedOut
            case .accountGone: self = .accountGone
            // "expired", or a token the server can't read any more: the way out is the same.
            case .expired, nil: self = .signInExpired
            }
        case .http(status: 451, _): self = .parentNeeded
        case .http: self = .server
        case .decoding: self = .server
        case .transport(let underlying):
            let code = (underlying as? URLError)?.code
            if code == .cancelled || underlying is CancellationError { return nil }
            self = .offline
        }
    }
}

/// What this phone knows about its backup. Phone only, gone with a log out.
public struct BackupHealth: Codable, Equatable, Sendable {
    /// The last time everything on this phone was on the server.
    public var lastComplete: Date?
    public var problem: BackupProblem?
    /// Since when `problem` is there.
    public var since: Date?

    static let key = "cloud.health"

    public static func load(_ defaults: UserDefaults = .standard) -> BackupHealth {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(BackupHealth.self, from: $0) } ?? BackupHealth()
    }

    private func save(_ defaults: UserDefaults) {
        defaults.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }

    static func note(_ problem: BackupProblem, now: Date = .now, _ defaults: UserDefaults = .standard) {
        var health = load(defaults)
        if let known = health.problem, known == problem || (known.needsSignIn && !problem.needsSignIn) { return }
        health.problem = problem
        health.since = now
        health.save(defaults)
    }

    /// An answer to a request sent with `token`. Ignored once another sign-in is stored: a late answer to the old one says
    /// nothing about the new one, or about whoever signed in after a log out.
    static func note(_ error: Error, sentWith token: String, tokenStore: any TokenStore, now: Date = .now,
                     _ defaults: UserDefaults = .standard) {
        guard let problem = BackupProblem(error), (try? tokenStore.read()) == token else { return }
        note(problem, now: now, defaults)
    }

    /// The server took it. `complete`: nothing was left out.
    static func reached(complete: Bool, now: Date = .now, _ defaults: UserDefaults = .standard) {
        var health = load(defaults)
        health.problem = nil
        health.since = nil
        if complete { health.lastComplete = now }
        health.save(defaults)
    }

    /// Signed in again: the old problem is over, and nothing is called saved before it is.
    static func signedInAgain(_ defaults: UserDefaults = .standard) {
        reached(complete: false, defaults)
    }
}

/// The one answer a screen needs. "Saved" only when nothing waits, nothing was left out and nothing is in the way.
public enum BackupStatus: Equatable, Sendable {
    /// No account: nothing is backed up.
    case noAccount
    case saved(Date)
    /// On its way. nil: has never been complete on this phone.
    case waiting(lastComplete: Date?)
    case stopped(BackupProblem, since: Date, lastComplete: Date?)

    static func read(_ health: BackupHealth, hasAccount: Bool, hasSignIn: Bool, unsent: Bool, now: Date = .now) -> BackupStatus {
        guard hasAccount else { return .noAccount }
        if let problem = health.problem { return .stopped(problem, since: health.since ?? now, lastComplete: health.lastComplete) }
        // An account without a sign-in (the Keychain lost it): only signing in again helps.
        guard hasSignIn else { return .stopped(.signInExpired, since: health.since ?? now, lastComplete: health.lastComplete) }
        guard !unsent, let saved = health.lastComplete else { return .waiting(lastComplete: health.lastComplete) }
        return .saved(saved)
    }
}

/// Whose sign-in a token is, read from the token itself (`backend/src/lib/sessionToken.js`). Not a check of it: the server does that.
enum SignInToken {
    static func account(_ token: String) -> String? {
        guard let first = token.split(separator: ".").first else { return nil }
        var text = first.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while text.count % 4 != 0 { text += "=" }
        guard let data = Data(base64Encoded: text),
              let payload = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return payload["sub"] as? String
    }

    /// False only when the token surely names another account.
    static func belongs(_ token: String, to athleteId: String) -> Bool {
        account(token).map { $0.caseInsensitiveCompare(athleteId) == .orderedSame } ?? true
    }
}
