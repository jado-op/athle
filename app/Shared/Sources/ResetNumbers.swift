import Foundation

/// "Start Campus over" and "Delete twin" stay done (#24): the server keeps a number per account for each of the two documents, a reset
/// raises it, and a copy from before is refused. The phone names the number its copy belongs to. Phone only, gone with a log out.
/// A server that sends no numbers is treated as before.
enum ResetNumbers {
    private static let key = "cloud.resetNumbers"

    static func all(_ defaults: UserDefaults = .standard) -> [String: Int] { defaults.dictionary(forKey: key) as? [String: Int] ?? [:] }

    /// nil: the server never told this phone one.
    static func own(_ document: String, _ defaults: UserDefaults = .standard) -> Int? { all(defaults)[document] }

    static func adopt(_ number: Int, _ document: String, _ defaults: UserDefaults = .standard) {
        var numbers = all(defaults)
        numbers[document] = number
        defaults.set(numbers, forKey: key)
    }

    /// A reset made here: counted at once, so nothing made from now on belongs to the old number. Sending it again changes nothing.
    static func raise(_ document: String, _ defaults: UserDefaults = .standard) {
        if let own = own(document, defaults) { adopt(own + 1, document, defaults) }
    }
}
