import Foundation

/// "Something hurts" (#40, canon 3.1, navigation-final 2.8): what is picked on the one pain page, before it is saved.
/// Head and chest never wait for a level or a Save. A second report is added to the day's, it never replaces it.
/// Foundation only (harness: `PainDraftTests`); `PainIntake` writes it into the stores that exist.
public struct PainDraft: Sendable, Equatable {
    /// The places with a chip, in the page's order. Head and chest have rows of their own above.
    public static let places: [PainArea] = [.neck, .shoulder, .arm, .back, .core, .hip, .leg, .knee, .ankle, .other]

    /// Already said today: shown picked. Only "Gone" takes a place away.
    public let saved: [PainArea]
    public let savedLevel: PainLevel?
    public private(set) var picked: Set<PainArea>
    public var level: PainLevel?

    public init(today: PainReport? = nil, suggested: Set<PainArea> = []) {
        saved = PainArea.allCases.filter { today?.areas.contains($0) ?? false }
        savedLevel = today?.level
        picked = suggested.subtracting(today?.areas ?? []).subtracting([.head, .chest])
    }

    public func isPicked(_ area: PainArea) -> Bool { picked.contains(area) || saved.contains(area) }

    public mutating func tap(_ area: PainArea) {
        guard Self.places.contains(area), !saved.contains(area) else { return }
        if picked.contains(area) { picked.remove(area) } else { picked.insert(area) }
    }

    /// A new place with its level, or a place from before that got worse.
    public var canSave: Bool { level != nil && (!picked.isEmpty || worseThanSaved) }
    private var worseThanSaved: Bool {
        guard !saved.isEmpty, let level, let savedLevel, let new = PainLevel.allCases.firstIndex(of: level),
              let old = PainLevel.allCases.firstIndex(of: savedLevel) else { return false }
        return new > old
    }
    /// X asks "Save this first?" only when something would be lost.
    public var hasUnsaved: Bool { !picked.isEmpty || level != nil }

    /// The day's report after Save.
    public func report(day: String, existing: PainReport?) -> PainReport? {
        guard canSave, let level else { return nil }
        return PainReport.joining(existing, day: day, areas: picked, level: level)
    }

    /// Places tapped but not saved yet: they go along when the head or chest is told, nothing picked is lost.
    public var unsaved: Set<PainArea> { picked }

    /// Chest pain needs no level: it is saved at the strictest one, so the gate stops every workout today.
    public static func chest(day: String, existing: PainReport?, also: Set<PainArea> = []) -> PainReport {
        PainReport.joining(existing, day: day, areas: also.union([.chest]), level: .lot)
    }

    /// The head joins what was said before; the pause itself is the day status.
    public static func head(day: String, existing: PainReport?, also: Set<PainArea> = [], level: PainLevel? = nil) -> PainReport {
        PainReport.joining(existing, day: day, areas: also.union([.head]), level: level ?? existing?.level ?? .some)
    }
}

/// "Anything wrong today?" (canon page 8): the two questions before a workout on a day without a check-in. Nothing is
/// preselected and it can't be skipped. It saves pain and illness, never a check-in: sleep and energy weren't asked.
public struct StartQuestions: Sendable, Equatable {
    /// Pain still open from before: asked place by place first.
    public let openPlaces: [PainArea]
    public var gone: [PainArea: Bool] = [:]
    public var hurts: Bool?
    public var sick: IllnessAnswer?

    public init(openPlaces: [PainArea] = [], sick: IllnessAnswer? = nil) {
        self.openPlaces = openPlaces.filter { $0 != .head }
        self.sick = sick
    }

    public var isComplete: Bool { hurts != nil && sick != nil && openPlaces.allSatisfy { gone[$0] != nil } }
    /// The places said gone now: each closes on its own and eases back in over ten days.
    public var closed: Set<PainArea> { Set(openPlaces.filter { gone[$0] == true }) }

    public enum Outcome: Sendable, Equatable {
        /// Nothing new: the workout opens.
        case go
        /// Something hurts or isn't sure: the workout is built again and shown before it starts.
        case changed
        /// Sick, or told to rest: nothing starts.
        case rest
    }

    public var outcome: Outcome? {
        guard isComplete else { return nil }
        if sick == .yes { return .rest }
        let stillHurts = openPlaces.contains { gone[$0] == false }
        return hurts == true || sick == .unsure || stillHurts || !closed.isEmpty ? .changed : .go
    }

    // MARK: Once a day

    static let key = "ui.startQuestionsDay"

    /// Asked before the first workout of a day without a check-in, from every door. A workout carried on was asked at its start.
    public static func isDue(checkedInToday: Bool, resuming: Bool, held: Bool, on date: Date = .now, calendar: Calendar = .current,
                             _ defaults: UserDefaults = .standard) -> Bool {
        guard !checkedInToday, !resuming, !held else { return false }
        return defaults.string(forKey: key) != DayKey.of(date, calendar: calendar)
    }

    public static func markAnswered(on date: Date = .now, calendar: Calendar = .current, _ defaults: UserDefaults = .standard) {
        defaults.set(DayKey.of(date, calendar: calendar), forKey: key)
    }
}

/// "I feel better" (home-final 2.3): two questions, and only the athlete's own yes with nobody's rest order open ends
/// being sick. It always starts the easier days.
public struct FeelBetter: Sendable, Equatable {
    public enum RestOrder: String, Sendable, CaseIterable {
        case none, cleared, resting
        public var title: String {
            switch self {
            case .none: "No"
            case .cleared: "Yes, and I'm cleared"
            case .resting: "Yes, still resting"
            }
        }
    }

    public var well: Bool?
    public var told: RestOrder?

    public init() {}

    /// "Not yet" ends the questions at once.
    public var isComplete: Bool { well == false || (well == true && told != nil) }
    public var ends: Bool { well == true && (told == RestOrder.none || told == .cleared) }
}
