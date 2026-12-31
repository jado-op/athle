import Foundation

/// "Change today" (#40, canon 3.1, home-final 2.7): the rows and the few rules behind them. Foundation only (harness:
/// `ChangeTodayTests`); `ChangeTodaySheet` shows it and writes into the stores that exist.
public enum ChangeToday {
    public enum Row: String, Sendable, CaseIterable, Identifiable {
        case backToNormal, cantTrain, lessTime, noGym, practiceOrGame, trained, sick, away, somethingElse, anotherDay
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .backToNormal: "Back to normal"
            case .cantTrain: "Can't train today"
            case .lessTime: "Less time today"
            case .noGym: "No gym today"
            case .practiceOrGame: "Practice or game is different"
            case .trained: "I already trained"
            case .sick: "I'm sick"
            case .away: "Travel or holiday"
            case .somethingElse: "Something else"
            case .anotherDay: "Another day"
            }
        }
    }

    /// The lengths offered on a workout's own page. "20 min" waits for a clean simulation there (canon 3.1); "Less time
    /// today" opens the live page (`DayChangeView`), which shows the workout before anything is saved.
    public static let twentyMinutesReady = false
    public static var lengths: [Int] { twentyMinutesReady ? [20, 30] : [30] }

    /// The rows that make sense now. Paused: none, only the head injury page. `held`: nothing may lead into training
    /// (`DayFacts.isHeld`), so nothing that changes a workout is offered either. `over`: today's workout is done or under way,
    /// and neither less time nor another place can change it.
    public static func rows(status: DayFacts.Status, ill: Bool = false, cantTrain: Bool = false, workoutPending: Bool = true, held: Bool = false, over: Bool = false) -> [Row] {
        switch status {
        case .paused: return []
        case .sick: return [.backToNormal, .practiceOrGame, .somethingElse, .anotherDay]
        case .travel, .holiday: return [.backToNormal, .practiceOrGame, .trained, .sick, .somethingElse, .anotherDay]
        case .normal:
            // "Yes" to sick in the check-in is the same day, whatever the status says.
            if ill { return [.backToNormal, .practiceOrGame, .somethingElse, .anotherDay] }
            return Row.allCases.filter { row in
                switch row {
                case .backToNormal: cantTrain
                case .cantTrain: !cantTrain
                case .lessTime: !cantTrain && workoutPending && !held && !over
                case .noGym: !cantTrain && !held && !over
                default: true
                }
            }
        }
    }

    public struct Length: Sendable, Equatable {
        public let title: String
        /// nil: until changed.
        public let days: Int?
    }

    public static let sickLengths = [Length(title: "Just today", days: 1), Length(title: "3 days", days: 3),
                                     Length(title: "A week", days: 7), Length(title: "Until I change it", days: nil)]

    /// Where the workout went: the first day of the new week that has one and had none before.
    public static func moved(before: [Date], after: [(date: Date, title: String)], today: Date, calendar: Calendar = .current) -> (date: Date, title: String)? {
        let had = Set(before.map { calendar.startOfDay(for: $0) })
        let start = calendar.startOfDay(for: today)
        return after.filter { calendar.startOfDay(for: $0.date) > start && !had.contains(calendar.startOfDay(for: $0.date)) }
            .min { $0.date < $1.date }
    }
}
