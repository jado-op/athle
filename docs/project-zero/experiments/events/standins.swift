import Foundation

// Stand-ins for what Linux doesn't have, so that the app's own CalendarSync, Competition and CloudSync lines can run here.
// The database is a list, the fingerprint is another one (equal text gives equal ids, different text different ids).

public final class Athlete {
    public var competitions: [Competition] = []
    public var sports: [AthleteSport] = []
    var activeSport: AthleteSport? { sports.first(where: \.isPrimary) ?? sports.min { $0.sportSlug < $1.sportSlug } }
    init(_ sports: [String]) { self.sports = sports.enumerated().map { AthleteSport($1, primary: $0 == 0) } }
}
public final class AthleteSport {
    var sportSlug: String, isPrimary: Bool
    init(_ slug: String, primary: Bool) { sportSlug = slug; isPrimary = primary }
}
final class ModelContext {
    let athlete: Athlete
    init(_ a: Athlete) { athlete = a }
    func insert(_ c: Competition) { athlete.competitions.append(c) }
    func delete(_ c: Competition) { athlete.competitions.removeAll { $0 === c } }
    func save() throws {}
}
enum SHA256 {
    static func hash(data: Data) -> [UInt8] {
        (0..<2).flatMap { round -> [UInt8] in
            var h: UInt64 = 0xcbf29ce484222325 &+ UInt64(round) &* 0x9e3779b97f4a7c15
            for b in data { h ^= UInt64(b); h = h &* 0x100000001b3 }
            return withUnsafeBytes(of: h.bigEndian, Array.init)
        }
    }
}
enum DayChoiceStore { static func gameRemoved(on: Date, calendar: Calendar) {} }
