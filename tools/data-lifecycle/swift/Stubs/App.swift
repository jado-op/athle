import CryptoKit
import Foundation
import SwiftData

// The app around the backup, as small as it can be.
func CFGetTypeID(_ n: NSNumber) -> Int { String(cString: n.objCType) == "c" ? 1 : 0 }
func CFBooleanGetTypeID() -> Int { 1 }

enum ParentConsentStore { static func recordAccountApproval() {} }
enum DemoData { static let isEnabled = false }
public enum AppConfig { public static let backendBaseURL = URL(string: "https://example.invalid")! }
enum DecisionTraceStore { static let key = "progress.decisionTraces" }
enum CampusLog { static func weekKey(_ d: Date) -> String { "week" }; static func lessons(inWeekOf d: Date) -> Int { 0 } }
enum MindsetStore { static func reflectionDays(inWeekOf d: Date) -> Int { 0 } }
enum BenchmarkCatalog { static func tests(for s: String?) -> [String] { [] } }
enum BenchmarkStore { static let results: [String] = [] }
enum BenchmarkMath { static func headline(_ r: [String], tests: [String]) -> String? { nil } }
enum AcademyStore {
    static func delete() { for key in UserDefaults.standard.dictionaryRepresentation().keys where key.hasPrefix("academyTwin.") { UserDefaults.standard.removeObject(forKey: key) } }
}

public protocol TokenStore: Sendable { func save(_ token: String) throws; func read() throws -> String?; func delete() throws }
public struct KeychainTokenStore: TokenStore { public init() {}; public func save(_ t: String) {}; public func read() -> String? { "token" }; public func delete() {} }

/// The athlete's iCloud Keychain on this phone.
extension CloudSeal {
    nonisolated(unsafe) static var keychain: SymmetricKey?
    nonisolated(unsafe) static var keysMade = 0
    static func key(createIfMissing: Bool = true) -> SymmetricKey? {
        if let keychain { return keychain }
        guard createIfMissing else { return nil }
        keysMade += 1
        keychain = SymmetricKey(size: .bits256)
        return keychain
    }
}

enum UnitSystem: String { case metric, imperial }
enum CompetitionKind: String { case game = "GAME" }
public enum ReadinessBand: String { case green = "GREEN" }
public enum SessionSource: String { case phone = "PHONE", watch = "WATCH" }

public class Row: PersistentModel { public var isDeleted = false; public var modelContext: ModelContext? }
public final class Athlete: Row {
    var id = "account", appleUserId = "apple", displayName: String?, birthDate = Date(timeIntervalSince1970: 0), unitSystem = UnitSystem.metric, trainsUnderCoach = false
    var equipmentAvailable: [String] = [], createdAt = Date(timeIntervalSince1970: 0)
    var isGuest: Bool { appleUserId.hasPrefix("guest-") }
    private func all<T: PersistentModel>(_ type: T.Type) -> [T] { (try? modelContext?.fetch(FetchDescriptor<T>())) ?? [] }
    var sports: [AthleteSport] { all(AthleteSport.self) }
    var activeSport: AthleteSport? { sports.first }
    var competitions: [Competition] { all(Competition.self) }
    var skillBlocks: [SkillBlock] { all(SkillBlock.self) }
    var checkIns: [CheckIn] { all(CheckIn.self) }
    var sessions: [Session] { all(Session.self) }
}
final class AthleteSport: Row {
    var id, sportSlug: String, positionSlug, formatSlug: String?, seasonStart, seasonEnd: Date, isPrimary: Bool
    init(id: String, sportSlug: String, positionSlug: String?, formatSlug: String?, seasonStart: Date, seasonEnd: Date, isPrimary: Bool, athlete: Athlete?) {
        (self.id, self.sportSlug, self.positionSlug, self.formatSlug, self.seasonStart, self.seasonEnd, self.isPrimary) = (id, sportSlug, positionSlug, formatSlug, seasonStart, seasonEnd, isPrimary)
    }
}
final class Competition: Row {
    var id, sportSlug: String, date: Date, kind: CompetitionKind, isHome: Bool, notes: String?
    init(id: String, sportSlug: String, date: Date, kind: CompetitionKind, isHome: Bool, notes: String?, athlete: Athlete?) {
        (self.id, self.sportSlug, self.date, self.kind, self.isHome, self.notes) = (id, sportSlug, date, kind, isHome, notes)
    }
}
final class SkillBlock: Row {
    var id, sportSlug, skillSlug, seed: String, targetDate, generatedAt: Date
    init(id: String, sportSlug: String, skillSlug: String, targetDate: Date, generatedAt: Date, seed: String, athlete: Athlete?) {
        (self.id, self.sportSlug, self.skillSlug, self.targetDate, self.generatedAt, self.seed) = (id, sportSlug, skillSlug, targetDate, generatedAt, seed)
    }
}
public final class CheckIn: Row {
    public var date: Date, sleepQuality: Int, sleepHours: Double?, soreness: Int, sorenessAreas: [String], energy, stress: Int
    var athlete: Athlete?
    public var readinessBand: ReadinessBand?, readinessZ: Double?, clientId: String, syncedAt: Date?
    init(date: Date, sleepQuality: Int, sleepHours: Double?, soreness: Int, sorenessAreas: [String], energy: Int, stress: Int,
         readinessBand: ReadinessBand?, readinessZ: Double?, clientId: String, athlete: Athlete?) {
        (self.date, self.sleepQuality, self.sleepHours, self.soreness, self.sorenessAreas) = (date, sleepQuality, sleepHours, soreness, sorenessAreas)
        self.athlete = athlete
        (self.energy, self.stress, self.readinessBand, self.readinessZ, self.clientId) = (energy, stress, readinessBand, readinessZ, clientId)
    }
}
public struct Planned { public var id: String }
public final class Session: Row {
    public var startedAt: Date, endedAt: Date?, sessionRPE: Int?, minutes: Int, source: SessionSource, healthKitWorkoutId, notes: String?
    var athlete: Athlete?
    public var clientId: String, syncedAt: Date?, plannedSession: Planned?
    public var sets: [SetLog] { ((try? modelContext?.fetch(FetchDescriptor<SetLog>())) ?? []).filter { $0.session === self } }
    init(startedAt: Date, endedAt: Date?, sessionRPE: Int?, minutes: Int, source: SessionSource, healthKitWorkoutId: String?, notes: String?,
         clientId: String, syncedAt: Date?, athlete: Athlete?) {
        (self.startedAt, self.endedAt, self.sessionRPE, self.minutes, self.source) = (startedAt, endedAt, sessionRPE, minutes, source)
        self.athlete = athlete
        (self.healthKitWorkoutId, self.notes, self.clientId, self.syncedAt) = (healthKitWorkoutId, notes, clientId, syncedAt)
    }
}
public final class SetLog: Row {
    public var itemSlug: String, setIndex: Int, reps: Int?, weightKg: Double?, seconds: Int?, distanceM: Double?, contacts: Int?, side: String?, clientId: String
    weak var session: Session?
    init(itemSlug: String, setIndex: Int, reps: Int?, weightKg: Double?, seconds: Int?, distanceM: Double?, contacts: Int?, side: String?, clientId: String, session: Session) {
        (self.itemSlug, self.setIndex, self.reps, self.weightKg, self.seconds) = (itemSlug, setIndex, reps, weightKg, seconds)
        (self.distanceM, self.contacts, self.side, self.clientId, self.session) = (distanceM, contacts, side, clientId, session)
    }
}

/// The server's rules (backend/src/routes/state.js, sync.js), in memory. The real routes are driven by the Node half.
@MainActor final class FakeServer {
    var states: [String: APIClient.SyncedDoc] = [:]
    var sessions: [String: APIClient.SyncSessionRequest] = [:]
    var now = Date(timeIntervalSince1970: 1_800_000_000)
    /// Called before each request with its name; throwing = no connection. `answerLost`: it arrives, the answer doesn't.
    var before: (String) async throws -> Void = { _ in }
    var answerLost: Set<String> = []
    /// Documents the server leaves out (too large): named in `errors`, missing in the answer.
    var refuses: Set<String> = []
    var calls: [String] = []
    var signedOut: [String] = []
    /// The server has answered, the phone has not read it yet.
    var afterFetch: () async -> Void = {}
    /// nil: a server from before reset numbers.
    var resets: [String: Int]?
    var since: [Date?] = []

    func request(_ name: String, _ work: () -> Void = {}) async throws {
        calls.append(name)
        try await before(name)
        work()
        if answerLost.contains(name) { throw CancellationError() }
    }
}

public struct APIClient: Sendable {
    public enum APIError: Error { case http(status: Int, code: String?), decoding, transport(underlying: Error) }
    public struct AuthResponse: Sendable {
        public struct AthleteSummary: Sendable { public var id, appleUserId: String }
        public var sessionToken: String, athlete: AthleteSummary, parentConsentApproved = false
    }
    @MainActor public func signOutThisDevice(sessionToken: String) async throws { try await server.request("signOut") { server.signedOut.append(sessionToken) } }
    public struct SyncedDoc: Sendable, Equatable { public var json: Data; public var updatedAt: Date; public var reset: Int?; public init(json: Data, updatedAt: Date, reset: Int? = nil) { self.json = json; self.updatedAt = updatedAt; self.reset = reset } }
    public struct SyncSessionRequest: Sendable {
        public struct SessionPayload: Sendable { var clientId: String, startedAt: Date, endedAt: Date?, sessionRPE: Int?, minutes: Int, source: String, plannedSessionId, healthKitWorkoutId: String? }
        public struct SetPayload: Sendable { var clientId, itemSlug: String, setIndex: Int, reps: Int?, weightKg: Double?, seconds: Int?, distanceM: Double?, contacts: Int?, side: String? }
        var session: SessionPayload, sets: [SetPayload]
    }
    public struct CheckInPayload: Sendable { var clientId: String, date: Date, sleepQuality: Int, sleepHours: Double?, soreness: Int, sorenessAreas: [String], energy, stress: Int, readinessBand: String?, readinessZ: Double? }
    public struct RemoteCheckIn: Sendable { var clientId, date: String, sleepQuality: Int, sleepHours: Double?, soreness: Int, sorenessAreas: [String]?, energy, stress: Int, readinessBand: String?, readinessZ: Double? }
    public struct RemoteSession: Sendable {
        public struct RemoteSet: Sendable { var clientId, itemSlug: String, setIndex: Int, reps: Int?, weightKg: Double?, seconds: Int?, distanceM: Double?, contacts: Int?, side: String? }
        var clientId, startedAt: String, endedAt: String?, sessionRPE: Int?, minutes: Int, source: String, healthKitWorkoutId, notes: String?, sets: [RemoteSet]
    }
    private let server: FakeServer
    init(_ server: FakeServer) { self.server = server }
    public init(baseURL: URL) { fatalError("the app's own client is never used here") }

    private static func iso(_ d: Date) -> String { let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return f.string(from: d) }
    public static func parseTimestamp(_ s: String) -> Date? { let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return f.date(from: s) }

    @MainActor public func fetchState(sessionToken: String) async throws -> [String: SyncedDoc] { try await server.request("fetchState"); return server.states }
    @MainActor public func fetchBackup(sessionToken: String) async throws -> (states: [String: SyncedDoc], resets: [String: Int]?) { try await server.request("fetchState"); let answer = (server.states, server.resets); await server.afterFetch(); return answer }
    @MainActor public func pushState(_ docs: [String: SyncedDoc], sessionToken: String) async throws -> [String: SyncedDoc] {
        var outdated: Set<String> = []
        try await server.request(docs.keys.contains("deleted.academyTwin") ? "pushMarker" : "pushState") {
            for (key, doc) in docs where !server.refuses.contains(key) {
                if let current = server.resets?[key], current > 0 || doc.reset != nil, (doc.reset ?? 0) != current { outdated.insert(key); continue }
                // To the millisecond, like the real one. A time in the future becomes the server's own.
                let claimed = Self.parseTimestamp(Self.iso(doc.updatedAt))!, latest = server.now.addingTimeInterval(120)
                let at = claimed > latest ? server.now : claimed
                if let old = server.states[key], old.updatedAt >= at, old.updatedAt <= latest { continue }
                server.states[key] = .init(json: doc.json, updatedAt: at)
            }
        }
        return server.states.filter { docs[$0.key] != nil && !server.refuses.contains($0.key) && !outdated.contains($0.key) }
    }
    @MainActor @discardableResult public func deleteState(_ key: String, reset: Int? = nil, sessionToken: String) async throws -> Int? {
        try await server.request("deleteState") {
            guard let reset, let current = server.resets?[key] else { server.states[key] = nil; return }
            if reset > current { server.resets![key] = reset; server.states[key] = nil }
        }
        return reset == nil ? nil : server.resets?[key]
    }
    @MainActor public func deleteSession(clientId: String, sessionToken: String) async throws { try await server.request("deleteSession") { server.sessions[clientId] = nil } }
    @MainActor public func syncSession(_ r: SyncSessionRequest, sessionToken: String) async throws { try await server.request("syncSession") { server.sessions[r.session.clientId] = r } }
    @MainActor public func syncCheckIn(_ c: CheckInPayload, sessionToken: String) async throws { try await server.request("syncCheckIn") }
    @MainActor public func fetchCheckIns(since: Date? = nil, sessionToken: String) async throws -> [RemoteCheckIn] { try await server.request("fetchCheckIns"); server.since.append(since); return [] }
    @MainActor public func fetchSessions(since: Date? = nil, sessionToken: String) async throws -> [RemoteSession] {
        try await server.request("fetchSessions")
        return server.sessions.values.filter { since == nil || $0.session.startedAt >= since! }.map { r in
            RemoteSession(clientId: r.session.clientId, startedAt: Self.iso(r.session.startedAt), endedAt: r.session.endedAt.map(Self.iso), sessionRPE: r.session.sessionRPE,
                          minutes: r.session.minutes, source: r.session.source, healthKitWorkoutId: nil, notes: nil,
                          sets: r.sets.map { .init(clientId: $0.clientId, itemSlug: $0.itemSlug, setIndex: $0.setIndex, reps: $0.reps, weightKg: $0.weightKg, seconds: $0.seconds, distanceM: $0.distanceM, contacts: $0.contacts, side: $0.side) })
        }
    }
}
