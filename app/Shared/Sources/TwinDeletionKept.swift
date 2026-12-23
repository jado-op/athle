import Foundation

/// "Delete twin" made offline, then "Log out anyway": the server hasn't heard of it, so without this the deleted twin
/// came back at the next sign-in. Log out keeps one date and the account it belongs to, nothing the athlete wrote;
/// Delete account drops it.
struct TwinDeletionKept: Codable, Equatable {
    static let key = "cloud.twinDeletionKept"

    var account: String
    var deletedAt: Date

    static func load(_ defaults: UserDefaults = .standard) -> TwinDeletionKept? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(TwinDeletionKept.self, from: $0) }
    }

    func save(_ defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }

    /// What a log out has to remember: a deletion of the account signed in now that still waits, else the one already
    /// kept for an earlier account on this phone.
    static func forLogOut(account: String?, waitingSince: Date?, kept: TwinDeletionKept?) -> TwinDeletionKept? {
        guard let account, let waitingSince else { return kept }
        return TwinDeletionKept(account: account, deletedAt: waitingSince)
    }

    /// The date to delete from, once the same account is signed in again.
    static func due(account: String, kept: TwinDeletionKept?) -> Date? {
        kept?.account == account ? kept?.deletedAt : nil
    }
}
