import Foundation

/// Pain notes and training pauses on their way to the team, kept until they arrive (XS01): without internet they used to
/// be lost without a word, while the page said the staff can see them. Each keeps the day it is about and they go out in
/// the order they were told, so "gone" never overtakes "hurts". The server still keeps them only while the athlete
/// shares with a team. Phone only, never backed up, gone with a log out. Foundation only (harness: `HealthOutboxTests`).
public struct HealthNote: Codable, Sendable, Equatable {
    public var day: String
    public var kind: String
    public var areas: [String]
    public var level: String?
    public var toldAt: Date

    public init(day: String, kind: String, areas: [String] = [], level: String? = nil, toldAt: Date = .now) {
        self.day = day
        self.kind = kind
        self.areas = areas
        self.level = level
        self.toldAt = toldAt
    }
}

public enum HealthOutbox {
    static let key = "healthOutbox.v1"
    /// After a week the note says nothing about now any more.
    static let maxAge: TimeInterval = 7 * 86_400

    public enum Answer: Sendable, Equatable {
        case sent
        /// The server understood and refused: trying again won't help.
        case refused
        /// No connection, signed out for a moment, the server is busy: keep it.
        case later
    }

    /// What an HTTP status means for a waiting note.
    public static func answer(status: Int) -> Answer {
        switch status {
        case 200..<300: .sent
        case 401, 403, 408, 425, 429, 500...: .later
        default: .refused
        }
    }

    public static func waiting(now: Date = .now, _ defaults: UserDefaults = .standard) -> [HealthNote] {
        (defaults.data(forKey: key).flatMap { try? JSONDecoder().decode([HealthNote].self, from: $0) } ?? [])
            .filter { now.timeIntervalSince($0.toldAt) < maxAge }
    }

    public static func add(_ note: HealthNote, now: Date = .now, _ defaults: UserDefaults = .standard) {
        store(Array((waiting(now: now, defaults) + [note]).suffix(50)), defaults)
    }

    /// The first one was sent (or refused).
    public static func removeFirst(_ note: HealthNote, now: Date = .now, _ defaults: UserDefaults = .standard) {
        var notes = waiting(now: now, defaults)
        if let index = notes.firstIndex(of: note) { notes.remove(at: index) }
        store(notes, defaults)
    }

    private static func store(_ notes: [HealthNote], _ defaults: UserDefaults) {
        if notes.isEmpty { defaults.removeObject(forKey: key) } else { defaults.set(try? JSONEncoder().encode(notes), forKey: key) }
    }
}
