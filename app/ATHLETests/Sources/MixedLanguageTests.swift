import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// A German or Japanese athlete never reads a sentence that is half English. Every known text is swapped for a
/// stand-in in wide letters; a plain word that is left was put into the sentence without being translated.
final class MixedLanguageTests: XCTestCase {
    private static func file(_ path: String) -> URL {
        let repo = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        if FileManager.default.fileExists(atPath: repo.appending(path: path).path) { return repo.appending(path: path) }
        let dist = URL(fileURLWithPath: ProcessInfo.processInfo.environment["AOS_CONTENT_DIST"] ?? "/root/fitness/content/dist")
        return dist.deletingLastPathComponent().deletingLastPathComponent().appending(path: path)
    }

    private static let catalogue = CatalogueLoader.load(from: file("content/dist"))
    private static let known: Set<String> = {
        guard let data = try? Data(contentsOf: file("l10n/en.json")),
              let keys = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return [] }
        return Set(keys.keys)
    }()

    /// "Rest today" → "Ｒｅｓｔ ｔｏｄａｙ", placeholders kept.
    private static func wide(_ text: String) -> String {
        String(String.UnicodeScalarView(text.unicodeScalars.map { scalar in
            ("a"..."z").contains(scalar) || ("A"..."Z").contains(scalar) ? Unicode.Scalar(scalar.value + 0xFEE0)! : scalar
        }))
    }

    private static let standIn: @Sendable (String) -> String? = { known.contains($0) ? wide($0) : nil }

    /// Plain words of three letters or more, once the exercises' own names are taken out.
    private func english(in text: String, names: [String]) -> [String] {
        var text = text
        for name in names.sorted(by: { $0.count > $1.count }) {
            text = text.replacingOccurrences(of: name, with: "", options: .caseInsensitive)
        }
        return text.split { !($0.isASCII && $0.isLetter) }.map(String.init).filter { $0.count >= 3 && !["ATHLE", "RPE"].contains($0) }
    }

    private let kits: [Set<String>] = [
        ["dumbbell", "barbell", "rack", "bench", "pull-up-bar", "band", "box", "med-ball", "wall", "cones", "kettlebell", "trap-bar",
         "cable-machine", "lat-pulldown", "foam-roller", "jump-rope", "ball", "partner", "space-run", "space-jump", "space-throw"],
        [],
    ]

    private func days(_ sport: String) -> [TrainingDay] {
        let demands = SportDemandsTable.demands(sport: Self.catalogue.sportsBySlug[sport], position: nil)
        func day(_ change: (inout TrainingDay) -> Void) -> TrainingDay {
            var day = TrainingDay(date: Date(timeIntervalSince1970: 1_790_000_000), phase: .inSeason, age: 16, experience: .intermediate,
                                  demands: demands, goals: [], practice: nil, readiness: .normal, plannedGymDay: true)
            change(&day)
            return day
        }
        var all: [TrainingDay] = []
        for phase in [SeasonPhase.offSeason, .preSeason, .inSeason, .postSeason] {
            all.append(day { $0.phase = phase })
            all.append(day { $0.phase = phase; $0.practice = .hard; $0.practiceConfirmed = true })
            all.append(day { $0.phase = phase; $0.practice = .light })
        }
        all += [
            day { $0.gameToday = true }, day { $0.daysToNextGame = 1 }, day { $0.daysToNextGame = 2 }, day { $0.daysSinceLastGame = 1 },
            day { $0.readiness = .low }, day { $0.readiness = .belowNormal }, day { $0.soreLegs = true }, day { $0.painAreas = [.knee] },
            day { $0.painReturn = [.knee: 2] }, day { $0.painReturn = [.knee: 5, .shoulder: 9] }, day { $0.illnessReturnDay = 1 },
            day { $0.examOrLongDay = true }, day { $0.daysTrainedInARow = 6 }, day { $0.travelling = true },
            day { $0.experience = .beginner; $0.age = 13 }, day { $0.gymComeback = true }, day { $0.daysToKeyEvent = 6 },
            day { $0.plannedGymDay = false }, day { $0.plannedGymDay = false; $0.optionalPaused = true },
            day { $0.strengthAfterPractice = true; $0.practice = .normal }, day { $0.pullBehind = true }, day { $0.phase = .offSeason; $0.pullBehind = true },
            day { $0.practice = .normal; $0.practiceCovers = .dryLand },
        ]
        for twin in TwinSteer.allCases { all.append(day { $0.twin = [twin]; $0.phase = .offSeason }) }
        for choice in DayChoice.allCases {
            all.append(day { $0.said = [choice] })
            all.append(day { $0.said = [choice]; $0.practice = .hard })
            all.append(day { $0.said = [choice]; $0.readiness = .low })
        }
        for minutes in [5, 10, 15, 20, 30, 45, 60, 90] { all.append(day { $0.availableMinutes = minutes }) }
        return all
    }

    /// The week strip, the calendar and tomorrow's line join several pieces: each is said in the athlete's language.
    func testTheWeeksLinesAreOneLanguage() {
        AppLanguage.$probe.withValue(Self.standIn) {
            var facts = TrainingCalendar.Facts(when: .future)
            facts.practiceScheduled = "16:00"
            facts.plannedWorkout = (title: "Upper body", minutes: 25)
            XCTAssertEqual(english(in: TrainingCalendar.line(TrainingCalendar.items(facts)), names: []), [])
            var past = TrainingCalendar.Facts(when: .past)
            past.practiceScheduled = "16:00"
            past.workoutsDone = [(title: "Gym workout", detail: nil, mobility: false)]
            let items = TrainingCalendar.items(past)
            XCTAssertEqual(english(in: TrainingCalendar.line(items) + items.compactMap(\.detail).joined(), names: []), [])
            XCTAssertEqual(english(in: TrainingCalendar.line([]), names: []), [], "a day with nothing")
        }
    }

    /// "Thursday: Legs → Match · match added": the days' titles and the cause are separate words. The weekday comes from the phone.
    func testThePlanChangeLineIsOneLanguage() throws {
        let calendar = Calendar(identifier: .gregorian)
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 9)))
        func day(_ build: (inout TrainingCalendar.Facts) -> Void, minutes: Int? = nil) -> PlannedDay {
            var facts = TrainingCalendar.Facts(when: .future)
            build(&facts)
            let date = calendar.date(byAdding: .day, value: 3, to: calendar.startOfDay(for: now)) ?? now
            return PlannedDay(date: date, items: TrainingCalendar.items(facts), minutes: minutes)
        }
        AppLanguage.$probe.withValue(Self.standIn) {
            let legs = day({ $0.plannedWorkout = ("Legs", 45) }, minutes: 45)
            let off = day { $0.off = "Away" }
            let practice = day({ $0.plannedWorkout = ("Upper body", 40); $0.practiceScheduled = "16:00" }, minutes: 40)
            for (before, after) in [(legs, off), (off, legs), (legs, practice), (practice, legs)] {
                let change = PlanChange(date: before.date, before: before, after: after)
                let name = PlanChanges.dayName(change.date, calendar: calendar, now: now)
                XCTAssertEqual(english(in: PlanChanges.line(change, calendar: calendar, now: now), names: [name]), [])
            }
        }
        // The helper itself: every piece on its own, the athlete's own words untouched.
        AppLanguage.$probe.withValue({ $0 == "Legs" ? "Beine" : nil }) {
            XCTAssertEqual(["Legs", "Coach Ali"].said(" · "), "Beine · Coach Ali")
        }
    }

    func testThePlansReasonsAreOneLanguage() {
        XCTAssertGreaterThan(Self.known.count, 3000, "the word list was not found")
        var left: [String: String] = [:]
        var read = 0
        AppLanguage.$probe.withValue(Self.standIn) {
            for sport in ["soccer", "basketball", "swimming", "alpine-skiing", "golf", "wrestling"] {
                for day in days(sport) {
                    for equipment in kits {
                        let decision = SessionPlanner.decide(day, requested: nil)
                        let kit = AthleteKit(catalogue: Self.catalogue, sport: Self.catalogue.sportsBySlug[sport], positionSlug: nil,
                                             equipment: equipment, seed: "words")
                        let session = SessionBuilder.build(decision, day: day, kit: kit)
                        guard let why = session.explanation else { continue }
                        let names = session.items.compactMap { Self.catalogue.item($0.itemSlug)?.name }
                        var texts = [("summary", why.summary), ("because", PlanExplanation.because(decision.reasons) ?? "")]
                        texts += why.parts.map { ($0.question, $0.answer) }
                        texts += PlanExplanation.contextLines(Set(decision.reasons), day: day, decision: decision).map { ("told", $0) }
                        for (place, text) in texts where text.count > 0 {
                            read += 1
                            let known = Self.standIn(text) ?? text
                            let words = english(in: known, names: names)
                            if !words.isEmpty { left["\(place): \(words.joined(separator: " "))"] = text }
                        }
                    }
                }
            }
        }
        XCTAssertGreaterThan(read, 3000)
        XCTAssertEqual(left.count, 0, "\n" + left.sorted { $0.key < $1.key }.prefix(60).map { "\($0.key)  ⟵  \($0.value)" }.joined(separator: "\n"))
    }
}
