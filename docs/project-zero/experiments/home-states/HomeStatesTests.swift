import XCTest
@testable import Engine
/// Prints what the redesign's one card (branch claude/ux-fixes, NowCard.swift) says in every state the brief names. Synthetic days.
final class HomeStatesTests: XCTestCase {
    func f(_ minute: Int, _ checked: Bool = true, _ change: (inout DayFacts) -> Void = { _ in }) -> DayFacts {
        var f = DayFacts(minute: minute)
        f.words = SportLanguage(event: "game", verb: "play", past: "played", result: .score, team: true)
        f.checkedIn = checked
        change(&f); return f
    }
    func testPrint() {
        let lower = DayFacts.Workout(title: "Lower body", minutes: 45)
        func w(_ t: String, _ m: Int, _ r: [PlanReason], kit: Bool = true) -> DayFacts.Workout { .init(title: t, minutes: m, reasons: r, noEquipment: !kit) }
        let h = 60
        let days: [(String, DayFacts)] = [
            ("new athlete", f(17*h, false) { $0.isFirstDay = true; $0.workout = w("Full body", 25, [.beginner], kit: false) }),
            ("before check-in", f(7*h, false) { $0.workout = lower }),
            ("before check-in, usual known", f(7*h, false) { $0.workout = lower; $0.usualDayKnown = true }),
            ("after check-in, slept short", f(7*h+10) { $0.workout = w("Lower body", 30, [.twinShortSleep]) }),
            ("after check-in, nothing changed", f(7*h+10) { $0.workout = lower }),
            ("school day, exams", f(7*h+10) { $0.workout = w("Full body", 25, [.examOrLongDay]) }),
            ("practice day, workout after", f(8*h) { $0.practice = .init(start: 16*h); $0.workout = w("Upper body", 25, [.practiceToday]) }),
            ("practice day, no workout", f(8*h) { $0.practice = .init(start: 16*h) }),
            ("after practice", f(18*h) { $0.practice = .init(start: 16*h); $0.workout = w("Upper body", 25, []) }),
            ("gym day", f(15*h) { $0.workout = lower }),
            ("competition day, morning", f(8*h) { $0.games = [.init(id: "a", start: 15*h)] }),
            ("competition day, hour before", f(14*h+15) { $0.games = [.init(id: "a", start: 15*h)] }),
            ("second game same day", f(12*h+10) { $0.games = [.init(id: "a", start: 9*h), .init(id: "b", start: 13*h)] }),
            ("day before competition", f(15*h) { $0.workout = w("Primer", 20, [.gameTomorrow]) }),
            ("travel", f(10*h) { $0.status = .travel; $0.workout = w("Full body", 20, [.travelling], kit: false) }),
            ("rest day", f(10*h) { $0.easyMinutes = 12 }),
            ("limited time", f(16*h) { $0.workout = w("Full body", 20, [.availableTimeToday]) }),
            ("no equipment", f(16*h) { $0.workout = w("Full body", 30, [.limitedEquipment], kit: false) }),
            ("interrupted workout", f(18*h) { $0.open = .init(title: "Lower body", done: 3, total: 7); $0.workout = lower }),
            ("completed workout, afternoon", f(16*h) { $0.workoutDone = true; $0.somethingHappened = true }),
            ("evening reflection", f(20*h) { $0.workoutDone = true; $0.somethingHappened = true }),
            ("no check-in, no watch, noon", f(12*h, false) { $0.checkInSkipped = true; $0.workout = lower }),
            ("conflict: watch says short sleep, athlete says good", f(8*h) { $0.workout = lower }),
            ("conflict: practice in calendar, athlete said no practice", f(8*h) { $0.workout = lower }),
            ("open pain", f(8*h) { $0.pain = .init(open: [.knee]); $0.workout = w("Upper body", 30, [.painReported]) }),
            ("a lot of pain", f(8*h) { $0.pain = .init(today: [.knee], level: .lot); $0.workout = lower }),
            ("chest", f(8*h) { $0.pain = .init(today: [.chest], level: .little); $0.workout = lower }),
            ("head injury", f(8*h) { $0.status = .paused; $0.workout = lower }),
            ("head injury on game day", f(14*h+15) { $0.status = .paused; $0.games = [.init(id: "a", start: 15*h)] }),
            ("sick", f(8*h) { $0.status = .sick }),
            ("sprint cancelled, no fact", f(8*h) { $0.workout = w("Lower body", 40, [.weeklyHeavyLegs]) }),
        ]
        for (name, d) in days {
            let c = NowCard.decide(d)
            print("ROW|\(name)|\(c.state.rawValue)|\(c.title)|\(c.line)|\(c.buttons.map(\.label).joined(separator: " / "))|\(c.link?.label ?? "-")")
        }
        print("ROW|after check-in line, shorter||\(NowCard.afterCheckIn(minutesBefore: 45, minutesNow: 30, reason: NowCard.reasonLine(w("a", 30, [.twinShortSleep]), words: days[0].1.words)) ?? "")|||")
        print("ROW|after check-in line, same||\(NowCard.afterCheckIn(minutesBefore: 45, minutesNow: 45, reason: nil) ?? "")|||")
        // Which engine reasons have a sentence on the card, and which say nothing.
        let silent = PlanReason.allCases.filter { NowCard.reasonLine(w("a", 30, [$0]), words: days[0].1.words) == nil }
        print("SILENT \(silent.count) of \(PlanReason.allCases.count): \(silent.map(\.rawValue).joined(separator: ", "))")
    }
}
