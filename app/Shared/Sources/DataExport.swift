import Foundation
import SwiftData

/// Me → Export my data: everything the athlete logged or told ATHLE, as one JSON file they own (B186).
@MainActor
enum DataExport {
    /// Writes the file and hands back where it is; nil when it couldn't be written. The folder is emptied first, so no
    /// older copy of someone's data stays on the phone, and `LocalWipe` empties it too.
    static func file(athlete: Athlete, now: Date = .now) -> URL? {
        guard let data = try? JSONSerialization.data(withJSONObject: payload(athlete: athlete, now: now), options: [.prettyPrinted, .sortedKeys]) else { return nil }
        clear()
        let url = folder.appending(path: ExportFormat.fileName(now))
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: url, options: [.atomic, .completeFileProtection])
            return url
        } catch {
            return nil
        }
    }

    static func clear() {
        let files = FileManager.default
        try? files.removeItem(at: folder)
        // Earlier builds wrote the export straight into the temporary folder, where nothing emptied it.
        for url in (try? files.contentsOfDirectory(at: files.temporaryDirectory, includingPropertiesForKeys: nil)) ?? []
        where url.lastPathComponent.hasPrefix("ATHLE-export-") && url.pathExtension == "json" {
            try? files.removeItem(at: url)
        }
    }

    private static var folder: URL { FileManager.default.temporaryDirectory.appending(path: "export", directoryHint: .isDirectory) }

    static func payload(athlete: Athlete, now: Date = .now, _ defaults: UserDefaults = .standard) -> [String: Any] {
        let iso = ISO8601DateFormatter()
        let checkIns: [[String: Any]] = athlete.checkIns.sorted { $0.date < $1.date }.map { row($0, iso) }
        let sessions: [[String: Any]] = athlete.sessions.sorted { $0.startedAt < $1.startedAt }.map { row($0, iso) }
        let games: [[String: Any]] = athlete.competitions.sorted { $0.date < $1.date }.map { game in
            compact(["id": game.id, "sport": game.sportSlug, "date": iso.string(from: game.date), "kind": game.kind.rawValue, "home": game.isHome,
                     "note": game.notes])
        }
        let sports: [[String: Any]] = athlete.sports.map { sport in
            compact(["sport": sport.sportSlug, "position": sport.positionSlug, "format": sport.formatSlug,
                     "seasonStart": iso.string(from: sport.seasonStart), "seasonEnd": iso.string(from: sport.seasonEnd), "active": sport.isPrimary])
        }
        let skillPlans: [[String: String]] = athlete.skillBlocks.map { ["sport": $0.sportSlug, "skill": $0.skillSlug, "target": iso.string(from: $0.targetDate)] }
        // Why each day's plan looked the way it did (§29).
        let decisions: [[String: Any]] = DecisionTraceStore.all().map { trace in
            ["day": trace.day, "decision": trace.decision.rawValue, "rules": trace.rules, "reasons": trace.reasonCodes,
             "unknown": trace.uncertainties, "shown": trace.selected, "release": trace.knowledgeRelease,
             "contentStatus": trace.contentStatus.rawValue, "inputs": trace.inputs]
        }
        let pain: [[String: Any]] = PainStore.all(defaults).map { ["day": $0.day, "areas": $0.areas.map(\.rawValue), "level": $0.level.rawValue] }
        // Practice, game results and ratings, reflections, push-ups, tests, goals, calendars, the twin's interview…
        let told = ExportFormat.grouped(defaults.dictionaryRepresentation().filter { CloudSync.isSettingKey($0.key) })
        // Kept on this phone only, but told by the athlete all the same.
        let workoutAnswers = json(HealthWorkoutInbox.answers) ?? [String: Any]()
        let card = EmergencyCard.load()
        let emergencyCard = card.isEmpty ? [String: Any]() : json(card) ?? [String: Any]()
        let birthDate = athlete.birthDate.formatted(.iso8601.year().month().day())
        return [
            "exportedAt": iso.string(from: now), "sport": athlete.activeSport?.sportSlug ?? "", "birthDate": birthDate,
            "firstName": athlete.displayName ?? "", "equipment": athlete.equipmentAvailable.sorted(),
            "sports": sports, "checkIns": checkIns, "sessions": sessions, "games": games, "skillPlans": skillPlans,
            "decisions": decisions, "painReports": pain, "told": told,
            "workoutAnswers": workoutAnswers, "emergencyCard": emergencyCard,
            "trackingDevices": defaults.stringArray(forKey: "setup.trackingDevices") ?? [String](),
        ]
    }

    private static func json(_ value: some Encodable) -> Any? {
        (try? JSONEncoder().encode(value)).flatMap { try? JSONSerialization.jsonObject(with: $0) }
    }

    private static func compact(_ row: [String: Any?]) -> [String: Any] { row.compactMapValues { $0 } }

    private static func row(_ checkIn: CheckIn, _ iso: ISO8601DateFormatter) -> [String: Any] {
        compact(["date": iso.string(from: checkIn.date), "sleep": checkIn.sleepQuality, "sleepHours": checkIn.sleepHours,
                 "soreness": checkIn.soreness, "sorenessAreas": checkIn.sorenessAreas, "energy": checkIn.energy, "stress": checkIn.stress,
                 "readiness": checkIn.readinessBand?.rawValue])
    }

    private static func row(_ session: Session, _ iso: ISO8601DateFormatter) -> [String: Any] {
        let source: String
        if HealthWorkoutInbox.isTold(session) {
            source = "told"
        } else if HealthWorkoutInbox.isImported(session) {
            source = "health"
        } else {
            source = session.source.rawValue.lowercased()
        }
        let sets: [[String: Any]] = session.sets.sorted { $0.itemSlug == $1.itemSlug ? $0.setIndex < $1.setIndex : $0.itemSlug < $1.itemSlug }.map(row)
        return compact(["startedAt": iso.string(from: session.startedAt), "endedAt": session.endedAt.map { iso.string(from: $0) },
                        "minutes": session.minutes, "rpe": session.sessionRPE, "note": session.notes, "from": source, "sets": sets])
    }

    private static func row(_ set: SetLog) -> [String: Any] {
        compact(["item": set.itemSlug, "setIndex": set.setIndex, "reps": set.reps, "weightKg": set.weightKg, "seconds": set.seconds,
                 "distanceM": set.distanceM, "contacts": set.contacts, "side": set.side])
    }
}
