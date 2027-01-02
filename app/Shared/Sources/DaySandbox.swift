import Foundation

/// "Try it before you decide" (Project 1): the day's own answers can be changed on a copy. While a sandbox is open, the
/// stores that hold them (`DayChoiceStore`, `PracticeOverride`, `BusyDays`, `NoGymDays`, `AthleteContextStore`,
/// `OptionalSessionStore`) read and write the copy, so the real planner answers "what would change?" with the real code.
/// Nothing on the phone changes: closing the sandbox forgets the copy.
public enum DaySandbox {
    /// Wrapped because `UserDefaults` isn't `Sendable` everywhere; a sandbox never leaves the call that opened it.
    struct Box: @unchecked Sendable {
        let store: SandboxDefaults
        /// Different for every copy: what is kept for the day's own answers is never mixed up with a copy's.
        let number: Int
    }
    private static let lock = NSLock()
    private nonisolated(unsafe) static var opened = 0
    private static func nextNumber() -> Int {
        lock.lock()
        defer { lock.unlock() }
        opened += 1
        return opened
    }
    @TaskLocal static var current: Box?

    /// A plan is being tried out: nothing may be saved or sent from here.
    public static var isOpen: Bool { current != nil }

    /// The number kept plans are found by (`AthleteContextStore.revision`): the day's own, or one no other copy ever has.
    static func revision(_ stored: Int) -> Int { current.map { -($0.number * 10_000 + stored % 10_000) } ?? stored }

    /// Runs `work` on a copy of the day's answers.
    public static func run<T>(_ work: () throws -> T) rethrows -> T {
        try $current.withValue(Box(store: SandboxDefaults(suiteName: nil)!, number: nextNumber()), operation: work)
    }
}

extension UserDefaults {
    /// Where the day's answers live: the phone's own store, or the copy while a change is only being tried out.
    public static var day: UserDefaults { DaySandbox.current?.store ?? .standard }
}

/// Reads fall through to the phone's store until a key is written here; writes stay in memory.
final class SandboxDefaults: UserDefaults {
    private var written: [String: Any?] = [:]

    override func object(forKey key: String) -> Any? {
        if let mine = written[key] { return mine }
        return UserDefaults.standard.object(forKey: key)
    }
    override func set(_ value: Any?, forKey key: String) { written.updateValue(value, forKey: key) }
    override func removeObject(forKey key: String) { written.updateValue(nil, forKey: key) }
    override func set(_ value: Int, forKey key: String) { set(value as Any, forKey: key) }
    override func set(_ value: Bool, forKey key: String) { set(value as Any, forKey: key) }
    override func set(_ value: Double, forKey key: String) { set(value as Any, forKey: key) }
    override func string(forKey key: String) -> String? { object(forKey: key) as? String }
    override func array(forKey key: String) -> [Any]? { object(forKey: key) as? [Any] }
    override func stringArray(forKey key: String) -> [String]? { object(forKey: key) as? [String] }
    override func dictionary(forKey key: String) -> [String: Any]? { object(forKey: key) as? [String: Any] }
    override func data(forKey key: String) -> Data? { object(forKey: key) as? Data }
    override func integer(forKey key: String) -> Int { (object(forKey: key) as? NSNumber)?.intValue ?? object(forKey: key) as? Int ?? 0 }
    override func double(forKey key: String) -> Double { (object(forKey: key) as? NSNumber)?.doubleValue ?? object(forKey: key) as? Double ?? 0 }
    override func bool(forKey key: String) -> Bool { (object(forKey: key) as? NSNumber)?.boolValue ?? object(forKey: key) as? Bool ?? false }
}
