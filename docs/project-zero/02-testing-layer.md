# Testing the way an athlete lives (Part C)

Ten journeys from what an athlete enters to what they see. Code: `app/ATHLETests/Sources/AthleteJourneyTests.swift` and `CorrectnessTests.swift`. Each failure is a sentence about the athlete, for example
*"the practice the athlete cancelled came back with the check-in"*.

| # | Athlete | Checked automatically | Where | Still needs a person or a phone |
|---|---|---|---|---|
| 1 | Beginner, 14, no equipment | Seven days, four sports, no exercise needs missing kit | Xcode; conditioning also Linux | Can they follow the first workout alone? |
| 2 | Ski racer joining in January | In season on the first day. All 60 sports on every day of a year | Xcode, Linux | Is the date page understood? |
| 3 | Practice cancelled in the evening | Stays cancelled after the check-in | Xcode | Do Home, Watch and widget agree? |
| 4 | Three weeks away | No lift restarts above its last weight | Linux | Is the start light enough? A coach's question |
| 5 | Competition moved | Old day free, new day set, unclear parts named | Linux | Dictation, noise, seven languages |
| 6 | New, no watch | "Not known", never "ready" | Xcode | Does the page feel empty or honest? |
| 7 | Workout interrupted | Swaps and skips kept, hours away not counted | Linux, Xcode | Force-quit, call, empty battery on a real phone |
| 8 | Effort not rated | Stays unknown, teaches nothing | Xcode, Linux | – |
| 9 | Calendar game deleted or edited | Stays that way after the next sync | Xcode | Real calendars |
| 10 | Feels bad, watch says fine | The day still gets easier | Xcode | Does the sentence convince? |

Also covered: removing today's game frees the day, one-tap "Went · hard", a new twin after a deleted one, and the decision log staying on the phone.

**Three kinds of test**

| Kind | Finds | Can't find |
|---|---|---|
| Linux, minutes | Wrong decisions, rules, sentences; 111 simulated athletes over weeks | Anything stored or shown by the app |
| Xcode on GitHub's Macs | Stores, sync, wrong combinations of app parts | Real sensors, calendars, background behaviour |
| Person with a phone | Understanding, trust, comfort, Health, Watch, VoiceOver | Rare combinations |

**Gaps:** no automatic test reads what Home, Workout, Watch and widget say on the *same* day. The simulator rebuilds part of the app's glue by hand, so it can agree with itself and still differ from the app.
Both end with `DayFacts`. Until then the next test to write is "12 days × every reader" ([plan](stage-2/02-decision-architecture.md)).

**What a green run means:** the rules we wrote are kept. It doesn't show that training helps an athlete or that a rule is right.

**Example of the layer working:** the equipment correction (A2) silently put easy runs on recovery days for athletes without a bike. All unit tests passed. The simulated athletes failed (N7), and it was corrected before anyone saw it.
