import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Talking mid-workout: what the athlete says becomes one command; pain always wins.
final class WorkoutVoiceTests: XCTestCase {
    func testWhatAnAthleteSaysBecomesACommand() {
        XCTAssertEqual(WorkoutVoiceCommand.parse("That was heavy"), .lighter)
        XCTAssertEqual(WorkoutVoiceCommand.parse("too easy"), .heavier)
        XCTAssertEqual(WorkoutVoiceCommand.parse("two more"), .moreSets(2))
        XCTAssertEqual(WorkoutVoiceCommand.parse("let's do one more set"), .moreSets(1))
        XCTAssertEqual(WorkoutVoiceCommand.parse("skip this one"), .skip)
        XCTAssertEqual(WorkoutVoiceCommand.parse("Done"), .logSet)
        XCTAssertNil(WorkoutVoiceCommand.parse("what's for dinner"))
    }

    func testPainAlwaysWinsAndNamesThePlace() {
        XCTAssertEqual(WorkoutVoiceCommand.parse("my knee feels off and it hurts"), .pain(.knee))
        XCTAssertEqual(WorkoutVoiceCommand.parse("that was heavy and my back hurts"), .pain(.back))
        XCTAssertEqual(WorkoutVoiceCommand.parse("pain"), .pain(.other))
        XCTAssertEqual(WorkoutVoiceCommand.parse("ouch my shoulder"), .pain(.shoulder))
    }

    /// Time that is said opens the shorter versions; minutes are never read as sets, and pain still wins.
    func testShortOnTime() {
        for (said, minutes) in [("I have ten minutes", 10), ("I've only got 25 min", 25), ("just five more minutes", 5), ("half an hour left", 30),
                                ("I'm running late", nil), ("I'm short on time", nil), ("Ich habe nur noch zehn Minuten", 10),
                                ("Ich habe noch zwei Minuten", 2), ("ich hab wenig Zeit", nil), ("ich bin spät dran", nil)] as [(String, Int?)] {
            XCTAssertEqual(WorkoutVoiceCommand.parse(said), .shortOnTime(minutes), said)
        }
        XCTAssertNil(WorkoutVoiceCommand.parse("noch zwei Minuten"))
        XCTAssertNil(WorkoutVoiceCommand.parse("two more minutes"))
        XCTAssertNil(WorkoutVoiceCommand.parse("I have two minutes rest"))
        XCTAssertEqual(WorkoutVoiceCommand.parse("I have ten minutes but my knee hurts"), .pain(.knee))
        XCTAssertEqual(WorkoutVoiceCommand.parse("I have two more"), .moreSets(2))
    }

    func testGerman() {
        XCTAssertEqual(WorkoutVoiceCommand.parse("Das war zu schwer"), .lighter)
        XCTAssertEqual(WorkoutVoiceCommand.parse("zu leicht"), .heavier)
        XCTAssertEqual(WorkoutVoiceCommand.parse("noch zwei"), .moreSets(2))
        XCTAssertEqual(WorkoutVoiceCommand.parse("Mein Knie tut weh"), .pain(.knee))
        XCTAssertEqual(WorkoutVoiceCommand.parse("überspringen"), .skip)
    }
}
