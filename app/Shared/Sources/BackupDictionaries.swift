import Foundation

/// Values a backup group keeps as dictionaries (practice kinds by weekday, push-ups counted from the Watch, answers
/// taken over from the usual). `CloudSync.SettingValue` has no case for them and an older app can't read a new one, so
/// they were never backed up: a new phone lost them, and counted the Watch's push-ups a second time. They travel
/// together as one ordinary data value under a key of their own; an older app stores that value and ignores it.
enum BackupDictionaries {
    static func key(group: String) -> String { group + ".backupDictionaries" }

    static func isPack(_ key: String) -> Bool { key.hasSuffix(".backupDictionaries") }

    /// Every dictionary among a group's stored values, always written the same way (the backup compares hashes).
    static func pack(_ values: [String: Any]) -> Data? {
        let found = values.filter { !isPack($0.key) }.compactMapValues { $0 as? [String: Any] }
            .filter { !$0.value.isEmpty && JSONSerialization.isValidJSONObject($0.value) }
        guard !found.isEmpty else { return nil }
        return try? JSONSerialization.data(withJSONObject: found, options: [.sortedKeys])
    }

    static func unpack(_ data: Data) -> [String: [String: Any]] {
        (try? JSONSerialization.jsonObject(with: data)) as? [String: [String: Any]] ?? [:]
    }
}
