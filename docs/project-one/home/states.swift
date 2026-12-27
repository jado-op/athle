// Home in twelve situations and the end of the first setup, from Jacob's own code: `DayFacts` → `NowCard` → `HomeList` and
// `FirstWorkoutPage` decide every word on the pages, the app's planner makes every workout. Appended to the simulator's helpers
// (`run.sh`). The athlete, their sleep and their week are made up.
struct Tap: Codable { var label: String; var action: String }
struct Row: Codable { var title: String; var value: String?; var done: Bool }
struct Work: Codable { var title: String; var minutes: Int; var items: [[String]]; var why: [[String]] }
struct Home: Codable {
    var id: String, name: String, time: String, tone: String, state: String
    var title: String, line: String, buttons: [Tap], link: Tap?
    var pain: String?, chip: String?, changed: String?, body: String?, rows: [Row], next: [[String]], work: Work?
    /// The same day before the change (what Undo brings back). At most one.
    var undone: [Home]
}

func work(_ p: PlanOut) -> Work? {
    guard let title = p.title, let minutes = p.minutes, !p.items.isEmpty else { return nil }
    return Work(title: title, minutes: minutes, items: p.items.map { [$0.name, $0.dose] }, why: p.explanation.map { [$0.question, $0.answer] })
}
func maya(_ change: (inout Scenario) -> Void = { _ in }) -> Scenario {
    var s = Scenario(sport: "basketball")
    s.age = 17; s.experience = "experienced"; s.phase = "PRE_SEASON"; s.goals = ["strength"]; s.plannedGymDay = true
    s.lowerDaysAgo = 5; s.upperDaysAgo = 3; s.coreDaysAgo = 2; s.daysToNextGame = 4; s.daysSinceLastGame = 3; s.gymLength = 60
    s.finishedWorkouts = 24; s.seed = "home"
    change(&s)
    return s
}
/// No gym at home on a normal day is the kit; "no gym today" is something the athlete said.
func told(_ s: Scenario) -> PlanOut {
    noGymToday = s.equipment == "bodyweight" && (s.finishedWorkouts ?? 0) > 0 && s.travelling != true
    defer { noGymToday = false }
    return plan(s)
}

let words = SportLanguage.of("basketball")
func home(_ id: String, _ name: String, at minute: Int, _ s: Scenario? = nil, undone: Home? = nil, changed: String? = nil, chip: String? = nil,
          next: [[String]] = [["Tomorrow", "Practice"], ["Next game", "Thu"]], extras change: (inout HomeExtras) -> Void = { _ in },
          _ facts: (inout DayFacts) -> Void) -> Home {
    var f = DayFacts(minute: minute)
    f.words = words; f.checkedIn = true; f.sleepHours = 7.67; f.recovery = .good; f.easyMinutes = 10
    f.tomorrow = .init(date: fixedDate.addingTimeInterval(86400), title: "Practice", isTomorrow: true, isWorkout: false)
    let p = s.map(told)
    if let p, let w = work(p) {
        f.workout = .init(title: w.title, minutes: w.minutes, reasons: p.decision.reasons, noEquipment: s?.equipment == "bodyweight", travel: s?.travelling ?? false)
    }
    facts(&f)
    var extras = HomeExtras(); extras.daysHere = 40
    change(&extras)
    let card = NowCard.decide(f), list = HomeList.make(f, card: card, extras: extras)
    return Home(id: id, name: name, time: NowCard.time(minute), tone: card.tone.rawValue, state: card.state.rawValue, title: card.title, line: card.line,
                buttons: card.buttons.map { Tap(label: $0.label, action: $0.action.rawValue) }, link: card.link.map { Tap(label: $0.label, action: $0.action.rawValue) },
                pain: f.painLine, chip: chip, changed: changed, body: f.bodyLine,
                rows: list.rows(open: false).map { Row(title: AppLanguage.t($0.title), value: $0.value, done: $0.done) }, next: next,
                work: f.workout == nil ? nil : p.flatMap(work), undone: undone.map { [$0] } ?? [])
}

let first = maya { $0.finishedWorkouts = 0; $0.seasonUnknown = true; $0.rightHere = true; $0.equipment = "bodyweight"; $0.lowerDaysAgo = nil; $0.upperDaysAgo = nil
    $0.coreDaysAgo = nil; $0.daysToNextGame = nil; $0.daysSinceLastGame = nil; $0.experience = "beginner"; $0.gymLength = 30 }
let practice = maya { $0.practice = "normal"; $0.plannedGymDay = false }
let ordinary = home("ordinary", "An ordinary training day", at: 15 * 60, maya()) { _ in }
let withPractice = home("practice", "Practice today", at: 15 * 60 + 20, practice) { $0.practice = .init(start: 18 * 60, end: 19 * 60 + 30) }
let states: [Home] = [
    home("first", "First morning", at: 8 * 60 + 10, first, next: [["Tomorrow", "Practice"], ["Next game", "Add"]], extras: { $0.daysHere = 0 }) {
        $0.isFirstDay = true; $0.checkedIn = false; $0.sleepHours = nil; $0.recovery = nil },
    ordinary,
    home("cancelled", "Practice was cancelled", at: 15 * 60 + 20, maya(), undone: withPractice, changed: "Practice is off") { _ in },
    home("tomorrow", "Game tomorrow", at: 15 * 60, maya { $0.daysToNextGame = 1; $0.plannedGymDay = false }, next: [["Tomorrow", "Game, 6:00 PM"]]) {
        $0.tomorrow = .init(date: fixedDate.addingTimeInterval(86400), title: "Game", isTomorrow: true, isWorkout: false) },
    home("time", "Only 20 minutes", at: 16 * 60, maya { $0.availableMinutes = 20; $0.gymLength = 30 }, undone: ordinary, changed: "20 minutes") { _ in },
    home("equipment", "No equipment", at: 16 * 60, maya { $0.equipment = "bodyweight" }, undone: ordinary, changed: "No gym") { _ in },
    home("open", "Workout in progress", at: 16 * 60 + 25, maya()) { f in
        f.open = .init(title: f.workout?.title ?? "", done: 3, total: work(told(maya()))?.items.count ?? 0) },
    home("done", "Workout done", at: 16 * 60 + 50, maya(), extras: { x in
        let w = work(told(maya())); x.finished = [.init(id: "1", title: w?.title ?? "", minutes: w?.minutes)] }) { $0.workoutDone = true; $0.somethingHappened = true },
    home("rest", "Rest day", at: 10 * 60) { _ in },
    home("travel", "Travel day", at: 11 * 60, maya { $0.travelling = true; $0.equipment = "bodyweight"; $0.plannedGymDay = false }, chip: "Travel") { $0.status = .travel },
    home("nowatch", "No watch, nothing measured", at: 15 * 60, maya()) { $0.sleepHours = nil; $0.sleepBand = nil; $0.recovery = nil; $0.checkedIn = false; $0.checkInSkipped = true },
    home("knee", "The knee still hurts", at: 15 * 60, maya { $0.painAreas = ["knee"] }) { $0.pain.open = [.knee] },
]

// The end of the first setup: every answer that changes the first workout.
struct Start: Codable { var title: String, line: String, card: String?, button: String, link: String?, other: String?, work: Work?, otherWork: Work? }
var starts: [String: Start] = [:]
for (experience, age) in [("beginner", 15), ("intermediate", 15), ("experienced", 17)] { for place in SetupPlace.allCases { for today in ["free", "practice", "game", "tomorrow"] {
    let kit = place == .gym ? "fullGym" : place == .home ? "home" : "bodyweight"
    let here = StarterRules.startsRightHere(finishedWorkouts: 0, experience: TrainingExperience(rawValue: experience)!, daysSinceJoining: 0, daysToNextGame: today == "tomorrow" ? 1 : nil)
    func day(_ rightHere: Bool, _ mode: String? = nil) -> PlanOut {
        var s = Scenario(sport: "basketball")
        s.age = age; s.experience = experience; s.finishedWorkouts = 0; s.seasonUnknown = true; s.rightHere = rightHere
        s.equipment = rightHere ? "bodyweight" : kit; s.gymLength = 30; s.seed = "first"
        s.practice = today == "practice" ? "normal" : nil; s.gameToday = today == "game"; s.daysToNextGame = today == "tomorrow" ? 1 : today == "game" ? 0 : nil
        s.plannedGymDay = today == "free"; s.requested = mode
        return plan(s)
    }
    func training(_ p: PlanOut) -> Work? { [.mobility, .recovery, .rest, .primer].contains(p.decision.sessionType) ? nil : work(p) }
    let pick = training(day(here)), other = today == "free" ? training(day(!here)) : nil, easy = work(day(false, "mobility"))
    var f = FirstWorkoutPage.Facts(hour: 16, experience: TrainingExperience(rawValue: experience)!, place: place)
    f.gameToday = today == "game"; f.gameTomorrow = today == "tomorrow"; f.practiceToday = today == "practice"
    f.workout = pick.map { .init(title: $0.title, minutes: $0.minutes, rightHere: here) }
    f.otherMinutes = other.flatMap { $0.minutes == pick?.minutes ? nil : $0.minutes }
    f.easyMinutes = easy?.minutes; f.next = ("Thursday", "Full body")
    let page = FirstWorkoutPage.decide(f)
    starts["\(experience)-\(place.rawValue)-\(today)"] = Start(title: page.title, line: page.line, card: page.card, button: page.button, link: page.link,
        other: page.otherRow, work: page.action == .easy ? easy : page.action == .start ? pick : nil, otherWork: other)
} } }
struct All: Codable { var home: [Home]; var starts: [String: Start]; var sports: [[String]] }
let sports = SetupSports.tiles(region: "US").map { [$0, allSportsBySlug[$0]?.name ?? $0] }
let encoder = JSONEncoder(); encoder.outputFormatting = .sortedKeys
print(String(data: try! encoder.encode(All(home: states, starts: starts, sports: sports)), encoding: .utf8)!)
