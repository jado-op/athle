import Foundation

/// Today's body on the Watch (V10's scores, worked out on the phone by `BodyScoresStore`).
public struct WatchBody: Codable, Sendable, Equatable {
    public struct Reading: Codable, Sendable, Equatable, Hashable {
        public var name: String
        public var value: String
        public init(name: String, value: String) { self.name = name; self.value = value }
    }
    public struct Muscle: Codable, Sendable, Equatable, Hashable {
        public var label: String
        /// 1 = ready … 4 = most tired.
        public var score: Int
        public var word: String
        public init(label: String, score: Int, word: String) { self.label = label; self.score = score; self.word = word }
    }
    public var recoveryPercent: Int?
    public var recoveryWord: String?
    public var recoveryParts: [Reading]
    public var strain: Double
    public var strainWord: String
    public var strainMinutes: Int
    public var sleepLast: Double?
    public var sleepUsual: Double?
    public var muscles: [Muscle]

    public init(recoveryPercent: Int?, recoveryWord: String?, recoveryParts: [Reading], strain: Double, strainWord: String,
                strainMinutes: Int, sleepLast: Double?, sleepUsual: Double?, muscles: [Muscle]) {
        self.recoveryPercent = recoveryPercent
        self.recoveryWord = recoveryWord
        self.recoveryParts = recoveryParts
        self.strain = strain
        self.strainWord = strainWord
        self.strainMinutes = strainMinutes
        self.sleepLast = sleepLast
        self.sleepUsual = sleepUsual
        self.muscles = muscles
    }
}

extension WatchBody {
    /// Only what the phone's own pages show (H4): no Recovery while training is paused or the athlete is sick (`recovery`
    /// is `BodyToday.shownRecovery`), no muscle nothing is known about, and minutes instead of a load word nobody rated.
    public static func shown(recovery: BodyScores.Recovery?, strain: BodyScores.Strain, sleepLast: Double?, sleepUsual: Double?,
                             muscles: [BodyScores.Muscle]) -> WatchBody {
        WatchBody(
            recoveryPercent: recovery?.percent, recoveryWord: recovery?.band.word,
            recoveryParts: (recovery?.parts ?? []).map { Reading(name: $0.name, value: $0.value) },
            // Mostly unrated minutes: the phone shows no number for them, so the Watch's dots stay empty too.
            strain: strain.mostlyUnrated ? 0 : strain.value, strainWord: strain.shown ?? strain.word, strainMinutes: strain.minutes,
            sleepLast: sleepLast, sleepUsual: sleepUsual,
            muscles: muscles.filter(\.known).map { Muscle(label: $0.label, score: $0.score, word: $0.word) }
        )
    }
}
