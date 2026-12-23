import Foundation

/// Who to show pain to, in words that fit the country and the age (F294). "Athletic trainer" is a US job; elsewhere a
/// 13-year-old thinks of a gym trainer, who is the wrong person. Under 16 a parent comes first. When to get checked, and
/// how urgent it is, is the same for everyone. Whole sentences, one per case. Foundation only (harness).
public struct SafetyHelper: Sendable, Equatable {
    /// The phone's region is the US: schools there have athletic trainers.
    public var athleticTrainer: Bool
    public var underSixteen: Bool

    /// Unknown region or age: the wording that fits everywhere, for anyone.
    public init(region: String? = nil, age: Int? = nil) {
        athleticTrainer = region == "US"
        underSixteen = age.map { $0 < 16 } ?? false
    }

    private var tellAParent: String {
        athleticTrainer ? tr("Tell a parent and show it to an athletic trainer or doctor.") : tr("Tell a parent and show it to a physio or doctor.")
    }

    /// The same place hurt again.
    public var painCameBack: String {
        if underSixteen { return tellAParent }
        return athleticTrainer ? tr("Pain that comes back is worth showing to an athletic trainer or doctor.")
            : tr("Pain that comes back is worth showing to a physio or doctor.")
    }

    /// It never really stopped.
    public var painLasts: String {
        if underSixteen { return tellAParent }
        return athleticTrainer ? tr("Pain that lasts is worth showing to an athletic trainer or doctor.")
            : tr("Pain that lasts is worth showing to a physio or doctor.")
    }

    /// Flat for days, and the body signs agree.
    public var flatDays: String {
        switch (underSixteen, athleticTrainer) {
        case (true, true): tr("If it keeps going, tell a parent and talk to your athletic trainer or a doctor.")
        case (true, false): tr("If it keeps going, tell a parent and talk to a doctor.")
        case (false, true): tr("If it keeps going, talk to your athletic trainer or a doctor.")
        case (false, false): tr("If it keeps going, talk to a doctor.")
        }
    }
}
