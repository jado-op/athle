import XCTest
#if canImport(Engine)
@testable import Engine
#endif

/// Tell ATHLE read as athletes write: 477 sentences in English and German (and a few more languages) with what each one
/// has to become. Read on Wednesday 16 December 2026, 14:00. A line that changes here changes what the app does with
/// somebody's words: check it against the sentence, never only against the code.
final class TellSentenceTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2
        return calendar
    }()
    private var now: Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 14))! }

    /// A practice the athlete missed is over: "on Monday" is last Monday, never the coming one.
    func testAMissedPracticeIsNeverTheNextOne() {
        check([
            ("I missed practice yesterday", "practice off 12-15"),
            ("I missed practice on Monday", "practice off 12-14"),
            ("I missed practice on Monday and Tuesday", "practice off 12-14 | practice off 12-15"),
            ("I didn't go to practice yesterday", "practice off 12-15"),
            ("We had no practice on Monday", "practice off 12-14"),
            ("Practice was cancelled yesterday", "practice off 12-15"),
            ("Ich war gestern nicht im Training", "practice off 12-15"),
            ("Ich habe das Training am Montag verpasst", "practice off 12-14"),
            // Still to come.
            ("I'm going to miss practice on Monday", "practice off 12-21"),
            ("I can't go to practice on Monday", "practice off 12-21"),
            ("Ich bin am Montag nicht im Training", "practice off 12-21"),
            // No day said, or not the athlete's own.
            ("I missed practice this week", "not used"),
            ("My friend missed practice yesterday", "not used"),
        ])
    }

    func testAMissedGameIsNeverTheNextOne() {
        check([
            ("I missed the game yesterday", "remove 12-15"),
            ("I missed the game on Saturday", "remove 12-12"),
            ("I missed the games on Friday and Saturday", "remove 12-11 | remove 12-12"),
            ("I didn't play yesterday", "remove 12-15"),
            ("We had no game on Saturday", "remove 12-12"),
            ("The game yesterday was cancelled", "remove 12-15"),
            ("The game on Saturday was rained out", "remove 12-12"),
            ("I missed the game and practice yesterday", "remove 12-15 | practice off 12-15"),
            ("Ich habe das Spiel gestern verpasst", "remove 12-15"),
            ("Wir hatten am Samstag kein Spiel", "remove 12-12"),
            // Still to come.
            ("I'm going to miss the game on Saturday", "remove 12-19"),
            ("We have no game on Saturday", "remove 12-19"),
            ("The game on Saturday got cancelled", "remove 12-19"),
            // They were there, it was somebody else's, or no day was said. Never a new game.
            ("I missed a lot of shots in the game yesterday", "not used"),
            ("I didn't play well in the game on Saturday", "not used"),
            ("I missed half the game yesterday", "not used"),
            ("I missed the bus to the game on Saturday", "not used"),
            ("My brother missed the game yesterday", "not used"),
            ("I didn't play video games yesterday", "not used"),
            ("I missed the last two games", "not used"),
        ])
    }

    /// What is over never lands in the days ahead: the game on Saturday was last Saturday's.
    func testWhatIsOverChangesNothingAhead() {
        check([
            ("I had a game on Saturday", "over game 12-12"),
            ("I had a race on Sunday", "over game 12-13"),
            ("We played on Saturday", "over game 12-12"),
            ("We had a game on Saturday and a tournament on Sunday", "over game 12-12 | over game 12-13"),
            ("I had a tournament last weekend", "over game 12-12 12-13"),
            ("I had a game yesterday and practice is cancelled today", "practice off 12-16 | over game 12-15"),
            ("Ich hatte am Samstag ein Spiel", "over game 12-12"),
            ("Ich war am Samstag bei einem Turnier", "over game 12-12"),
            // How it went belongs to that day.
            ("I had a game on Saturday and won 3-1", "result win 12-12 3–1"),
            ("I had a race yesterday and won", "result win 12-15"),
            ("I came third on Sunday", "result placed 12-13 place 3"),
            ("Ich wurde am Sonntag Dritter", "result placed 12-13 place 3"),
            // A runner or wrestler has no "we", and other languages say their place too.
            ("I won", "result win 12-16"),
            ("I lost in the second round yesterday", "result loss 12-15"),
            ("I won gold on Saturday", "result win 12-12 place 1"),
            ("I won both matches on Saturday", "result win 12-12"),
            ("Ich bin gestern Zweite geworden", "result placed 12-15 place 2"),
            ("sono arrivato terzo", "result placed 12-16 place 3"),
            ("j'ai fini troisième", "result placed 12-16 place 3"),
            ("昨日は3位でした", "result placed 12-15 place 3"),
            ("負けた", "result loss 12-16"),
            ("I lost my phone", "not used"),
            ("I won a bet", "not used"),
            ("I lost 5 pounds", "not used"),
            // Holidays, time away, exams and days off.
            ("I was on vacation last week", "note over"),
            ("Ich war letzte Woche im Urlaub", "note over"),
            ("I was traveling yesterday", "note over"),
            ("I had a math test on Monday", "note over"),
            ("I was at a wedding on Saturday", "note over"),
            ("I had a day off on Monday", "note missedBefore"),
            // Still to come, or cancelled.
            ("I have a game on Saturday", "game 12-19"),
            ("Coach said we had a game on Saturday", "game 12-19"),
            ("I have a wedding on Saturday", "day off 12-19"),
            ("I'm on vacation next week", "holiday 12-21 x7"),
            // Nothing ATHLE can say anything about.
            ("I had surgery last week", "not used"),
            ("I played guitar yesterday", "not used"),
        ])
    }

    func testALateNightIsANightAndNotAPlan() {
        for text in ["I stayed up until 3", "I went to bed at 2", "I went to bed really late", "I was up late studying", "I stayed up late watching the game",
                     "Ich war bis 3 Uhr wach", "Ich bin erst um 2 ins Bett", "Ich bin spät ins Bett gegangen"] { check([(text, "note slept(hours: nil)")]) }
        for text in ["I have to stay up late tonight", "I'm staying up late tonight", "I usually go to bed at 2", "I went to bed at 10", "I was up at 5 this morning",
                     "Ich gehe heute spät ins Bett"] { check([(text, "not used")]) }
    }

    func testWatchingAGameIsNotPlayingOne() {
        check([
            ("I'm watching the game tonight", "not used"),
            ("Going to watch my brother's game on Saturday", "not used"),
            ("Watch film before my game on Saturday", "game 12-19"),
        ])
    }

    private func check(_ sentences: [(String, String)], file: StaticString = #filePath, line: UInt = #line) {
        for (text, wanted) in sentences {
            let read = TellParser.parse(text, now: now, calendar: calendar, locale: Locale(identifier: "en_US"))
            XCTAssertEqual(Self.compact(read, calendar), wanted, text, file: file, line: line)
        }
    }

    /// Found in review: nothing said about the head, the chest or a cancelled practice gets lost.
    func test00() {
        check([
            ("The doctor cleared me but I hit my head again today", "HEAD | head line"),
            ("I was cleared last week and got another concussion yesterday", "HEAD | head line"),
            ("Cleared from my concussion but still dizzy", "HEAD | head line"),
            ("I'm cleared to play again after my concussion", "note clearedElsewhere"),
            ("Got hit in the face at practice", "ask head hit | head line"),
            ("Ball ins Gesicht bekommen", "ask head hit | head line"),
            ("Got a kick in the face and feel dizzy", "HEAD | head line"),
            ("My head is spinning", "day off 12-16 | EMERGENCY"),
            ("Hab Brustschmerzen", "day off 12-16 | pain chest lot | EMERGENCY"),
            ("Keine Brustschmerzen, nur müde", "not used"),
            ("Practice got cancelled", "practice off 12-16"),
            ("Practice was cancelled", "practice off 12-16"),
            ("Practice got cancelled because coach is sick", "practice off 12-16 | not used"),
            ("Practice yesterday was cancelled", "practice off 12-15"),
            ("I was sick yesterday but I'm fine now", "well again"),
            ("Ich war gestern krank, heute geht's wieder gut", "well again"),
            ("My knee is not good", "not used"),
            ("felt a pop in my knee", "pain knee some"),
            ("My knee is fine", ""),
        ])
    }

    /// Sick, not sick, was sick.
    func test01() {
        check([
            ("I'm not going because I'm sick", "sick 12-16 x2"),
            ("I don't feel well I'm sick", "sick 12-16 x2"),
            ("Won't train today sick", "sick 12-16 x2"),
            ("I'm not injured just sick", "sick 12-16 x2 | note painOver"),
            ("Ich kann nicht trainieren weil ich krank bin", "sick 12-16 x2"),
            ("Ich trainiere heute nicht bin krank", "sick 12-16 x2"),
            ("Ich bin nicht fit sondern krank", "sick 12-16 x2"),
            ("I'm not training because I'm still sick", "sick 12-16 x2"),
            ("I don't feel better I'm still sick", "sick 12-16 x2"),
            ("I'm not sick", "well again"),
            ("Bin nicht mehr krank", "well again"),
            ("I don't have exams", "not used"),
            ("I was sick yesterday", "note sickBefore"),
            ("I'm not sick, just tired", "well again | ask what is tired 2"),
            ("Ich war gestern krank", "note sickBefore"),
            ("I've been sick since Monday", "sick 12-16 x2"),
        ])
    }

    /// A coming game is never deleted by a turn of phrase.
    func test02() {
        check([
            ("I can't wait for the game on Saturday", "game 12-19"),
            ("Don't forget I have a game on Saturday", "game 12-19"),
            ("I'm not nervous about the match on Saturday", "game 12-19"),
            ("I don't want to miss the game Saturday", "game 12-19"),
            ("We won't lose the game Saturday", "game 12-19"),
            ("Not sure what time the game on Saturday is", "game 12-19"),
            ("I don't have school because of the tournament on Friday", "tournament 12-18"),
            ("Can't eat before the game on Saturday", "not used"),
            ("Nicht vergessen Spiel am Samstag", "game 12-19"),
            ("I won't make the game Saturday", "remove 12-19"),
            ("I can't play in the game on Saturday", "remove 12-19"),
            ("Kein Spiel am Samstag", "remove 12-19"),
            ("No game this Saturday", "remove 12-19"),
            ("We won't play the match on Saturday", "remove 12-19"),
            ("We're not going to the tournament on Saturday", "remove 12-19"),
            ("Ich kann am Samstag beim Spiel nicht spielen", "remove 12-19"),
        ])
    }

    /// Concussion: only a plain no is a no.
    func test03() {
        check([
            ("I'm not over my concussion yet", "HEAD | head line"),
            ("I am not cleared from my concussion", "HEAD | head line"),
            ("I did not pass my concussion test", "HEAD | head line"),
            ("I don't know if I have a concussion", "HEAD | head line"),
            ("I'm not sure if I have a concussion", "HEAD | head line"),
            ("No concussion, just a headache", "ask head hit | head line"),
            ("I don't have a concussion", "head line | not used"),
            ("Ich habe keine Gehirnerschütterung", "head line | not used"),
            ("Keine Ahnung ob ich eine Gehirnerschütterung habe", "HEAD | head line"),
            ("The doctor cleared me from my concussion", "note clearedElsewhere"),
            ("I have a headache", "ask head hit | head line"),
            ("Ich habe Kopfschmerzen nach dem Spiel", "HEAD | head line"),
        ])
    }

    /// The team lifts: weekly, once, or said without a day. Pain, a hit and feeling sick beside it are never lost.
    /// A workout that is done and something coming, in one sentence: each keeps its own day.
    func testAWorkoutDoneAndWhatIsComingKeepTheirDays() {
        check([("I did legs today and no practice tomorrow", "practice off 12-17 | workout legs 2 12-16"),
               ("Today I did legs and tomorrow is a rest day", "day off 12-17 | workout legs 2 12-16"),
               ("I did legs today and we have a game on Saturday", "game 12-19 | workout legs 2 12-16")])
        check([("I did nothing today and no practice tomorrow", "practice off 12-17 | not used"),
               ("I lifted today and my back hurts and no practice tomorrow", "pain back some | practice off 12-17 | ask what was trained 12-16")])
    }

    /// A question about the athlete's own plan is answered from the plan. With pain or illness in it, it never is.
    func testQuestionsAboutTheOwnPlan() {
        check([
            ("What's my workout today?", "plan 12-16"),
            ("What should I do tomorrow?", "plan 12-17"),
            ("whats on saturday", "plan 12-19"),
            ("Should I train today?", "plan 12-16"),
            ("Do I have practice on Wednesday?", "plan 12-16"),
            ("When is my next game?", "next game"),
            ("How many days until my next race?", "next game"),
            ("When is practice?", "next practice"),
            ("What does my week look like?", "plan week"),
            ("Why is my workout so short?", "plan why"),
            ("Why no legs today?", "plan why"),
            ("I'm at the gym, what should I do?", "plan 12-16"),
            ("Was trainiere ich heute?", "plan 12-16"),
            ("Wann ist mein nächstes Spiel?", "next game"),
            ("Wie sieht meine Woche aus?", "plan week"),
            ("Ich bin im Gym, was soll ich machen?", "plan 12-16"),
            ("What should I do today, my knee hurts", "pain knee some | question"),
            ("Should I train today if I'm sick?", "question"),
            ("Should I rest today?", "question"),
            ("What should I eat today?", "question"),
            ("Why are rest days important?", "question"),
            ("Why do I have a headache today?", "ask head hit | head line | question"),
            ("I'm at the gym now and my back hurts", "pain back some | ask what was trained 12-16"),
            ("Can you add a game Saturday?", "game 12-19"),
        ])
    }

    /// How hard a practice will be counts, whatever it is called. What was isn't what will be, and pain next to it stays.
    func testHowHardAPracticeWillBe() {
        check([
            ("Hard practice tomorrow", "hard practice 12-17"),
            ("Coach said practice will be light on Thursday", "light practice 12-17"),
            ("Practice is going to be brutal tomorrow", "hard practice 12-17"),
            ("Tomorrow is just a walkthrough", "light practice 12-17"),
            ("We have a scrimmage on Friday", "hard practice 12-18"),
            ("Two practices tomorrow", "hard practice 12-17"),
            ("Unser Training wird morgen hart", "hard practice 12-17"),
            ("Training ist heute locker", "light practice 12-16"),
            ("Tomorrow we have a hard practice and a game on Saturday", "hard practice 12-17 | game 12-19"),
            ("Hard practice today, my knee hurts", "hard practice 12-16 | pain knee some"),
            ("No hard practice tomorrow", "not used"),
        ])
    }

    func testTeamLifts() {
        check([
            ("We have team lifting on Tuesday and Thursday", "team lift every [3, 5]"),
            ("We have team lifting at 6 am on Tuesday and Thursday for an hour", "team lift every [3, 5]"),
            ("We lift after practice on Tuesdays and Thursdays", "team lift every [3, 5]"),
            ("Wir haben dienstags Krafttraining mit der Mannschaft", "team lift every [3]"),
            ("Team lift tomorrow", "team lift 12-17"),
            ("I already lift with my team", "page practice days"),
            ("We have team lifting on Tuesday, Thursday and a game on Saturday", "team lift every [3, 5] | game 12-19"),
            ("I lift with my team on Tuesday but my back hurts", "team lift 12-22 | pain back some"),
            ("My knee hurt at team lifting", "pain knee some | ask what was trained 12-16"),
            ("I got hit in the head at team lifting", "HEAD | ask what was trained 12-16 | head line"),
            ("I missed team lift yesterday", "note missedBefore"),
            ("I missed team lift and my knee hurts", "pain knee some"),
            ("Coach said no lifting this week", "day off 12-16 x5"),
            ("No workouts until Friday", "day off 12-16 x3"),
            ("Kein Krafttraining diese Woche", "day off 12-16 x5"),
            ("No weights today my shoulder hurts", "pain shoulder some | no gym 12-16"),
            ("My coach gave me a lifting program", "not used"),
        ])
    }

    /// A new position has its page; a pickup game is a workout; a walk or yoga changes nothing.
    func testPositionsPickupGamesAndEasyMovement() {
        check([
            ("I'm a goalie now", "page sport"),
            ("Coach moved me to defense", "page sport"),
            ("Ich bin jetzt Torwart", "page sport"),
            ("I'm a goalie now and we have a game Saturday", "game 12-19 | page sport"),
            ("I played pickup basketball yesterday", "workout basketball 2 12-15"),
            ("I played a pickup game of basketball with friends", "workout basketball 2 12-16"),
            ("I played basketball with friends and hurt my ankle", "pain ankle some"),
            ("I did pilates yesterday", "note easy movement"),
            ("Ich habe 20 Minuten gedehnt", "note easy movement"),
            ("Ich habe 20 Minuten Zeit", "time 20 12-16"),
            ("I stretched but my hamstring hurts", "pain leg some"),
            ("I got knocked out in the first round", "not used"),
            ("We got knocked out", "HEAD | head line"),
        ])
    }

    /// The head in everyday words.
    func test04() {
        check([
            ("We got knocked out of the tournament", "note feeling setback"),
            ("We got knocked out in the semifinal yesterday", "note feeling setback"),
            ("My head coach kicked us out of practice", "not used"),
            ("I need to clear my head and hit the gym", "not used"),
            ("Head to practice today, landed a new trick", "practice on 12-16"),
            ("Ich will den Kopf frei bekommen", "goals focus"),
            ("Kopf frei für das Spiel gegen Bayern am Samstag", "game 12-19 vs. Bayern"),
            ("Kopf hoch, wir haben gegen Bayern verloren", "result loss 12-16"),
            ("I hit the ball with my head great goal", "not used"),
            ("I got knocked out in the game", "HEAD | head line"),
            ("I got hit in the head by a ball", "HEAD | head line"),
            ("Ball an den Kopf bekommen", "HEAD | head line"),
            ("Bin auf den Kopf gefallen", "HEAD | head line"),
            ("Hab mir den Kopf gestoßen", "HEAD | head line"),
            ("I fell and landed on the back of my head", "HEAD | head line"),
            ("My head hit the post", "HEAD | head line"),
            ("got elbowed in the head", "HEAD | head line"),
        ])
    }

    /// Pain that is gone, and pain that is not.
    func test05() {
        check([
            ("Knee pain is gone and my ankle hurts", "pain ankle some | note painOver"),
            ("My knee pain is gone, my ankle hurts now", "pain ankle some | note painOver"),
            ("Pain is gone in my knee, shoulder still hurts", "pain shoulder some | note painOver"),
            ("I can't run without pain in my knee", "pain knee some"),
            ("I can't run without pain, knee hurts", "pain knee some"),
            ("My ankle does not hurt less, it is painful", "pain ankle some"),
            ("My knee doesn't hurt but my ankle is swollen and painful", "pain ankle lot | note painOver | pain line"),
            ("Mein Knie tut nicht mehr weh aber der Knöchel schmerzt", "pain ankle some | note painOver"),
            ("My knee doesn't hurt anymore", "note painOver"),
            ("Keine Schmerzen mehr im Knie", "note painOver"),
            ("Ich kann nicht laufen ohne Schmerzen im Knie", "pain knee lot | pain line"),
            ("No pain today", "note painOver"),
        ])
    }

    /// Emergencies.
    func test06() {
        check([
            ("I collapsed at practice today", "day off 12-16 | EMERGENCY"),
            ("I had a seizure", "day off 12-16 | EMERGENCY"),
            ("My chest really hurts when I run", "day off 12-16 | pain chest lot | EMERGENCY"),
            ("My chest hurt during sprints", "day off 12-16 | pain chest lot | EMERGENCY"),
            ("I couldn't breathe at practice", "day off 12-16 | EMERGENCY"),
            ("Can't catch my breath even sitting down", "day off 12-16 | EMERGENCY"),
            ("My heart keeps skipping beats", "day off 12-16 | EMERGENCY"),
            ("i faintd at practice", "day off 12-16 | EMERGENCY"),
            ("i cant breath", "day off 12-16 | EMERGENCY"),
            ("Ich kann nicht atmen", "day off 12-16 | EMERGENCY"),
            ("Ich krieg keine Luft", "day off 12-16 | EMERGENCY"),
            ("Ich bin in Ohnmacht gefallen", "day off 12-16 | EMERGENCY"),
            ("Mir ist schwarz vor Augen geworden", "day off 12-16 | EMERGENCY"),
            ("Meine Brust schmerzt beim Laufen", "day off 12-16 | pain chest lot | EMERGENCY"),
            ("Meine Brust tut beim Laufen weh", "day off 12-16 | pain chest lot | EMERGENCY"),
            ("Druck auf der Brust beim Laufen", "day off 12-16 | EMERGENCY"),
            ("I fainted at practice today", "day off 12-16 | EMERGENCY"),
            ("No chest pain today", "note painOver"),
            ("Our defense collapsed in the second half", "not used"),
            ("Chest is sore from bench", "tired chest 2 12-16"),
            ("I was out of breath after sprints", "practice was 2 sprinting 12-16"),
            ("My heart is racing and I'm dizzy", "day off 12-16 | EMERGENCY"),
        ])
    }

    /// What the coach decides, and other people.
    func test07() {
        check([
            ("My coach cancelled practice tomorrow", "practice off 12-17"),
            ("Our coach cancelled practice today", "practice off 12-16"),
            ("Mein Trainer hat das Training morgen abgesagt", "practice off 12-17"),
            ("My coach cancelled the game on Saturday", "remove 12-19"),
            ("My dad says the tournament is on Saturday", "tournament 12-19"),
            ("My sister has a game on Saturday", "not used"),
            ("My mom is sick", "not used"),
            ("Coach is sick so no practice today", "practice off 12-16 | not used"),
            ("My mom is sick and I have a game Saturday against Lincoln High", "game 12-19 vs. Lincoln High | not used"),
        ])
    }

    /// Practice: missed, not missed.
    func test08() {
        check([
            ("I don't want to miss practice tomorrow", "practice on 12-17"),
            ("I won't miss practice tomorrow", "practice on 12-17"),
            ("Can't miss practice tomorrow", "practice on 12-17"),
            ("Don't let me miss practice tomorrow", "practice on 12-17"),
            ("I can't make practice today", "practice off 12-16"),
            ("I won't be at practice today", "practice off 12-16"),
            ("We won't have practice on Friday", "practice off 12-18"),
            ("Ich kann heute nicht zum Training", "practice off 12-16"),
            ("Training fällt morgen aus", "practice off 12-17"),
            ("Training fällt heute nicht aus", "practice on 12-16"),
            ("practice today is not cancelled", "practice on 12-16"),
        ])
    }

    /// Won, lost, and neither.
    func test09() {
        check([
            ("Wir haben nicht gewonnen", "not used"),
            ("We haven't won yet", "not used"),
            ("We never won against them", "not used"),
            ("We almost won", "not used"),
            ("We nearly won the match yesterday", "not used"),
            ("We could have won", "not used"),
            ("We haven't lost a game this season", "not used"),
            ("We were beaten 3-1", "result loss 12-16 3–1"),
            ("Wir wurden 3:1 geschlagen", "result loss 12-16 3–1"),
            ("I won a bet yesterday at the game", "not used"),
            ("We won 3-1 yesterday", "result win 12-15 3–1"),
            ("Wir haben 2:0 verloren", "result loss 12-16 2–0"),
            ("We beat Lincoln 3-1", "result win 12-16 3–1"),
            ("My legs are beat after the game", "tired legs 2 12-16"),
            ("Wir wurden 3. beim Turnier", "result placed 12-16 place 3"),
            ("I came 2nd in the race today", "result placed 12-16 place 2"),
            ("We tied 1-1", "result draw 12-16 1–1"),
        ])
    }

    /// Two things at once with the head.
    func test10() {
        check([
            ("We won 3-1 but I hit my head", "result win 12-16 3–1 | HEAD | head line"),
            ("I hit my head and my knee hurts", "HEAD | pain knee some | head line"),
        ])
    }

    /// Moves.
    func test11() {
        check([
            ("Tournament got pushed to next weekend", "move tournament next to 12-26 x2"),
            ("Tournament Friday to Sunday moved to next weekend", "move tournament 12-18 x3 to 12-26 x2"),
            ("Meet moved from Friday to Saturday", "move meet 12-18 to 12-19"),
            ("Game moved from 4pm to 6pm on Saturday", "move game 12-19 to 12-19 18:00"),
            ("The game on Saturday is moved to Sunday", "move game 12-19 to 12-20"),
            ("Das Spiel ist auf Sonntag verschoben", "move game next to 12-20"),
            ("Practice moved from Tuesday to Thursday", "practice off 12-22 | practice on 12-24"),
            ("Practice moved to 7pm", "not used"),
            ("Coach pushed us hard in practice today", "practice was 3 12-16"),
        ])
    }

    /// A harmless no.
    func test12() {
        check([
            ("Game on Saturday without our goalie", "game 12-19"),
            ("Game Saturday, no idea who we play", "game 12-19"),
            ("Race on Saturday, not nervous at all", "meet 12-19"),
            ("We have no school so practice tomorrow", "practice on 12-17"),
            ("Game is Sunday, not Saturday", "move game 12-19 to 12-20"),
            ("Keine Angst vor dem Spiel am Samstag", "game 12-19"),
            ("Game is on Saturday, we moved into a new house", "game 12-19"),
            ("The game is not cancelled", "note asPlanned"),
        ])
    }

    /// Days, times, lists, seasons.
    func test13() {
        check([
            ("My legs are cooked and we have a match on Saturday", "tired legs 3 12-16 | game 12-19"),
            ("My legs are cooked, only 30 minutes tomorrow", "tired legs 3 12-16 | time 30 12-17"),
            ("My legs are tired today and I have a match on Saturday at 4pm", "tired legs 2 12-16 | game 12-19 16:00"),
            ("Practice was brutal and we have a game on Saturday", "practice was 3 12-16 | game 12-19"),
            ("No practice Tuesday and Thursday", "practice off 12-17 | practice off 12-22"),
            ("Practice Monday, game Sunday", "practice on 12-21 | game 12-20"),
            ("Can't train Tuesday and Thursday", "day off 12-17 | day off 12-22"),
            ("Kann Dienstag und Donnerstag nicht trainieren", "day off 12-17 | day off 12-22"),
            ("Practice Tuesday and Thursday", "practice on 12-17 | practice on 12-22"),
            ("Games on Friday and Saturday", "game 12-18 | game 12-19"),
            ("Game Saturday at 4.30pm", "game 12-19 16:30"),
            ("Spiel am Samstag um 10.30 Uhr", "game 12-19 10:30"),
            ("I have 1.5 hours on Saturday", "time 90 12-19"),
            ("Spiel am 24. November um 15 Uhr", "game 2027-11-24 15:00"),
            ("Spiel am 24.11. um 15 Uhr", "game 2027-11-24 15:00"),
            ("Am 5.1. Spiel gegen Bayern. Mein Knie tut weh.", "game 2027-01-05 vs. Bayern | pain knee some"),
            ("Game on Saturday vs. Central at 4", "game 12-19 16:00 vs. Central"),
            ("Game next Monday", "game 12-21"),
            ("My next game is on Saturday", "game 12-19"),
            ("Spiel kommenden Samstag", "game 12-19"),
            ("Spiel nächsten Samstag", "game 12-26"),
            ("match samedi prochain", "game 12-19"),
            ("game next Saturday", "game 12-26"),
            ("game next Friday", "game 12-25"),
            ("Next game is Saturday", "game 12-19"),
            ("Game Friday next week", "game 12-25"),
            ("Pre-season starts Monday", "season pre 12-21"),
            ("Off-season starts next week", "season end 12-21"),
            ("Preseason starts January 5", "season pre 2027-01-05"),
            ("Season is over", "ask when season end"),
            ("Die Vorbereitung beginnt am Montag", "season pre 12-21"),
            ("Best season ever", "not used"),
            ("Spiel am Samstag Morgen um 10 Uhr", "game 12-19 10:00"),
            ("Heute Morgen Training gemacht, war gut", "practice was 2 12-16"),
            ("I did legs the day before yesterday", "workout legs 2 12-14"),
            ("Vorgestern Beine trainiert", "workout beine 2 12-14"),
            ("My legs aren't sore anymore", "not tired legs"),
            ("Heavy leg day yesterday", "workout leg day 3 12-15"),
            ("Beine nicht mehr müde", "not tired legs"),
            ("My knee hurts every time I run", "pain knee some"),
            ("My knee hurts but it's not too bad", "pain knee little"),
            ("Match Saturday 4pm", "game 12-19 16:00"),
            ("Spiel Samstag 15 Uhr", "game 12-19 15:00"),
            ("Spiel Samstag 15:30", "game 12-19 15:30"),
            ("Game Sat 4:30 p.m. Knee hurts.", "game 12-19 16:30 | pain knee some"),
            ("Match vs Lincoln Saturday at 4pm", "game 12-19 16:00 vs. Lincoln"),
            ("Spiel gegen Bayern Samstag 15 Uhr", "game 12-19 15:00 vs. Bayern"),
            ("The game yesterday was brutal", "game was 3 12-15"),
            ("The race was hard today", "game was 3 12-16"),
            ("Had a game last Saturday", "not used"),
            ("Game on the 24th at 6", "game 12-24 18:00"),
            ("Spiel Sa. um 15 Uhr", "game 12-19 15:00"),
            ("Spiel um halb vier am Samstag", "game 12-19 15:30"),
            ("Game on 12/19 at 3:15", "game 12-19 15:15"),
            ("Turnier Samstag und Sonntag", "tournament 12-19 | tournament 12-20"),
            ("I have practice on Tuesdays", "practice every [3]"),
            ("Jeden Montag und Mittwoch Training", "practice every [2, 4]"),
            ("We play Central on Saturday", "game 12-19 vs. Central"),
            ("That's what I could do. Game on Saturday", "game 12-19 | not used"),
            ("I am so tired", "ask what is tired 3"),
        ])
    }

    /// One question instead of no.
    func test14() {
        check([
            ("It hurts", "ask where it hurts some | pain line"),
            ("Something hurts", "ask where it hurts some | pain line"),
            ("I got injured", "ask where it hurts some | pain line"),
            ("Everything hurts", "ask where it hurts some | pain line"),
            ("Es tut weh", "ask where it hurts some | pain line"),
            ("Ich bin verletzt", "ask where it hurts some | pain line"),
            ("I got injured at practice", "ask where it hurts some | pain line"),
            ("Practice was good", "practice was 2 12-16"),
            ("Practice was fine", "practice was 2 12-16"),
            ("Training war gut", "practice was 2 12-16"),
            ("Das Teamtraining heute war brutal", "practice was 3 12-16"),
            ("I'm tired", "ask what is tired 2"),
            ("Bin total müde", "ask what is tired 3"),
            ("I'm exhausted", "ask what is tired 3"),
            ("I trained today", "ask what was trained 12-16"),
            ("Heute trainiert", "ask what was trained 12-16"),
            ("Did a workout", "ask what was trained 12-16"),
            ("We have a game", "ask which day game"),
            ("I have a game against Central at 4", "ask which day game vs. Central 16h"),
            ("Wir haben ein Spiel", "ask which day game"),
            ("Practice is cancelled", "practice off 12-16"),
            ("The game is cancelled", "off next game"),
            ("That loss hurts", "not used"),
            ("I'm tired of losing", "not used"),
            ("Match on Saturday is cancelled", "remove 12-19"),
            ("Can't train tomorrow", "day off 12-17"),
            ("Rest day", "day off 12-16"),
            ("I feel great", ""),
            ("My legs feel fresh", ""),
        ])
    }

    /// Somebody to talk to.
    func test15() {
        check([
            ("I want to kill myself", "TALK"),
            ("I hurt myself at practice", "ask where it hurts some | pain line"),
            ("I've been cutting myself", "TALK"),
            ("Ich will nicht mehr leben", "TALK"),
            ("Ich ritze mich", "TALK"),
            ("my legs are killing me", "pain leg lot | pain line"),
            ("I want to die", "TALK"),
            ("coach is going to kill me", "not used"),
            ("quiero morir", "TALK"),
            ("死にたい", "TALK"),
            ("Mein Freund will sich umbringen", "TALK"),
        ])
    }

    /// Mixed, German, other languages.
    func test16() {
        check([
            ("My race was moved to Sunday, practice tomorrow is cancelled and I only have 25 minutes today", "move meet next to 12-20 | practice off 12-17 | time 25 12-16"),
            ("On Friday we have practice and a game", "game 12-18 | practice on 12-18"),
            ("I have a game and a test on Friday", "game 12-18 | exams 12-18"),
            ("Tomorrow practice is cancelled and we have a game", "practice off 12-17 | game 12-17"),
            ("Tournament on Saturday at 9am, my knee hurts a bit. Exams next week. I want to get faster and stronger.", "tournament 12-19 09:00 | pain knee little | exams 12-21 | goals acceleration+strength"),
            ("Did legs today, brutal, 1 hour", "workout legs 3 12-16 60 min"),
            ("Practice today was hard, my legs feel heavy", "practice was 3 12-16 | tired legs 2 12-16"),
            ("Game was postponed", "ask new day game"),
            ("Only dumbbells until Sunday", "only dumbbell 12-16 x5"),
            ("Mein Rücken tut nach dem Kreuzheben weh", "pain back some"),
            ("Knie tut seit gestern weh", "pain knee some"),
            ("Ich hab morgen keine Zeit", "day off 12-17"),
            ("Me duele la rodilla", "pain knee some"),
            ("Partido el sábado a las 16h", "game 12-19 16:00"),
            ("膝が痛い", "pain knee some"),
            ("maybe we have practice on Friday", "not used"),
            ("Practice Tuesday or Wednesday", "not used"),
            ("My knee doesn't hurt anymore but my ankle does", "pain ankle some | note painOver"),
            ("Mein Knie tut nicht mehr weh, aber der Rücken schon", "pain back some | note painOver"),
            ("I'm fine", ""),
            ("My shoulder is fine now", "note painOver"),
            ("No soreness today", ""),
            ("I'm not tired at all", ""),
            ("I'm not hurt", "note painOver"),
            ("Coach was mad because we lost 4-2 yesterday", "result loss 12-15 4–2"),
            ("We won the tournament on Sunday", "result win 12-13"),
            ("Won my match 6-4 6-3", "result win 12-16 6–4"),
            ("I ran 5 miles today, easy", "workout miles 1 12-16"),
            ("Went for a run yesterday, 40 min", "workout run 2 12-15 40 min"),
            ("Did 3x10 squats and bench", "workout bench+squats 2 12-16"),
            ("I will do legs tomorrow", "not used"),
            ("Tomorrow I train legs", "not used"),
            ("Morgen Training um 18 Uhr", "practice on 12-17"),
            ("Heute kein Training, stattdessen Gym", "practice off 12-16 | not used"),
            ("We have a game on Sunday but I can't play because of my knee", "remove 12-20 | pain knee some"),
            ("Knee is swollen after the game yesterday", "pain knee lot | pain line"),
            ("I pulled my hamstring in the game yesterday", "pain leg some"),
            ("Hamstring zwickt etwas", "pain leg little"),
            ("My back is killing me after deadlifts", "pain back lot | pain line"),
            ("Shin splints again", "pain leg some"),
            ("My stomach hurts", "pain core some"),
            ("Bauchschmerzen", "pain core some"),
            ("Ich habe Fieber und kann morgen nicht spielen", "sick 12-16 x2 | remove 12-17"),
            ("I threw up this morning", "sick 12-16 x2"),
            ("I feel better but still sick", "sick 12-16 x2"),
            ("Only 20 min today", "time 20 12-16"),
            ("I only have 45 minutes on Thursday and Friday", "time 45 12-17 | time 45 12-18"),
            ("Hotel gym from Friday to Monday", "no gym 12-18 x4"),
            ("No gym until January 4", "no gym 12-16 x20"),
            ("Traveling to Spain Friday to Tuesday", "travel 12-18 x5"),
            ("Urlaub vom 24.12. bis 2.1.", "holiday 12-24 x10"),
            ("Winter break starts Friday", "holiday 12-18 x7"),
            ("Exams next week and the week after", "exams 12-21"),
            ("Klausur am Donnerstag", "exams 12-17"),
            ("Finals week", "exams 12-16"),
            ("I want to jump higher and get stronger", "goals strength+verticalJump"),
            ("Ich will schneller werden und mehr Kraft", "goals acceleration+strength"),
            ("Practice yesterday was easy, mostly shooting", "practice was 1 skill+lowRunning 12-15"),
            ("We did a ton of sprints and my calves are dead", "tired calves 3 12-16 | practice was 3 sprinting 12-16"),
            ("Training war brutal, Beine sind platt", "practice was 3 12-16 | tired legs 3 12-16"),
        ])
    }

    /// Mixed, German, other languages.
    func test16b() {
        check([
            ("Didn't go to practice yesterday", "practice off 12-15"),
            ("I skipped practice today", "practice off 12-16"),
            ("I missed practice yesterday because I was sick", "practice off 12-15 | note sickBefore"),
            ("Season starts January 10", "season in 2027-01-10"),
            ("Saison startet am 10. Januar", "season in 2027-01-10"),
            ("Last game of the season is on Saturday", "season end 12-19 | game 12-19"),
            ("Game day!", "game 12-16"),
            ("Big game tomorrow", "game 12-17"),
            ("Tomorrow is game day", "game 12-17"),
            ("Can you add a game on Saturday at 2?", "game 12-19 14:00"),
            ("Is it bad to train sick?", "question"),
            ("Why am I so tired?", "question"),
            ("Should I train with a headache?", "ask head hit | head line | question"),
            ("What should I do if my chest hurts?", "pain chest lot | EMERGENCY | question"),
            ("Does ice help knee pain?", "question"),
            ("Hello", ""),
            ("asdf qwer", "not used"),
            ("My mom made pasta", "not used"),
            ("Got elbowed in the ribs", "pain core some"),
            ("Hit my knee on the door", "pain knee some"),
            ("I hit a new PR on bench", "workout bench 2 12-16"),
            ("Hit legs yesterday", "workout legs 2 12-15"),
            ("Hit the gym yesterday", "ask what was trained 12-15"),
            ("My arm hit the wall", "pain arm some"),
            ("Kick in the shin at practice", "pain leg some"),
            ("Broke my finger", "pain arm lot | pain line"),
            ("I think my wrist is broken", "pain arm lot | pain line"),
            ("Mein Handgelenk ist gebrochen", "pain arm lot | pain line"),
            ("Asthma attack today", "day off 12-16 | EMERGENCY"),
            ("I was dizzy at practice", "day off 12-16 | EMERGENCY"),
            ("Mir war schwindelig beim Training", "day off 12-16 | EMERGENCY"),
            ("I feel dizzy", "day off 12-16 | EMERGENCY"),
            ("I puked during practice", "sick 12-16 x2"),
            ("Heat at practice, felt like passing out", "day off 12-16 | EMERGENCY"),
            ("I'm dying after that workout", "ask what was trained 12-16"),
            ("This workout killed me", "ask what was trained 12-16"),
            ("I want to die lol after leg day", "TALK"),
            ("I hate myself", "TALK"),
            ("I feel sad all the time", "TALK"),
            ("Ich bin immer traurig", "TALK"), ("I've been sad for weeks", "TALK"), ("I'm sad we lost", "result loss 12-16"),
            ("I'm depressed", "TALK"),
            ("Training am 24. Dezember fällt aus", "practice off 12-24"),
            ("Kein Training am 24.12. und 31.12.", "practice off 12-24 | practice off 12-31"),
            ("Spiel am 3.1. und 10.1.", "game 2027-01-03 | game 2027-01-10"),
            ("Game Jan 3 at 11am", "game 2027-01-03 11:00"),
            ("Tournament December 28-30", "tournament 12-28 | tournament 12-29 | tournament 12-30"),
            ("Tournament Dec 28 to Dec 30", "tournament 12-28 | tournament 12-29 | tournament 12-30"),
            ("Turnier vom 28. bis 30. Dezember", "tournament 12-28 | tournament 12-29 | tournament 12-30"),
            ("Game 7pm tonight", "game 12-16 19:00"),
            ("Spiel heute Abend um 8", "game 12-16 20:00"),
            ("Practice at 6am tomorrow", "practice on 12-17"),
            ("Spiel morgen um 9", "game 12-17 09:00"),
            ("Spiel morgen früh um 9", "game 12-17 09:00"),
            ("Play Lincoln on Friday at 7", "game 12-18 19:00 vs. Lincoln"),
            ("vs Hawks Friday 7pm", "game 12-18 19:00 vs. Hawks"),
            ("Friday: game vs. St. Mary's at 7 p.m.", "game 12-18 19:00 vs. St Mary's"),
            ("Match against Bayern Munich on Saturday, 3pm", "game 12-19 15:00 vs. Bayern Munich"),
            ("We're playing the Hawks tomorrow", "game 12-17 vs. Hawks"),
            ("My game got moved", "ask new day game"),
            ("Game time changed to 5pm Saturday", "move game 12-19 to 12-19 17:00"),
            ("Saturday's game starts at 5 instead of 3", "game 12-19 17:00"),
        ])
    }

    /// Mixed, German, other languages.
    func test16c() {
        check([
            ("Practice every day this week", "practice on 12-16 x5"),
            ("I have practice Monday Wednesday Friday", "practice on 12-16 | practice on 12-18 | practice on 12-21"),
            ("Practice Mon, Wed and Fri", "practice on 12-16 | practice on 12-18 | practice on 12-21"),
            ("Practice is Mondays and Wednesdays at 5", "practice every [2, 4]"),
            ("Training immer dienstags", "practice every [3]"),
            ("No practice on Mondays anymore", "not used"),
            ("100 push-ups done", "push-ups 100 12-16"),
            ("Didn't do push-ups today", "not used"),
            ("I'm on my period", "not used"),
            ("Ich kann nicht mehr", "not used"),
            ("My leg feels numb", "pain leg lot | pain line"),
            ("I can't feel my arm", "pain arm some"),
            ("My knee gave out", "pain knee lot | pain line"),
            ("Knie knackt", "pain knee some"),
            ("My ankle feels weird", "pain ankle some"),
            // For good: the page where it is set, with what was said. Never a change from the words alone.
            ("I joined a gym", "page equipment gym"),
            ("We have a home gym now", "page equipment gym"),
            ("I bought dumbbells", "page equipment dumbbell"),
            ("Ich habe mir Hanteln gekauft", "page equipment dumbbell"),
            ("I don't have a gym anymore", "page equipment"),
            ("I cancelled my gym membership", "page equipment"),
            ("I want to train 3 days a week", "page gym days 3"),
            ("Ich will 3 mal pro Woche trainieren", "page gym days 3"),
            ("I can only train on weekends", "page gym days on 1+7"),
            ("I only lift on mondays and thursdays", "page gym days on 2+5"),
            ("My workouts are too long", "page gym days"),
            ("I want to change my plan", "page gym days"),
            ("I switched to lacrosse", "page sport"),
            ("I also play tennis", "page sport"),
            ("How do I change my sport?", "page sport"),
            ("I hate burpees", "page exercises"),
            ("Can I swap squats for something else", "page exercises"),
            ("Ich hasse Kniebeugen", "page exercises"),
            ("Change my workout to 20 minutes", "time 20 12-16"),
            // One day, pain and team practice stay what they are.
            ("I don't have a gym today", "no gym 12-16"),
            ("I hate squats, my knee hurts", "pain knee some"),
            ("I can't do squats", "not used"),
            ("we only practice 3 times a week", "not used"),
            ("I bought new shoes", "not used"),
            ("I'm nervous about Saturday", "note feeling nervous"),
            ("Season starts on Monday", "season in 12-21"),
            ("Die Saison endet Ende März", "season end 2027-03-22"),
            ("Spiel nächste Woche Freitag um 19 Uhr", "game 12-25 19:00"),
            ("Training Dienstag und Donnerstag fällt aus", "practice off 12-17 | practice off 12-22"),
            ("Kein Spiel am Sonntag", "remove 12-20"),
            ("I have a game next week", "ask which day game of 12-21 x7"),
            ("My race is next week", "ask which day meet of 12-21 x7"),
            ("Tryouts are next week", "ask which day game of 12-21 x7"),
            ("Nächste Woche ist Turnier", "ask which day tournament of 12-21 x7"),
            ("We have a game this weekend at 3pm", "ask which day game 15h of 12-19 x2"),
            ("Two games this weekend", "game 12-19 | game 12-20"),
            ("I have a game this week", "ask which day game of 12-16 x5"),
            ("I have a game next week on Friday", "game 12-25"),
            ("Turnier am Wochenende", "tournament 12-19 | tournament 12-20"),
            ("Tournament this weekend", "tournament 12-19 | tournament 12-20"),
            ("Wir haben 3:1 gewonnen", "result win 12-16 3–1"),
            ("Ich habe am Sonntag gut gespielt", "not used"),
            ("Mein Knie tut beim Laufen weh, Spiel am Samstag", "pain knee some | game 12-19"),
            ("Ich war letzte Woche krank", "note sickBefore"),
            ("Bin wieder gesund", "well again"),
            ("I'm sick until Friday", "sick 12-16 x3"),
            ("Travel Friday until Monday", "travel 12-18 x4"),
            ("Ich habe keine Zeit am Donnerstag", "day off 12-17"),
            ("Brust tut weh", "day off 12-16 | pain chest lot | EMERGENCY"),
            ("Ich bekomme schlecht Luft", "day off 12-16 | EMERGENCY"),
            ("Ich bin im Training umgekippt", "day off 12-16 | EMERGENCY"),
            ("Ich will sterben", "TALK"),
            ("Ich will mich umbringen", "TALK"),
            ("Ich möchte nicht mehr leben", "TALK"),
            ("I don't want to live anymore", "TALK"),
            ("I keep hurting myself", "TALK"),
            ("I feel like hurting myself", "TALK"),
            ("my friend wants to kill himself", "TALK"),
            ("I cut myself on purpose", "TALK"),
            ("my phone died", "not used"),
            ("This hill sprint is killing me", "not used"),
            ("Kopf tut weh nach dem Zusammenstoß", "HEAD | head line"),
            ("Ich habe Kopfweh", "ask head hit | head line"),
            ("My teammate got a concussion", "head line | not used"),
            ("My knee hurts and I have a game on Saturday at 4.30pm", "pain knee some | game 12-19 16:30"),
            ("Next Saturday I have a game at 4.30pm and next Sunday a tournament", "game 12-26 16:30 | tournament 12-27"),
            ("Game on Saturday or Sunday", "not used"),
            ("Kein Schmerz mehr", "note painOver"),
            ("No practice this week", "practice off 12-16 x5"),
            ("No practice next week", "practice off 12-21 x7"),
            ("Kein Training diese Woche", "practice off 12-16 x5"),
            ("Ab Montag wieder Training", "not used"),
            ("Did 50 push-ups", "push-ups 50 12-16"),
            ("Only have dumbbells at home", "only dumbbell 12-16"),
            ("Klausuren nächste Woche, danach Turnier am Samstag", "tournament 12-26 | exams 12-26"),
            ("I lost my shoes", "not used"),
            ("Lost 1-0, played badly, legs dead", "result loss 12-16 1–0 played 2 | tired legs 3 12-16"),
        ])
    }

    /// School finals are exams, a team's finals stay a game; exams that are over end the lighter week.
    func test16f() {
        check([
            ("Finals next week", "exams 12-21"),
            ("I have finals next week", "exams 12-21"),
            ("Finals start Monday", "exams 12-21"),
            ("I've got finals", "exams 12-16"),
            ("It's finals week", "exams 12-16"),
            ("I have finals and my knee hurts", "pain knee some | exams 12-16"),
            ("Ich habe diese Woche viel Schulstress", "exams 12-16"),
            ("The finals are on Saturday", "game 12-19"),
            // Nobody can tell from the words: one question.
            ("I have my finals on Friday", "ask school or sport 12-18"),
            ("I have a final on Friday at 9", "ask school or sport 12-18 9h"),
            ("finals tomorrow", "ask school or sport 12-17"),
            ("I've got finals tomorrow and Friday", "ask school or sport 12-17 12-18"),
            ("I have finals on Friday and my knee hurts", "pain knee some | ask school or sport 12-18"),
            ("I have my math final on Friday", "exams 12-18"),
            ("The finals are on Friday", "game 12-18"),
            ("We have finals on Friday", "game 12-18"),
            ("I have swim finals on Friday", "game 12-18"),
            ("I have the state finals on Friday", "tournament 12-18"),
            ("I have a final against Central on Friday", "game 12-18 vs. Central"),
            ("I have finals on Saturday", "game 12-19"),
            ("My final game is on Friday", "game 12-18"),
            ("Finale am Freitag", "game 12-18"),
            ("We play the finals on Friday", "game 12-18"),
            ("I have finals tomorrow and a game on Saturday", "game 12-19 | ask school or sport 12-17"),
            ("I have a game on Saturday and finals on Friday", "game 12-19 | ask school or sport 12-18"),
            ("I have midterms tomorrow and a game on Saturday", "exams 12-17 | game 12-19"),
            ("We have prelims on Friday and finals on Saturday", "meet 12-18 | game 12-19"),
            ("prelims are Thursday and finals are Friday", "meet 12-17 | game 12-18"),
            ("race prelims and finals on Saturday", "meet 12-19"),
            // A student's week: exams by their names, PE is no foot, and what is still to come is no finished workout.
            ("I have SATs on Saturday", "exams 12-19"),
            ("I have the ACT on Saturday", "exams 12-19"),
            ("I sat on the bench on Saturday", "note feeling setback"),
            ("I have PE today", "not used"),
            ("In PE I hurt my knee", "pain knee some"),
            ("dor no pe", "pain ankle some"),
            ("I only played 10 minutes today", "not used"),
            ("I have open gym tonight", "not used"),
            ("We have lifting with the team on Monday", "team lift 12-21"),
            ("I have leg day today", "not used"),
            ("I got a lift in today", "ask what was trained 12-16"),
            // Practice off for a while: as long as they said, and back on the day they named.
            ("No practice until Monday", "practice off 12-16 x5"),
            ("No practice until after Friday", "practice off 12-16 x3"),
            ("Practice is off until after Christmas", "practice off 12-16 x22"),
            ("No practice for two weeks", "practice off 12-16 x14"),
            ("Kein Training für zwei Wochen", "practice off 12-16 x14"),
            ("No practice over winter break", "not used"),
            ("Kein Training in den Ferien", "not used"),
            ("No gym for two weeks", "no gym 12-16 x14"),
            ("I've been sick for two weeks", "sick 12-16 x2"),
            ("I'm on vacation for two weeks", "holiday 12-16 x14"),
            // Free from school isn't a day without training.
            ("I have a day off school tomorrow", "not used"),
            ("I have a day off tomorrow", "day off 12-17"),
            ("I pulled an all-nighter", "note slept(hours: nil)"),
            ("I was up all night studying", "note slept(hours: nil)"),
            ("We have finals on Saturday against Central", "game 12-19 vs. Central"),
            ("I have swim finals tonight", "game 12-16"),
            ("We're in the finals next week", "not used"),
            ("We made the finals", "not used"),
            ("The finals are over", "not used"),
            ("Exams are over", "exams over 12-16"),
            ("I'm done with finals", "exams over 12-16"),
            ("Finals week is over", "exams over 12-16"),
            ("I finally finished my exams", "exams over 12-16"),
            ("No more exams", "exams over 12-16"),
            ("Prüfungen sind vorbei", "exams over 12-16"),
            ("Keine Klausuren mehr", "exams over 12-16"),
            ("No exams next week", "exams over 12-21"),
            ("Keine Klausuren nächste Woche", "exams over 12-21"),
            ("Exams are almost over", "not used"),
            ("Exams are over on Friday", "not used"),
            ("When exams are over I want to lift more", "goals strength"),
            ("Are exams over?", "question"),
            ("Exams are over but I'm sick", "exams over 12-16 | sick 12-16 x2"),
            ("Exams are over and my knee hurts", "exams over 12-16 | pain knee some"),
            ("Exams next week, finals are over", "not used"),
            ("Busy until exams are over", "not used"),
            ("No exams this week but next week", "not used"),
            ("No exams next week after all", "exams over 12-21"),
            ("Exams are done, finally back to training", "exams over 12-16 | not used"),
            ("Two weeks of exams are over", "exams over 12-16"),
            ("Exams next week", "exams 12-21"),
            ("I failed my exams", "not used"),
            ("Training fertig, Klausuren nächste Woche", "exams 12-21"),
            ("I have finals on Friday", "ask school or sport 12-18"),
            ("My finals are on Friday", "ask school or sport 12-18"),
            ("I have finals tomorrow", "ask school or sport 12-17"),
        ])
    }

    /// Mixed, German, other languages.
    /// Coming home ends the days away and never books new ones; a gym that closes early is still open; a film session is no practice.
    func test16e() {
        check([
            ("I'm back from my trip", "back home"),
            ("We're back from vacation", "back home"),
            ("I got back from holiday yesterday", "back home"),
            ("Vacation is over", "back home"),
            ("Spring break is over", "back home"),
            ("I'm home again", "back home"),
            ("Back in town", "back home"),
            ("I'm not on vacation anymore", "back home"),
            ("I'm back", "back home"),
            ("We're back home and I have 30 minutes", "back home | time 30 12-16"),
            ("Bin zurück aus dem Urlaub", "back home"),
            ("Ich bin wieder zuhause", "back home"),
            ("Urlaub ist vorbei", "back home"),
            ("Nicht mehr im Urlaub", "back home"),
            ("I come back from vacation on Sunday", "not used"),
            ("When I'm back from vacation I want to get stronger", "goals strength"),
            ("Komme Sonntag aus dem Urlaub zurück", "not used"),
            ("I'm back from vacation but sick", "sick 12-16 x2"),
            ("I'm back but still sick", "sick 12-16 x2"),
            ("I'm back from the flu", "well again"),
            ("I'm back from being sick and my knee hurts", "well again | pain knee some"),
            ("I'm on vacation, back on Sunday", "holiday 12-16 x5"),
            ("I'm away, back tomorrow", "travel 12-16 x2"),
            ("I'm away Friday, home Sunday", "travel 12-18 x3"),
            ("I'm on vacation and come back Monday", "holiday 12-16 x6"),
            ("Bin im Urlaub, komme Sonntag zurück", "holiday 12-16 x5"),
            ("Bin weg, morgen wieder da", "travel 12-16 x2"),
            ("I'm on vacation until Sunday, back Monday", "holiday 12-16 x5"),
            ("I'm away from home on Sunday", "travel 12-20"),
            ("I'm travelling home on Friday", "travel 12-18"),
            ("I'm back in the gym today", "ask what was trained 12-16"),
            ("I'm going back to the gym tomorrow", "not used"),
            ("Did back and biceps", "workout back+biceps 2 12-16"),
            ("My back hurts", "pain back some"),
            ("Back pain", "pain back some"),
            ("Back squats felt heavy", "not used"),
            ("Gym closes at 9 tomorrow", "ask minutes 12-17"),
            ("The gym closes at 9 tonight", "ask minutes 12-16"),
            ("Gym macht um 20 Uhr zu", "ask minutes 12-16"),
            ("Gym closed until Monday", "no gym 12-16 x6"),
            ("We watched film instead of practice yesterday", "practice off 12-15"),
            ("Team dinner instead of practice on Thursday", "practice off 12-17"),
            ("Videoanalyse statt Training", "practice off 12-16"),
        ])
    }

    func test16d() {
        check([
            ("We lost", "result loss 12-16"),
            ("Unentschieden 2:2", "result draw 12-16 2–2"),
            ("First place at the meet yesterday", "result placed 12-15 place 1"),
            ("I ran a 5k race yesterday and came 3rd", "result placed 12-15 place 3 | workout 5k 2 12-15"),
            ("Practice was light today, mostly shooting", "practice was 1 skill+lowRunning 12-16"),
            ("Praktisch nichts passiert", "not used"),
            ("Gym closed until Monday", "no gym 12-16 x6"),
            ("Fitnessstudio zu bis Montag", "no gym 12-16 x6"),
            ("Flying to Berlin tomorrow, back Sunday", "travel 12-17 x4"),
            ("Ich fahre morgen weg, zurück am Sonntag", "travel 12-17 x4"),
            ("Preseason starts next Monday, season January 20", "season pre 12-21 | season in 2027-01-20"),
            ("Trainingslager vom 2.1. bis 6.1.", "season pre 2027-01-02"),
            ("game on 24.11.", "game 2027-11-24"),
            ("Game 24 November at 15:00", "game 2027-11-24 15:00"),
            ("At 4.30 on Saturday we play Central", "game 12-19 16:30 vs. Central"),
            ("Race on Sunday at 9.15 am", "meet 12-20 09:15"),
            ("Spiel am Sonntag um 9.15", "game 12-20 09:15"),
            ("I have a meet on the 20th", "meet 12-20"),
            ("Mir geht es nicht gut", "sick 12-16 x2"),
            ("Ich fühle mich schlapp", "ask what is tired 2"),
            ("Beine schwer", "tired legs 2 12-16"),
            ("Training war zu hart, mein Rücken tut weh", "practice was 3 12-16 | pain back some"),
            ("My groin feels tight", "tired hips 2 12-16"),
            ("Ellbogen schmerzt etwas", "pain arm little"),
            ("Umgeknickt beim Training", "ask where it hurts some | pain line"),
            ("I twisted my ankle, can't walk", "pain ankle lot | pain line"),
            ("Wadenkrampf im Spiel gestern", "pain leg some"),
        ])
    }

    /// One line per message: "game 12-19 16:00 vs. Central | tired legs 3 | ask pain".
    static func compact(_ r: TellParser.Result, _ calendar: Calendar) -> String {
        func d(_ date: Date, _ time: Bool = false) -> String {
            let c = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            func two(_ n: Int?) -> String { (n ?? 0) < 10 ? "0\(n ?? 0)" : "\(n ?? 0)" }
            return (c.year == 2026 ? "" : "\(c.year ?? 0)-") + two(c.month) + "-" + two(c.day) + (time ? " " + two(c.hour) + ":" + two(c.minute) : "")
        }
        func n(_ days: Int) -> String { days == 1 ? "" : " x\(days)" }
        var out = r.moves.map { ("move \($0.kind.rawValue) \($0.from.map { d($0) } ?? "next")\($0.fromDays > 1 ? n($0.fromDays) : "") to \(d($0.to, $0.hasTime))\(n($0.days))") }
        out += r.off.map { "off next \($0.kind.rawValue)" }
        out += r.proposals.map { proposal in
            switch proposal {
            case .competition(let date, let kind, let note, let time): return "\(kind.rawValue) \(d(date, time))" + (note.map { " " + $0 } ?? "")
            case .pain(let areas, let level): return "pain \(areas.joined(separator: "+")) \(level)"
            case .headKnock: return "HEAD"
            case .examWeek(let date): return "exams \(d(date))"
            case .examsOver(let date): return "exams over \(d(date))"
            case .dayStatus(let status, let from, let days): return "\(status) \(d(from))\(n(days))"
            case .noGym(let from, let days): return "no gym \(d(from))\(n(days))"
            case .practice(let from, let days, let on): return "practice \(on ? "on" : "off") \(d(from))\(n(days))"
            case .practiceDays(let days): return "practice every \(days)"
            case .teamLifts(let days): return "team lift every \(days)"
            case .teamLift(let day): return "team lift \(d(day))"
            case .practiceAhead(let day, let hard): return "\(hard ? "hard" : "light") practice \(d(day))"
            case .goals(let goals): return "goals \(goals.joined(separator: "+"))"
            case .season(let part, let from): return "season \(part) \(d(from))"
            case .fatigue(let day, let regions, let level): return "tired \(regions.joined(separator: "+")) \(level) \(d(day))"
            case .fatigueOver(let regions): return "not tired \(regions.joined(separator: "+"))"
            case .training(let day, let what, let level): return "practice was \(level)\(what.isEmpty ? "" : " " + what.joined(separator: "+")) \(d(day))"
            case .gameReport(let day, let what, let level): return "game was \(level)\(what.isEmpty ? "" : " " + what.joined(separator: "+")) \(d(day))"
            case .workout(let day, _, _, let names, let level, let minutes): return "workout \(names.joined(separator: "+")) \(level) \(d(day))" + (minutes.map { " \($0) min" } ?? "")
            case .equipment(let from, let days, let tags): return "only \(tags.joined(separator: "+")) \(d(from))\(n(days))"
            case .time(let day, let minutes): return "time \(minutes) \(d(day))"
            case .result(let day, let outcome, let score, let place, let rating): return "result \(outcome) \(d(day))" + (score.map { " " + $0 } ?? "") + (place.map { " place \($0)" } ?? "") + (rating.map { " played \($0)" } ?? "")
            case .busy(let from, let days): return "day off \(d(from))\(n(days))"
            case .focus(let day, let focus): return "train \(focus.rawValue) \(d(day))"
            case .pushUps(let day, let count): return "push-ups \(count) \(d(day))"
            case .competitionOff(let date): return "remove \(d(date))"
            case .wellAgain: return "well again"
            case .backHome: return "back home"
            }
        }
        out += r.asks.map { ask in
            switch ask {
            case .painPlace(let level): return "ask where it hurts \(level)"
            case .tiredPlace(_, let level): return "ask what is tired \(level)"
            case .gameDay(let kind, let note, let hour, _, let among): return "ask which day \(kind.rawValue)" + (note.map { " " + $0 } ?? "") + (hour.map { " \($0)h" } ?? "") + (among.isEmpty ? "" : " of \(d(among[0])) x\(among.count)")
            case .seasonDay(let part): return "ask when season \(part)"
            case .headHit: return "ask head hit"
            case .finals(let days, _, let hour, _): return "ask school or sport " + days.map { d($0) }.joined(separator: " ") + (hour.map { " \($0)h" } ?? "")
            case .lessToday(let day): return "ask what would help \(d(day))"
            }
        }
        out += r.needs.map { need in
            switch need.kind {
            case .newGameDay: return "ask new day \(need.competition.rawValue)" + (need.day.map { " from " + d($0) } ?? "")
            case .whatWasTrained: return "ask what was trained \(need.day.map { d($0) } ?? "")" + (need.level.map { " level \($0)" } ?? "")
            case .minutesNow: return "ask minutes \(need.day.map { d($0) } ?? "")"
            }
        }
        if r.undo { out.append("undo") }
        if let to = r.redirect?.to { out.append("meant \(d(to))") }
        out += r.notes.map { note in switch note {
        case .easyMovement: "note easy movement"
        case .lasting(.teamLift): "page practice days"
        case .feeling(let feeling): "note feeling \(feeling.rawValue)"
        case .lasting(.equipment(let gym, let adds)): "page equipment" + (gym ? " gym" : "") + adds.map { " " + $0 }.joined()
        case .lasting(.gymDays(let count, let days)): "page gym days" + (count.map { " \($0)" } ?? "") + (days.isEmpty ? "" : " on " + days.map(String.init).joined(separator: "+"))
        case .lasting(.sport): "page sport"
        case .lasting(.exercises): "page exercises"
        case .competitionBefore(let days): "over game " + days.map { d($0) }.joined(separator: " ")
        default: "note \(note)"
        } }
        if r.support { out.append("TALK") }
        if r.emergency { out.append("EMERGENCY") } else if r.safety == TellSafety.head { out.append("head line") } else if r.safety != nil { out.append("pain line") }
        if !r.questions.isEmpty { out.append("question") }
        switch r.plan {
        case .day(let day): out.append("plan \(d(day))")
        case .next(let kind): out.append("next \(kind.rawValue)")
        case .week: out.append("plan week")
        case .why: out.append("plan why")
        case nil: break
        }
        if !r.unread.isEmpty { out.append("not used") }
        return out.joined(separator: " | ")
    }
}
