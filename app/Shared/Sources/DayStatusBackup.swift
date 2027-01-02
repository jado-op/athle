import Foundation

/// The kind of day in the backup: sealed with the other private notes (`safety.`).
/// Builds before 2027-01-02 wrote it into the general settings document; this takes it over from there without losing a
/// pause after a head injury. Foundation only.
enum DayStatusBackup {
    static let group = "safety"
    static let documentKey = "settings.safety"
    private static let key = "dayStatus.v1"
    /// "This copy knows about the day status": without it, a missing status would read as "cleared".
    /// Outside `safety.`, which earlier builds carry on without knowing it: their copy must not claim to know.
    static let marker = "dayStatus.here"
    /// Phone only: what the sealed copy says was compared with what this phone had from an earlier build.
    private static let comparedKey = "cloud.dayStatusCompared"

    /// Whether this phone has one, or ever had one since it is kept here.
    static func isHere(_ defaults: UserDefaults = .standard) -> Bool {
        if defaults.bool(forKey: marker) { return true }
        guard defaults.dictionaryRepresentation().keys.contains(where: CloudSync.isDayStatus) else { return false }
        defaults.set(true, forKey: marker)
        return true
    }

    /// A general settings document that still carries it. A head-injury pause always counts; anything else only on a phone
    /// that knows nothing newer.
    static func adopt(fromOlderCopy settings: [String: CloudSync.SettingValue], _ defaults: UserDefaults = .standard) {
        guard case .data(let data)? = settings[key] else { return }
        guard !isHere(defaults) || (isPause(data) && !(defaults.data(forKey: key).map(isPause) ?? false)) else { return }
        defaults.set(data, forKey: key)
        defaults.set(true, forKey: marker)
    }

    /// Once per phone, before its own copy is compared as the athlete's edit: an earlier build took the sealed document
    /// without its day status, so this phone may not know of a pause that is in there.
    static func takeOver(sealed settings: [String: CloudSync.SettingValue]?, _ defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: comparedKey) else { return }
        defaults.set(true, forKey: comparedKey)
        guard let settings else { return }
        adopt(fromOlderCopy: settings, defaults)
        for (name, value) in settings where CloudSync.isDayStatus(name) && defaults.object(forKey: name) == nil { defaults.set(value.object, forKey: name) }
    }

    private static func isPause(_ data: Data) -> Bool {
        ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any])?["status"] as? String == "concussion"
    }

    /// Whether a document (either one) says something about the day status.
    static func isIn(_ json: Data) -> Bool {
        guard let values = (try? JSONSerialization.jsonObject(with: json)) as? [String: Any] else { return false }
        return values[marker] != nil || values[key] != nil
    }

    /// That document as the build before wrote it: to tell whether the athlete changed anything in it since.
    static func olderCopy(of json: Data, _ defaults: UserDefaults = .standard) -> Data {
        guard let data = defaults.data(forKey: key), var values = try? JSONDecoder().decode([String: CloudSync.SettingValue].self, from: json) else { return json }
        values[key] = .data(data)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(values)) ?? json
    }
}
