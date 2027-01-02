import Foundation

/// The copies of each document this phone last shared with the server: what a change on two phones is compared with
/// (`ThreeWayMerge`). Phone only (`cloud.` is never backed up), gone with a log out. Two per document: the last settled one and
/// the last one sent, for when its answer was lost.
enum SyncBase {
    private static let prefix = "cloud.base."

    static func remember(_ key: String, _ json: Data, _ defaults: UserDefaults = .standard) {
        // Only this one: an older copy could hold what was deleted since.
        defaults.set([json], forKey: prefix + key)
    }

    /// On its way: kept beside the settled one, which still counts until the answer comes.
    static func noteSent(_ key: String, _ json: Data, _ defaults: UserDefaults = .standard) {
        let copies = defaults.array(forKey: prefix + key) as? [Data] ?? []
        guard let settled = copies.first else { return defaults.set([json], forKey: prefix + key) }
        if settled != json { defaults.set([settled, json], forKey: prefix + key) }
    }

    /// The copy with this digest, or nil: then nothing can be compared and the newer copy counts as before.
    static func copy(_ key: String, digest: String, _ defaults: UserDefaults = .standard) -> Data? {
        (defaults.array(forKey: prefix + key) as? [Data])?.first { CloudSync.digest($0) == digest }
    }

    static func forget(_ key: String, _ defaults: UserDefaults = .standard) { defaults.removeObject(forKey: prefix + key) }
}
