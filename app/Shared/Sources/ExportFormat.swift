import Foundation

/// Turns what the app keeps in its settings into JSON a person can read (B186). Stored lists and results are JSON
/// packed as data; here they are unpacked. Foundation only, so the harness tests it.
enum ExportFormat {
    /// Keys of this phone or this app, not of the athlete's data.
    static func isInternal(_ key: String) -> Bool {
        BackupDictionaries.isPack(key) || key.hasPrefix("tip.") || key == "safety.watchCheckIns"
    }

    /// `{ "progress": { "practiceLogs": [...] } }`: grouped by the part before the first dot.
    static func grouped(_ values: [String: Any]) -> [String: Any] {
        var out: [String: [String: Any]] = [:]
        for (key, value) in values where !isInternal(key) {
            guard var readable = readable(value) else { continue }
            // A private calendar link opens the calendar for anyone who has it, and this file is made to be passed on.
            if key == "calendar.feeds", let feeds = readable as? [[String: Any]] {
                readable = feeds.map { $0.filter { $0.key != "url" } }
            }
            let parts = key.split(separator: ".", maxSplits: 1).map(String.init)
            let (group, name) = parts.count == 2 ? (parts[0], parts[1]) : ("app", key)
            out[group, default: [:]][name] = readable
        }
        return out
    }

    /// Nil for something that isn't readable data.
    static func readable(_ value: Any) -> Any? {
        switch value {
        case let data as Data:
            return try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        case let date as Date:
            return ISO8601DateFormatter().string(from: date)
        case let list as [Any]:
            return list.compactMap(readable)
        case let dictionary as [String: Any]:
            return dictionary.compactMapValues(readable)
        default:
            return JSONSerialization.isValidJSONObject([value]) ? value : nil
        }
    }

    static func fileName(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "ATHLE-export-%04d-%02d-%02d.json", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}
