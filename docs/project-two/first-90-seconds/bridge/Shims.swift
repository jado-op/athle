import Foundation
public enum PainArea: String, Codable, Sendable, CaseIterable, Identifiable {
    case head, neck, shoulder, chest, arm, back, core, hip, leg, knee, ankle, other
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .head: "Head"
        case .neck: "Neck"
        case .shoulder: "Shoulder"
        case .chest: "Chest"
        case .arm: "Arm / wrist"
        case .back: "Back"
        case .core: "Stomach / sides"
        case .hip: "Hip / groin"
        case .leg: "Thigh / calf"
        case .knee: "Knee"
        case .ankle: "Ankle / foot"
        case .other: "Somewhere else"
        }
    }
}
public enum PainLevel: String, Codable, Sendable, CaseIterable, Identifiable {
    case little, some, lot
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .little: "A little"
        case .some: "Quite a bit"
        case .lot: "A lot"
        }
    }
}
public struct PainReport: Codable, Sendable, Equatable {
    public var day: String
    public var areas: [PainArea]
    public var level: PainLevel

    public init(day: String, areas: [PainArea], level: PainLevel) {
        self.day = day
        self.areas = areas
        self.level = level
    }

    /// A head injury isn't trained through at all.
    public var involvesHead: Bool { areas.contains(.head) }

    /// A new answer joined with what was already said that day: every area,
    /// the higher level (said twice is never said less).
    public static func joining(_ existing: PainReport?, day: String, areas: Set<PainArea>, level: PainLevel) -> PainReport {
        let all = PainArea.allCases.filter { areas.contains($0) || (existing?.areas.contains($0) ?? false) }
        let levels = PainLevel.allCases
        let higher = max(levels.firstIndex(of: level) ?? 0, existing.flatMap { levels.firstIndex(of: $0.level) } ?? 0)
        return PainReport(day: day, areas: all, level: levels[higher])
    }
}
public enum DayKey {
    /// YYYY-MM-DD in the athlete's calendar.
    public static func of(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}
public struct PracticeLog: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    /// YYYY-MM-DD
    public var day: String
    public var sportSlug: String
    /// What the practice was made of ("Range session", "Putting"…).
    public var types: [String]
    /// 1 (easy) … 5 (exhausting)
    public var hard: Int
    /// 1 (badly) … 5 (great)
    public var went: Int
    /// 1 … 5, how the athlete felt afterwards
    public var mood: Int
    public var minutes: Int?
    /// Exact tracking: muscle groups that feel worked.
    public var tiredMuscles: [String]
    /// Exact tracking: each part of the game (club, stroke, skill) → 1 poor … 4 great.
    public var ratings: [String: Int]
    public var note: String?
    /// What kind of practice (§16): "walkthrough", "drills", "live", "mixed" or "unsure".
    public var intent: String?
    /// Optional: 1 not much … 3 a lot.
    public var enjoyment: Int?
    /// Session effort 0–10 (CR-10) as the athlete rated it in the evening; nil
    /// when only the 1–5 `hard` is known. Effort × minutes is practice's load.
    public var rpe: Int?
    /// The kind of practice it was ("On snow", "Dry land"; `SportLanguage.kinds`), only when the athlete said or set it.
    /// Kept apart from `types` (what the practice was made of), so the stats and their insight never count it.
    public var kind: String? = nil
    /// Made from a watch workout (`WearableLoad`, "Was this your practice?"). Nil in logs from before this was kept:
    /// `isFromWatch` reads their note.
    public var fromWatch: Bool? = nil

    /// Whether a watch brought this practice in, in every language (B252): older logs saved the note already translated.
    public var isFromWatch: Bool { fromWatch ?? note.map(Self.isWatchNote) ?? false }

    /// The note a watch practice carries. Kept in English and translated when it is shown (`shownNote`).
    public static func watchNote(_ device: String) -> String { watchNoteStarts[0] + device }

    /// "From your %@" as the app wrote it in each language before the note was kept in English (l10n keeps no history).
    static let watchNoteStarts = ["From your ", "Aus deinem ", "De tu ", "De ton ", "Do seu ", "Dal tuo "]

    static func isWatchNote(_ note: String) -> Bool {
        watchNoteStarts.contains { note.hasPrefix($0) } || (note.hasPrefix("あなたの") && note.hasSuffix("より"))
    }

    /// The note in the athlete's language.
    public var shownNote: String? {
        guard let note, note.hasPrefix(Self.watchNoteStarts[0]) else { return note }
        return tr("From your \(String(note.dropFirst(Self.watchNoteStarts[0].count)))")
    }

    /// How it went as the athlete said it (0: not said). Logs made from a watch
    /// workout used to carry an invented "3, 3"; those count as not said. Logs with `fromWatch` never did: a 3 there is
    /// the athlete's own.
    public var saidWent: Int {
        fromWatch == nil && isFromWatch && went == 3 && mood == 3 ? 0 : went
    }

    /// The note on a practice confirmed with one tap on Home the next morning ("Went · hard").
    public static let confirmedNote = "Confirmed the next morning"

    /// How hard it was, only when the athlete said so: with "how it went", or with the one tap on Home, whose whole answer
    /// is how hard it was. The form opens at 3 and a watch guesses, so `hard` alone proves nothing.
    public var saidHard: Int? { saidWent > 0 || note == Self.confirmedNote ? hard : nil }

    public init(id: String = UUID().uuidString, day: String, sportSlug: String, types: [String], hard: Int, went: Int, mood: Int,
                minutes: Int? = nil, tiredMuscles: [String] = [], ratings: [String: Int] = [:], note: String? = nil,
                intent: String? = nil, enjoyment: Int? = nil, rpe: Int? = nil) {
        self.id = id
        self.day = day
        self.sportSlug = sportSlug
        self.types = types
        self.hard = hard
        self.went = went
        self.mood = mood
        self.minutes = minutes
        self.tiredMuscles = tiredMuscles
        self.ratings = ratings
        self.note = note
        self.intent = intent
        self.enjoyment = enjoyment
        self.rpe = rpe
    }

    /// CR-10 effort 0–10 → the log's 1 (easy) … 5 (exhausting).
    public static func hard(fromRPE rpe: Int) -> Int { min(5, max(1, (rpe + 1) / 2)) }
}
public struct EveningSignal: Sendable, Equatable {
    /// 1 easy … 4 very hard.
    public var hardness: Int?
    /// 1 good, 2 tired, 3 very tired, 4 something hurt.
    public var body: Int?

    public init(hardness: Int?, body: Int?) {
        self.hardness = hardness
        self.body = body
    }
}
public enum ReadinessBand: String, Codable, Sendable {
    case green = "GREEN"
    case amber = "AMBER"
    case red = "RED"
}
public struct Dose: Codable, Sendable, Hashable {
    public var kind: String // "reps" | "time" | "distance" | "contacts"
    public var sets: Int
    public var reps: Int?
    public var seconds: Int?
    public var metres: Double?
    public var contacts: Int?
    public var load: String?
    public var tempo: String?
    public var perSide: Bool?

    public init(
        kind: String, sets: Int, reps: Int? = nil, seconds: Int? = nil, metres: Double? = nil,
        contacts: Int? = nil, load: String? = nil, tempo: String? = nil, perSide: Bool? = nil
    ) {
        self.kind = kind
        self.sets = sets
        self.reps = reps
        self.seconds = seconds
        self.metres = metres
        self.contacts = contacts
        self.load = load
        self.tempo = tempo
        self.perSide = perSide
    }
}
public struct CustomItem: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var itemSlug: String
    public var dose: Dose
    public var restSec: Int

    public init(id: UUID = UUID(), itemSlug: String, dose: Dose, restSec: Int) {
        self.id = id
        self.itemSlug = itemSlug
        self.dose = dose
        self.restSec = restSec
    }

    /// Straight from the library, with the item's own starting dose.
    public init(item: CatalogueItem) {
        self.init(itemSlug: item.slug, dose: item.defaultDose, restSec: item.restSeconds)
    }
}
public struct CustomWorkout: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var title: String
    public var items: [CustomItem]
    public var updatedAt: Date
    /// The code it's shared under, once shared.
    public var shareCode: String?

    public init(id: UUID = UUID(), title: String, items: [CustomItem], updatedAt: Date = .now, shareCode: String? = nil) {
        self.id = id
        self.title = title
        self.items = items
        self.updatedAt = updatedAt
        self.shareCode = shareCode
    }

    /// The athlete's editable copy of a planned workout.
    public init(session: GeneratedSession) {
        self.init(title: session.title, items: session.items.sorted { $0.order < $1.order }.map {
            CustomItem(itemSlug: $0.itemSlug, dose: $0.dose, restSec: $0.restSec)
        })
    }

    public var estimatedMinutes: Int {
        max(1, items.reduce(0) { $0 + PlanGenerator.estimatedMinutes(dose: $1.dose, restSec: $1.restSec) })
    }

    /// Whether it can be done in the time and with the equipment told for a day (nil: nothing was told about it). The longer
    /// of the two estimates counts: a limit that was said is a limit.
    public func fits(minutes: Int?, equipment: Set<String>?, catalogue: Catalogue) -> Bool {
        if let minutes {
            let planned = session(date: .now, catalogue: catalogue).items
            let measured = SessionDuration.of(planned, loaded: { catalogue.item($0).map(SessionDuration.isLoaded) ?? false }, conditioningMinutes: nil)
            guard max(estimatedMinutes, measured.totalMinutes) <= minutes else { return false }
        }
        guard let equipment else { return true }
        return items.allSatisfy { catalogue.item($0.itemSlug).map { PlanGenerator.hasEquipment($0, available: equipment) } ?? true }
    }

    /// As a session the app can show, start and log.
    public func session(date: Date, catalogue: Catalogue? = nil, slot: Int? = nil,
                        rationale: String = "You chose this one.") -> GeneratedSession {
        let items = items.enumerated().map { index, item in
            GeneratedPlannedItem(
                itemSlug: item.itemSlug, order: index, dose: item.dose, restSec: item.restSec,
                rationale: rationale,
                // The quality the exercise trains most, so game-week tapering still knows what it is.
                quality: catalogue?.item(item.itemSlug)?.qualities.max { $0.value < $1.value }?.key ?? ""
            )
        }
        let focus = Array(Set(items.map(\.quality).filter { !$0.isEmpty })).sorted()
        return GeneratedSession(date: date, title: title, focusQualities: focus,
                                estimatedMinutes: estimatedMinutes, items: items, slot: slot)
    }
}
