import Foundation

// The new titles and first sentences for the 91 full lessons (#40, F221, decision 15), in one additive file. The lesson pack
// itself stays as it is: older versions of the app read the same file, and a lesson keeps its id, its text and its history.
//
// A title and an answer are drafts until somebody has compared them with their lesson. Only a row that says `checked` (the
// default here, `checked: false` for the others) is ever shown, and only over the revision it was compared with. The first
// comparison was made by Claude on 2026-12-23; four sentences were rewritten and compared again on 2026-12-28 (lessons-to-check.md).

/// One lesson's new title, the sentence that answers it, and which of its own paragraphs belong to the short part.
public struct CampusAnswer: Sendable, Hashable {
    public let id: String
    /// The lesson revision these words and block numbers belong to. Another revision shows the lesson as it was written.
    public let revision: Int
    public let title: String
    public let answer: String
    /// The paragraph that says the most right after the answer, chosen by hand (block number).
    public let short: Int
    /// Paragraphs about pain, illness or talking to somebody: never folded.
    public let open: [Int]
    /// The lesson's last question is about something that hurts or feels wrong: it stays in the short part too.
    public let painQuestion: Bool
    public let checked: Bool

    init(_ id: String, _ revision: Int, _ title: String, _ answer: String, short: Int, open: [Int] = [],
         painQuestion: Bool = false, checked: Bool = true) {
        self.id = id
        self.revision = revision
        self.title = title
        self.answer = answer
        self.short = short
        self.open = open
        self.painQuestion = painQuestion
        self.checked = checked
    }
}

public enum CampusAnswers {
    /// The row that goes with this lesson as the app has it; nil for another revision.
    public static func row(_ id: String, revision: Int) -> CampusAnswer? { byID[id].flatMap { $0.revision == revision ? $0 : nil } }

    static let byID: [String: CampusAnswer] = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

    static let all: [CampusAnswer] = [
        CampusAnswer("adaptation", 2, "When do you actually get fitter?",
                     "Not while you train. Training makes you tired. The days and weeks after make you better.", short: 1),
        CampusAnswer("tr-practice-counts", 1, "Why practice counts as training",
                     "Your sport already trains you. ATHLE adds what's missing.", short: 2),
        CampusAnswer("ts-specificity", 2, "Does lifting make you better at your sport?",
                     "It makes you stronger. Timing, reading and deciding you only learn in your sport.", short: 7),
        CampusAnswer("ts-power", 2, "Why jumps and sprints need long breaks",
                     "Because only a fresh try is a fast one, and fast is what you're training.", short: 1),
        CampusAnswer("ts-sets-reps", 3, "When should you stop a set?",
                     "With a couple of good reps still left in you. That's on purpose.", short: 1),
        CampusAnswer("ts-more-less", 2, "When to add weight",
                     "When your form holds, you've recovered, and your week has room for it.", short: 1),
        CampusAnswer("ts-in-season", 2, "Why you train less before a big game",
                     "Less work lets the tiredness go. A little hard work keeps the strength you built.", short: 1),
        CampusAnswer("ts-variation", 1, "When to change your exercises",
                     "When there's a reason. If everything changes every day, you can't see yourself get better.", short: 1),
        CampusAnswer("ts-testing-noise", 1, "What one test can tell you",
                     "Not much by itself. A change you can trust shows up again.", short: 1),
        CampusAnswer("ts-acceleration", 2, "Fast start or top speed?",
                     "They are two different things, and you train them differently.", short: 1, open: [7]),
        CampusAnswer("ts-conditioning", 2, "What is conditioning good for?",
                     "It fills what your sport doesn't give you. First the job, then how hard.", short: 4),
        CampusAnswer("am-deceleration", 2, "How to stop and turn well",
                     "Stopping, turning and reacting are three skills. You can practise each one.", short: 1, painQuestion: true),
        CampusAnswer("tr-prevention-programs", 2, "Can exercises prevent injuries?",
                     "They lower the odds in a group. They can't promise that you never get hurt.", short: 1),
        CampusAnswer("landing", 2, "How to land well",
                     "Land with control first. Then jump more.", short: 1),
        CampusAnswer("am-mobility-stability", 2, "Do you need to be flexible?",
                     "Only as much as your sport asks for, and with control.", short: 1),
        CampusAnswer("am-single-leg", 1, "Why train one leg at a time?",
                     "Because in most sports you run, cut and land on one leg at a time.", short: 1, painQuestion: true),
        CampusAnswer("am-trunk", 1, "What is your core for?",
                     "It links your legs and arms, and often its job is to not move.", short: 1),
        CampusAnswer("am-patterns", 2, "The ways your body moves",
                     "Most exercises are versions of a few movements.", short: 1),
        CampusAnswer("am-muscles", 2, "Muscles work as a team",
                     "No exercise belongs to one muscle. A squat uses almost all of you.", short: 2),
        CampusAnswer("am-squat-hinge", 2, "What makes a good squat?",
                     "One you control, the same way, rep after rep. It needn't look like anyone else's.", short: 2),
        CampusAnswer("am-hinge", 1, "How to bend at the hips",
                     "Push your hips back, keep your back long, bend your knees only a little.", short: 1),
        CampusAnswer("am-push-pull", 2, "Why push and pull belong together",
                     "They work opposite sides of your shoulder. It needs both.", short: 3),
        CampusAnswer("tr-growth-spurts", 2, "Training while you're growing",
                     "If a skill suddenly feels strange, that's common while you grow. Give it time.", short: 1, open: [6], painQuestion: true),
        CampusAnswer("feedback", 2, "How to fix one thing at a time",
                     "Look once, change one thing, look again.", short: 2, open: [7]),
        CampusAnswer("iq-decide-first", 1, "Was it a good decision or good luck?",
                     "Judge a decision by what you could know before it, not by how it ended.", short: 1),
        CampusAnswer("iq-attack-defend", 1, "What to do when the ball changes hands",
                     "With the ball: where is the space? Without it: where is the danger?", short: 1),
        CampusAnswer("iq-pacing", 1, "How fast should you start?",
                     "At the pace you planned, not the pace of whoever starts fastest.", short: 1),
        CampusAnswer("iq-practice-transfer", 1, "How drills help in a real game",
                     "They help most when you have to react to something, as in a game.", short: 2),
        CampusAnswer("iq-anticipation", 1, "How to see it coming",
                     "Read the signs early, and be ready to be wrong.", short: 1),
        CampusAnswer("iq-rules", 1, "How to check a rule",
                     "Look in your sport's current rulebook, or ask your coach or an official.", short: 2),
        CampusAnswer("game-plan", 2, "How to make a game plan",
                     "Keep it short and make it fit your position. Then you remember it under pressure.", short: 2),
        CampusAnswer("reading", 2, "Look before the ball comes",
                     "One look a second earlier, and your first touch already has a plan.", short: 1),
        CampusAnswer("positioning", 2, "What's your job in your position?",
                     "Each position looks at other things first. Know yours, then follow your team's plan.", short: 2),
        CampusAnswer("sr-how-much", 2, "How much sleep do you need?",
                     "Enough to feel rested on most days. You can't force it, but you can make room for it.", short: 1),
        CampusAnswer("sr-night-before", 1, "Can't sleep before a big game?",
                     "That's common. Write down tomorrow's plan, so your head has less to do in bed.", short: 2),
        CampusAnswer("sr-consistency", 2, "Does it matter when you go to bed?",
                     "Yes, about the same time on most nights helps. One late night doesn't undo it.", short: 1),
        CampusAnswer("sr-naps", 2, "Do naps help?",
                     "They can, after a short night or on a long day. A late nap can cost you the next night.", short: 1),
        CampusAnswer("sr-travel", 2, "How to sleep away from home",
                     "Bring what helps you sleep, and ask early about rooms and lights-out.", short: 4),
        CampusAnswer("sr-school-stress", 2, "Early school, late practice: what can you change?",
                     "Small things you can change yourself. For the rest, ask a coach, teacher or parent.", short: 1),
        CampusAnswer("sr-downshift", 2, "How to switch off",
                     "Do something just because you like it. That counts as recovery too.", short: 1),
        CampusAnswer("rest-days", 2, "Why rest days are training too",
                     "Rest is when your body catches up. You don't have to earn it.", short: 1),
        CampusAnswer("ts-soreness", 2, "Do you need to be sore?",
                     "No. Being sore mostly means your body did something new.", short: 1, open: [6], painQuestion: true),
        CampusAnswer("rc-cold-water", 2, "Do ice baths work?",
                     "They may make you less sore. Right after every strength workout, they may cost you some gains.", short: 5),
        CampusAnswer("bs-hrv", 2, "What is HRV?",
                     "How much the time between your heartbeats changes. Only compare it with yourself.", short: 2),
        CampusAnswer("bs-resting-hr", 2, "What your resting heart rate tells you",
                     "That something changed, not what. One reading is a question, not an answer.", short: 2, painQuestion: true),
        CampusAnswer("bs-sleep-stages", 1, "Can your watch see deep sleep?",
                     "It can only guess. Your sleep time and how you feel tell you more.", short: 1),
        CampusAnswer("bs-trends", 2, "One reading or many?",
                     "Many. One night is a single piece of information.", short: 2),
        CampusAnswer("bs-recovery-strain", 2, "Recovery: what the number means",
                     "How this morning compares with your own normal. Pain and how you feel come first.", short: 1, open: [8], painQuestion: true),
        CampusAnswer("healthy-data", 2, "You're allowed to stop measuring",
                     "If a number makes you worried instead of clear, you can leave it out.", short: 1),
        CampusAnswer("dg-attention", 2, "How to focus with a phone around",
                     "Decide on purpose when it's on and when it's away. You don't have to give it up.", short: 1),
        CampusAnswer("dg-study-recall", 1, "A better way to study",
                     "Close the notes and say it from memory. Then check.", short: 1),
        CampusAnswer("dg-feeds", 1, "Seen it everywhere. Is it true?",
                     "Not because you saw it often. Ten copies of one post are still one source.", short: 1),
        CampusAnswer("dg-before-games", 2, "Put the phone away before a game?",
                     "Pick a time you can keep, and make sure family can still reach you.", short: 3),
        CampusAnswer("dg-switching", 1, "Can you do two things at once?",
                     "Music and an easy jog, yes. A chat while your coach explains, no.", short: 1),
        CampusAnswer("dg-notifications", 2, "Which notifications do you need?",
                     "The people who may need you now. Most of the rest can wait.", short: 1),
        CampusAnswer("dg-comparison", 2, "Their highlight, your whole week",
                     "A perfect clip leaves out the failed tries. Compare yourself with your own last season.", short: 1),
        CampusAnswer("dg-sleep", 2, "Why your phone can keep you awake",
                     "It takes time, keeps your head busy and is bright. Change one of them.", short: 1),
        CampusAnswer("ps-reset", 2, "Shake off a mistake",
                     "The mistake already happened. Your next job hasn't.", short: 2),
        CampusAnswer("confidence", 2, "How to feel ready when you're not sure",
                     "Think of what you've practised. You don't need to know that you'll win.", short: 2, open: [5, 7]),
        CampusAnswer("ps-identity", 2, "You are more than your sport",
                     "A result tells you about one day. It doesn't decide what you're worth.", short: 2),
        CampusAnswer("ps-control", 1, "What can you control?",
                     "Your preparation and your questions. Not the list, the referee or the result.", short: 1),
        CampusAnswer("ps-breathing", 1, "Can breathing calm you down?",
                     "One slow breath helps some people. If you feel dizzy, stop and breathe normally.", short: 1, open: [8]),
        CampusAnswer("ps-acceptance", 1, "You don't have to believe every thought",
                     "\"What if I mess up?\" is a thought, not an order. You can still play.", short: 1, open: [4]),
        CampusAnswer("ps-pressure-others", 1, "When others expect a lot",
                     "Their hopes can stay theirs. How you play your sport is yours.", short: 1, open: [4]),
        CampusAnswer("teammates", 2, "How to be a good teammate",
                     "Say what you saw, what it did, and what you'd like. Then listen.", short: 2, open: [5]),
        CampusAnswer("ps-burnout", 1, "Tired of your sport? Signs to notice",
                     "Being worn out isn't weakness. Notice what changed, and talk to someone you trust.", short: 1, open: [2, 5, 6]),
        CampusAnswer("ps-bad-games", 2, "What to do after a bad game",
                     "Wait a bit. Then ask what one or two things you can work on.", short: 2),
        CampusAnswer("ps-self-talk", 2, "What to say to yourself",
                     "Say what to do, not what to avoid. \"Soft hands\" beats \"don't miss\".", short: 1),
        CampusAnswer("ps-imagery", 2, "Practise in your head",
                     "Run through one skill in your head, step by step. It adds to real reps, it doesn't replace them.", short: 1, open: [6]),
        CampusAnswer("ps-routines", 2, "Build a routine before you start",
                     "The same few small things each time give your head a job.", short: 1),
        CampusAnswer("ps-perfectionism", 2, "High standards without the fear",
                     "Aim high on things you control, and leave room for mistakes.", short: 5, open: [7]),
        CampusAnswer("ps-goals", 2, "From a big goal to the next play",
                     "Keep the big goal. In the game, think of one or two words that tell you what to do.", short: 3),
        CampusAnswer("ps-focus", 2, "How to stay focused in a big moment",
                     "Pick one useful thing to look at. Come back to it when you drift.", short: 1),
        CampusAnswer("ps-keep-it-fun", 2, "When it stops being fun",
                     "That can change, and it's no failure. You may ask why and change something.", short: 1, open: [3]),
        CampusAnswer("coach", 2, "How to talk with your coach",
                     "Ask what \"try harder\" means in this one movement. Then you can practise it.", short: 1, open: [6]),
        CampusAnswer("leadership", 2, "What does a leader do?",
                     "Be someone others can rely on. You don't need the armband or a loud voice.", short: 1),
        CampusAnswer("sc-future-self", 1, "Who do you want to be?",
                     "You don't have to know. One small step this week is enough.", short: 2),
        CampusAnswer("sc-discipline", 1, "Discipline without punishment",
                     "Doing less can be the disciplined choice, when it has a reason.", short: 2, open: [4]),
        CampusAnswer("sc-wish-plan", 1, "Turn a wish into a plan",
                     "Tie it to a moment you'll notice: \"After school, I pack my bag.\"", short: 1),
        CampusAnswer("sc-read-claims", 1, "Can you trust that chart?",
                     "First ask what the numbers measured. \"Not proven\" isn't the same as \"doesn't work\".", short: 3),
        CampusAnswer("sc-learn-to-learn", 1, "How learning works",
                     "Reading it again feels like learning. Saying it without looking is the real test.", short: 1),
        CampusAnswer("sc-change-mind", 1, "Changing your mind is a skill",
                     "It is, if there's a new reason. If it's only pressure, that's giving in.", short: 2),
        CampusAnswer("sc-responsibility", 1, "What is your part, and what isn't?",
                     "Your warm-up is yours. The referee's calls aren't. Some things you share.", short: 1, open: [5]),
        CampusAnswer("sc-beginner", 1, "Being a beginner again",
                     "Ask early. Your coach can see what you can't see yet.", short: 2),
        CampusAnswer("sc-transitions", 1, "When something ends",
                     "What you learned comes with you: fitness, coordination, how you handle nerves.", short: 2),
        CampusAnswer("sc-success", 1, "What does success mean to you?",
                     "Ask yourself: would this still matter if nobody saw it?", short: 1),
        CampusAnswer("years", 2, "How long does progress take?",
                     "Years, and that's normal. Patience also means knowing when the plan needs a change.", short: 1),
        CampusAnswer("balance", 2, "Sport, school and everything else",
                     "Every yes costs time for something else. Choose it on purpose.", short: 1),
        CampusAnswer("sc-low-energy", 1, "No energy? The smallest useful step",
                     "Pack your bag, or do the warm-up and then decide. Sick? Rest. Something hurts? Stop and get it checked.", short: 2, open: [1], painQuestion: true),
        CampusAnswer("sc-ask-why", 1, "How to ask your coach why",
                     "Calmly, and best in private. If something hurts, stop first and ask later.", short: 1, open: [3]),
        CampusAnswer("sc-influencers", 1, "Can you trust that influencer?",
                     "Check what they know and what they sell. Followers prove nothing.", short: 1, open: [8]),
    ]

    // MARK: Written for the short part

    /// A short paragraph instead of the lesson's own (which then stands in the rest).
    static let paragraphs: [String: String] = [
        "adaptation": "A workout tells your body: that was hard. While you recover, the body answers a little. One workout does little. Many, with rest between them, add up.",
        "sr-how-much": "Make room when the evening winds down and the screen goes off. If your schedule makes that impossible, tell a coach or a parent. It isn't your fault.",
        "ps-reset": "Say what happened in plain words. Take one breath if it helps. Look at something that matters now: your spot, a target, a teammate. Pick one thing to do. Practise this in training first.",
        "tr-practice-counts": "One practice is all sprints. Another is slow and technical. The word practice doesn't say which. So tell ATHLE how it was, and it won't make you do the same work twice.",
        "ts-soreness": "Do it again and you get less sore, even while you keep getting stronger. Better signs: you lift a little more, or the same workout feels easier.",
        "bs-recovery-strain": "It compares this morning with your own normal: your sleep, your heart and your check-in. An ordinary day is about 66 %, so OK is fine. Low? Say how you feel in your check-in. The number alone doesn't decide your workout.",
    ]

    /// The first five lessons ask their question in plain words, with three answers and a reason for each.
    static let questions: [String: CampusScenarioNode] = [
        "adaptation": question("You feel wrecked after a hard workout. A teammate says that proves it worked.", [
            ("It was hard. If it worked shows over weeks.", .best, "appropriate", "Yes. Tired is the price. Getting better is slower."),
            ("I'll train hard again today.", .moreInfo, "misconception", "Better not. Hard on top of tired costs more and builds no more."),
            ("I'll say it in my check-in.", .reasonable, "reasonable_alternative", "Good habit. Your plan can ease today. It still doesn't prove the workout worked."),
        ]),
        "sr-how-much": question("You wake up after a bad night. What helps most?", [
            ("Check my sleep stages.", .moreInfo, "misconception", "That mostly feeds worry. Those numbers are rough."),
            ("Say it in my check-in and warm up as always.", .best, "appropriate", "Yes. Your plan gets what it needs."),
            ("Go to bed at six to catch up.", .moreInfo, "misconception", "You can't force sleep. Your usual bedtime does more."),
        ]),
        "ps-reset": question("You lose the ball. Which thought helps?", [
            ("Don't mess up again.", .moreInfo, "misconception", "It keeps you on the thing you fear."),
            ("I'm the best player here.", .moreInfo, "misconception", "Hard to believe right now, and it names no job."),
            ("Find the player I guard.", .best, "appropriate", "Yes. It points to the next job. In your sport the words will be different."),
        ]),
        "tr-practice-counts": question("Your plan has intervals, but practice was full of running. What now?", [
            ("Do both.", .moreInfo, "misconception", "The same work twice only makes you more tired."),
            ("Tell ATHLE how practice was.", .best, "appropriate", "Yes. Your plan can only use what it knows."),
            ("Do the intervals, just shorter.", .moreInfo, "misconception", "Still the same work again. Say how practice was first."),
        ]),
        "ts-soreness": question("Same leg workout as last week, barely sore. What does that tell you?", [
            ("My body is getting used to it.", .best, "appropriate", "Yes. Progress shows in what you can do."),
            ("It didn't work. Make it much harder.", .moreInfo, "misconception", "Chasing soreness leaves you flat for practice."),
            ("I need new exercises, so I get sore again.", .moreInfo, "misconception", "New exercises make you sore. That isn't the same as getting better."),
        ]),
    ]

    private static func question(_ prompt: String, _ choices: [(String, CampusScenarioChoice.Verdict, String, String)]) -> CampusScenarioNode {
        CampusScenarioNode(id: "a", prompt: prompt, next: nil,
                           choices: choices.map { CampusScenarioChoice(text: $0.0, verdict: $0.1, why: $0.3, kind: $0.2) })
    }

    /// A second answer that sounds right, where the lesson's own question has only one wrong one (F208).
    static let thirdChoice: [String: CampusScenarioChoice] = [
        "ts-specificity": CampusScenarioChoice(text: "How heavy the weights should be.", verdict: .moreInfo,
                                               why: "First ask if it fits the day. Then how heavy.", kind: "misconception"),
        "am-mobility-stability": CampusScenarioChoice(text: "Whether they stretch every day.", verdict: .moreInfo,
                                                      why: "Stretching can give more range. It still doesn't say who plays better.", kind: "misconception"),
        "bs-hrv": CampusScenarioChoice(text: "Their watch is better, so their number is the right one.", verdict: .moreInfo,
                                       why: "Watches measure differently. That's one more reason not to compare.", kind: "misconception"),
        "dg-sleep": CampusScenarioChoice(text: "Light and time.", verdict: .moreInfo,
                                         why: "You still scrolled past midnight, so the time is the same.", kind: "misconception"),
        "game-plan": CampusScenarioChoice(text: "Put the eight in order and keep them all.", verdict: .moreInfo,
                                          why: "In order is better. Eight is still too many to remember when you're tired.", kind: "misconception"),
    ]

    /// The last line of the first five.
    static let closings: [String: String] = [
        "tr-practice-counts": "Something hurts? Stop. That comes first.",
    ]

    /// Small, only from 13 to 18, under the answer. From 19 on no number, until a checked adult source is in the lesson.
    static let teenNotes: [String: String] = [
        "sr-how-much": "Ages 13 to 18: 8 to 10 hours. American Academy of Sleep Medicine.",
    ]

    /// The plain line of the research blocks that had none ("lesson#block").
    static let plainLines: [String: String] = [
        "confidence#5": "Worry that keeps going and gets in the way of your days needs more than a lesson. Get help from someone trained for it.",
        "ps-identity#4": "Good youth sport makes room for health, school and friends too.",
        "sr-how-much#2": "Sleep doctors recommend 8 to 10 hours for ages 13 to 18. One hard night doesn't decide your game.",
        "ps-burnout#5": "Mental health deserves proper help. This lesson can't tell you whether it's burnout, depression or something else.",
        "years#3": "Broad skills, small steps and good support come first. Your age alone says little.",
        "balance#5": "Doctors warn that only one sport too early can have downsides for body and mind.",
    ]

    /// Texts that still used the old words for Recovery (now Good, OK, Low) and Strain (now Trained today), by block, node and choice.
    static let reworded: [String: [String: String]] = [
        "bs-recovery-strain": [
            "4": "ATHLE never takes a recovery score from another app; it reads the raw readings your phone’s Health app shares and compares each with your own usual, never with other people. Four parts: heart rate variability (35 %), your morning check-in (25 %), resting heart rate (20 %) and last night’s sleep (20 %). Each becomes a step up or down from your usual: HRV 10 % under your usual is one step down, resting heart 3 beats (or 5 %, whichever is more) over is one step down, an hour less sleep than usual is one step down. A missing part is left out and the others share its weight. Breathing in your sleep or wrist temperature above your usual each pull it down a little. The result is a percentage from 1 to 99: 67 and up reads Good, 34–66 OK, 33 and under Low. A perfectly usual day reads about 66 %, so OK is normal, not bad. Sleep alone isn’t enough for a score: without a watch reading or your check-in there is none. When you’ve said you’re ill or have a head injury, it shows Low whatever the watch says.",
            "5.heading": "How ATHLE works out Trained today",
            "5": "In ATHLE this number is called Trained today. It adds up minutes × how hard each session felt on a 0–10 scale, for everything you did today: workouts, practice, games. Minutes nobody rated count as a moderate 4. The total goes on a curve that bends, so each extra hour counts a bit less: 30 easy minutes is about 2, a 90-minute practice at 5 of 10 about 6, two long, hard sessions in a day around 9. Going from 8 to 9 takes about six times the work of going from 1 to 2. Words: under 3 Light, under 6 Moderate, under 8 Hard, above that Very hard. It is not a target, and a rest day at 0 is part of training.",
            "7.simple": "Trained today uses a well-tested effort method, and your own check-in counts because feelings track training well.",
            "8": "Recovery is a description of how this morning compares with your usual, not a medical test: it can’t tell you whether you are ill, injured or ready for a particular drill, and it doesn’t decide your workout on its own. Your plan still uses everything ATHLE knows, and pain always goes its own way: stop and get checked. Trained today describes how much today asked, not how good the day was. A missing reading is missing, never a bad result.",
            "9": "Tom, 17, plays a late game and sleeps an hour less than usual. Next morning his HRV is under his usual and his check-in says legs heavy: Recovery 31 %, Low. His plan keeps the gym short with no heavy legs, and the number and his answer agree. A week later his Recovery reads 66 %, OK. He worries until he opens the detail: every part says “as usual”. A perfectly normal day reads about there. His friend’s app shows 88 % the same morning; Tom doesn’t compare, because it is a different recipe on a different body.",
            "10.c": "This morning Recovery reads 72 %, Good, but your knee hurts when you jog. What decides?",
            "10.c.1": "The number says Good, so train as planned.",
        ],
    ]

    /// Examples that open with "A made-up example.": the tag above them already says Example.
    static let madeUpLead: [String: Int] = [
        "am-deceleration": 8,
        "ts-sets-reps": 9,
        "ts-more-less": 6,
        "adaptation": 7,
        "ts-in-season": 6,
        "ts-variation": 6,
        "ts-testing-noise": 5,
        "ts-acceleration": 8,
        "ts-conditioning": 8,
        "tr-prevention-programs": 9,
        "landing": 8,
        "am-muscles": 6,
        "am-squat-hinge": 8,
        "am-hinge": 7,
        "am-push-pull": 7,
        "tr-growth-spurts": 7,
        "feedback": 8,
        "positioning": 6,
    ]
}
