import Foundation

/// Where this account is signed in (backend/src/routes/devices.js; the contract is in
/// docs/technical-excellence/DEVICES.md). No screen here: this is what one needs.
public extension APIClient {
    struct SignedInDevice: Decodable, Sendable, Equatable, Identifiable {
        public enum Kind: String, Sendable { case app, browser = "dashboard" }
        public let id: String
        /// The server's word is "app" or "dashboard" (a browser); a kind added later reads as nil and is still shown and logged out like the others.
        public var kind: Kind? { Kind(rawValue: kindWord) }
        let kindWord: String
        /// "iPhone", or the browser's name. Never the name its owner gave the phone.
        public let device: String
        public let signedInAt: Date
        /// To the day, or as the server last noted it: a hint, never "online now".
        public let lastUsedOn: Date?
        /// The one asking. None is current while this phone still has a sign-in from before the list (`olderSignIns`).
        public let current: Bool

        private enum CodingKeys: String, CodingKey { case id, kindWord = "kind", device, signedInAt, lastUsedOn, current }

        public init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            id = try values.decode(String.self, forKey: .id)
            kindWord = try values.decode(String.self, forKey: .kindWord)
            device = try values.decode(String.self, forKey: .device)
            let signedIn = try values.decode(String.self, forKey: .signedInAt)
            guard let date = APIClient.date(iso: signedIn) else {
                throw DecodingError.dataCorruptedError(forKey: .signedInAt, in: values, debugDescription: signedIn)
            }
            signedInAt = date
            lastUsedOn = try values.decodeIfPresent(String.self, forKey: .lastUsedOn).flatMap(APIClient.date(iso:))
            current = try values.decode(Bool.self, forKey: .current)
        }
    }

    struct SignedInDevices: Decodable, Sendable, Equatable {
        public let devices: [SignedInDevice]
        /// Sign-ins from before the list may still work somewhere. They can't be shown one by one; only
        /// "log out all others" ends them.
        public let olderSignIns: Bool
    }

    struct OthersSignedOut: Decodable, Sendable, Equatable {
        public let signedOut: Int
        /// Only for a phone whose own sign-in was from before the list: its new one, the old one has just ended.
        public let sessionToken: String?
    }

    func signedInDevices(sessionToken: String) async throws -> SignedInDevices {
        try await devices("GET", "athlete/devices", sessionToken: sessionToken)
    }

    /// Logs one device out, its pushes and the browsers it approved too. Already gone counts as done.
    func signOutDevice(id: String, sessionToken: String) async throws {
        do {
            let _: Nothing = try await devices("DELETE", "athlete/devices/\(id)", sessionToken: sessionToken)
        } catch APIError.http(status: 404, _) {}
    }

    /// Ends the sign-in this phone uses, for "Log out".
    func signOutThisDevice(sessionToken: String) async throws {
        try await signOutDevice(id: "current", sessionToken: sessionToken)
    }

    /// Use `DeviceSessions.signOutOthers`, which also keeps the new token.
    func signOutOtherDevices(sessionToken: String) async throws -> OthersSignedOut {
        try await devices("POST", "athlete/devices/sign-out-others", sessionToken: sessionToken)
    }

    private struct Nothing: Decodable, Sendable {}

    private func devices<T: Decodable & Sendable>(_ method: String, _ path: String, sessionToken: String) async throws -> T {
        var request = URLRequest(url: baseURL.appending(path: path))
        request.httpMethod = method
        request.setValue("Bearer \(sessionToken)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await perform(request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw apiError(from: response, data: data)
        }
        do {
            return try JSONDecoder().decode(T.self, from: data.isEmpty ? Data("{}".utf8) : data)
        } catch {
            throw APIError.decoding
        }
    }

    internal static func date(iso string: String) -> Date? {
        if let date = parseTimestamp(string) { return date }
        let day = ISO8601DateFormatter()
        day.formatOptions = [.withFullDate]
        return day.date(from: string)
    }
}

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

public enum DeviceSessions {
    /// What this phone calls itself: the kind of device, never the name its owner gave it ("Sam's iPhone").
    public static let deviceWord: String = {
        var info = utsname()
        uname(&info)
        let machine = withUnsafeBytes(of: &info.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        return word(forMachine: machine)
    }()

    static func word(forMachine machine: String) -> String { machine.hasPrefix("iPad") ? "iPad" : "iPhone" }

    /// Logs every other device out and keeps the new token when the server hands one out. Returns how many it ended.
    public static func signOutOthers(apiClient: APIClient, tokenStore: any TokenStore) async throws -> Int {
        guard let token = try tokenStore.read() else { throw APIClient.APIError.http(status: 401, code: nil) }
        let answer = try await apiClient.signOutOtherDevices(sessionToken: token)
        // Someone else signed in on this phone meanwhile: their token stays.
        if let new = answer.sessionToken, try tokenStore.read() == token { try tokenStore.save(new) }
        return answer.signedOut
    }

    /// Whether the sign-in in use has ended. A request sent with an older token says nothing about the one stored now
    /// ("log out all others" and signing in again replace it while a backup may be under way).
    public static func ended(_ error: Error, sentWith token: String, tokenStore: any TokenStore) -> SessionEnd? {
        guard let end = SessionEnd(error), (try? tokenStore.read()) == token else { return nil }
        return end
    }

    /// "Log out": tells the server in the background. Without a connection the sign-in stays in the list until it runs out.
    static func endThisOne(tokenStore: any TokenStore, apiClient: APIClient = APIClient(baseURL: AppConfig.backendBaseURL)) {
        guard let token = try? tokenStore.read() else { return }
        Task.detached { try? await apiClient.signOutThisDevice(sessionToken: token) }
    }
}
