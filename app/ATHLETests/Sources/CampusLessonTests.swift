import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Every Campus lesson reads the same way: a hook, the explanation, an
/// athlete's example, then what it means for you, then the quiz.
final class CampusLessonTests: XCTestCase {
    func testEveryLessonHasHookExplanationExampleAndMeaning() {
        let lessons = campusTopics.flatMap(\.lessons)
        XCTAssertGreaterThanOrEqual(lessons.count, 90, "V6: a real education system")
        XCTAssertEqual(Set(lessons.map(\.id)).count, lessons.count, "lesson ids are unique")
        for lesson in lessons {
            let teach = lesson.steps.compactMap { step -> CampusSection? in
                if case .teach(let section) = step { return section } else { return nil }
            }
            XCTAssertGreaterThanOrEqual(teach.count, 4, lesson.id)
            // A lesson the pack has rebuilt opens with its own first block, not the old hook.
            if let hook = campusHooks[lesson.id], CampusPackStore.lesson(lesson.id) == nil {
                XCTAssertEqual(teach.first?.heading, hook.0, "\(lesson.id) opens with its hook")
            }
            XCTAssertFalse(lesson.questions.isEmpty, "\(lesson.id) has a quiz")
            XCTAssertEqual(lesson.takeaways.count, 3, lesson.id)
            XCTAssertEqual(teach.dropLast().last?.heading, CampusLesson.exampleHeading, "\(lesson.id) has an example before the meaning")
            XCTAssertEqual(teach.last?.heading, CampusLesson.meansForYouHeading, lesson.id)
        }
    }
}

/// The lists say what opens (#40 B131, B145), and the player's own small rules (B139, B144).
final class CampusListAndPlayerTests: XCTestCase {
    func testListsShowTheTitleAndLengthOfTheLessonThatOpens() {
        var rebuilt = 0
        for lesson in campusTopics.flatMap(\.lessons) {
            guard let rich = CampusPackStore.lesson(lesson.id) else { continue }
            rebuilt += 1
            XCTAssertEqual(lesson.title, rich.shownTitle, lesson.id)
            XCTAssertEqual(lesson.minutes, rich.short.minutes, lesson.id)
        }
        XCTAssertGreaterThan(rebuilt, 50)
        XCTAssertEqual(CampusCatalog.visibleIDs, Set(campusTopics.flatMap(\.lessons).map(\.id)))
    }

    func testAValuePerLanguageIsBuiltAgainForANewLanguage() {
        let before = UserDefaults.standard.string(forKey: AppLanguage.storageKey)
        defer { AppLanguage.set(before) }
        let store = PerLanguage { AppLanguage.current }
        AppLanguage.set("de")
        XCTAssertEqual(store.value, "de")
        XCTAssertFalse(campusTopics.isEmpty)
        AppLanguage.set("es")
        XCTAssertEqual(store.value, "es")
        XCTAssertFalse(campusTopics.isEmpty)
    }

    func testRightFirstTimeCountsQuestionsNotAttempts() {
        XCTAssertEqual(CampusLessonClock.rightFirstTime(questions: 3, missed: 1), 67)
        XCTAssertEqual(CampusLessonClock.rightFirstTime(questions: 3, missed: 0), 100)
        XCTAssertEqual(CampusLessonClock.rightFirstTime(questions: 0, missed: 0), 100)
        XCTAssertEqual(CampusLessonClock.rightFirstTime(questions: 1, missed: 2), 0)
    }

    func testTheClockLeavesOutTheTimeThePhoneWasLocked() {
        let start = Date(timeIntervalSince1970: 1_000)
        var clock = CampusLessonClock()
        XCTAssertEqual(clock.seconds(at: start), 0)
        clock.start(at: start)
        clock.pause(at: start.addingTimeInterval(60))
        clock.pause(at: start.addingTimeInterval(500)) // inactive, then background
        clock.start(at: start.addingTimeInterval(3_660))
        clock.start(at: start.addingTimeInterval(3_670)) // twice is once
        XCTAssertEqual(clock.seconds(at: start.addingTimeInterval(3_690)), 90)
    }

    func testTheSpokenLessonHasEveryCardAndTheRightVoice() throws {
        let lesson = try XCTUnwrap(LessonPicker.lesson("warm-up")?.lesson)
        XCTAssertTrue(lesson.spokenText.hasPrefix(lesson.title))
        XCTAssertFalse(lesson.spokenText.contains("•"))
        for takeaway in lesson.takeaways { XCTAssertTrue(lesson.spokenText.contains(takeaway)) }
        XCTAssertEqual(CampusLesson.voiceCode(for: "en", phone: "en-GB"), "en-GB")
        XCTAssertEqual(CampusLesson.voiceCode(for: "en", phone: "de-DE"), "en-US")
        XCTAssertEqual(CampusLesson.voiceCode(for: "de", phone: "en-US"), "de-DE")
        XCTAssertEqual(CampusLesson.voiceCode(for: "pt-BR", phone: "pt-PT"), "pt-BR")
        XCTAssertEqual(CampusLesson.voiceCode(for: "ja", phone: "en-US"), "ja-JP")
    }

    /// A bare lowercase word is only translated when `CampusQuizWords` names it (#40 B143).
    func testEverySingleQuizWordIsATranslationKey() {
        let bare = CharacterSet.lowercaseLetters
        for lesson in campusTopics.flatMap(\.lessons) where CampusPackStore.lesson(lesson.id) == nil {
            for question in lesson.questions {
                let words: [String] = switch question {
                case .choice(_, let options, _, _): options
                case .trueFalse: []
                case .fill(let before, let after, let options, _, _): options + [before, after]
                case .match(_, let pairs): pairs.flatMap { $0 }
                }
                for word in words where word.unicodeScalars.count > 1 && word.unicodeScalars.allSatisfy({ bare.contains($0) || $0 == "." }) {
                    XCTAssertTrue(CampusQuizWords.shown.contains(word), "\(lesson.id): \(word)")
                }
            }
        }
    }

    func testAShortNightIsSaidWithItsTwoNumbers() {
        let pick = CampusRecommend.pick(body: .init(lastNight: 5, usualNight: 8), day: .init())
        XCTAssertEqual(pick?.reason, "You slept \(BodyScores.hours(5)). You usually sleep \(BodyScores.hours(8)).")
    }
}

/// The lesson that fits the day.
final class LessonPickerTests: XCTestCase {
    func testTheDayPicksTheLesson() {
        XCTAssertEqual(LessonPicker.forToday(.init(sleepHours: 5.5))?.id, "sleep-power")
        XCTAssertEqual(LessonPicker.forToday(.init(daysToGame: 1))?.id, "ps-routines", "the retired \"pressure\" lesson hands over to ps-routines (Phase 3.1B)")
        XCTAssertNil(LessonPicker.forToday(.init(sleepHours: 5.5, pain: true)), "pain takes the safety path, never a lesson (Project 3 §8)")
        XCTAssertEqual(LessonPicker.forToday(.init(examWeek: true))?.id, "balance")
        XCTAssertNil(LessonPicker.forToday(.init(sleepHours: 8, soreness: 2, energy: 4, daysToGame: 5)), "an ordinary day follows the path")
        // V6 §16: the athlete's real situation picks the lesson.
        XCTAssertNotEqual(LessonPicker.forToday(.init(gameYesterday: true))?.id, "sr-after-games", "held for review (Phase 3.1B): never recommended")
        XCTAssertEqual(LessonPicker.forToday(.init(shortNights: 3))?.id, "dg-sleep")
        XCTAssertEqual(LessonPicker.forToday(.init(trainingToday: ["power"]))?.id, "ts-power")
        XCTAssertEqual(LessonPicker.forToday(.init(lowConfidence: true))?.id, "confidence")
        XCTAssertEqual(LessonPicker.forToday(.init(daysToGame: 1, learned: ["ps-routines"]))?.id, "ps-breathing", "the next useful one once learned")
        XCTAssertNil(LessonPicker.forToday(.init(trainingToday: ["power"], learned: ["ts-power"])), "nothing new to say: the path takes over")
        for id in ["sleep-power", "ps-routines", "rest-days", "balance", "dg-sleep", "ps-focus"] {
            XCTAssertNotNil(LessonPicker.lesson(id), "\(id) exists")
        }
    }
}

/// V6 Campus: categories, levels, and supplements taught as education only.
final class CampusLibraryTests: XCTestCase {
    func testEveryCategoryHasFoundationsFirst() {
        for topic in campusTopics {
            XCTAssertFalse(topic.lessons.isEmpty && !CampusCatalog.isUnderReview(topic: topic), topic.id)
            let levels = topic.lessons.map { CampusLibrary.level(of: $0.id) }
            XCTAssertEqual(levels, levels.sorted(), "\(topic.id) runs from foundations up")
        }
        XCTAssertTrue(campusTopics.contains { $0.id == "supplements" })
        XCTAssertTrue(campusTopics.contains { $0.id == "digital" })
    }

    func testSupplementLessonsNeverTellAnAthleteToTakeSomething() {
        // Every supplement lesson the app has, shown or held for review.
        let supplements = allCampusTopics.first { $0.id == "supplements" }?.lessons ?? []
        XCTAssertGreaterThanOrEqual(supplements.count, 10)
        for lesson in supplements {
            let text = (lesson.sections.map(\.body) + lesson.takeaways).joined(separator: " ").lowercased()
            for phrase in ["you should take", "take this", "recommended dose", "grams per day", "mg per"] {
                XCTAssertFalse(text.contains(phrase), "\(lesson.id): “\(phrase)”")
            }
        }
    }

    func testContextualTagsPointAtRealLessons() {
        for tag in ["sleep", "game", "phone-sleep", "confidence", "power", "after-game"] {
            XCTAssertFalse(CampusLibrary.lessons(tagged: tag).isEmpty, tag)
        }
        XCTAssertTrue(CampusLibrary.lessons(tagged: "creatine").isEmpty, "held for review: offered nowhere (Project 3 §7)")
    }
}
