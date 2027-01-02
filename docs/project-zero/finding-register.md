# Finding register

The one list of what Project Zero found and where each point stands. Updated in the same commit as any change of status.
Last updated 2026-12-25. Corrections are on `claude/vigilant-hypatia-r1rwtg`, **not on master and in no build**.

**How to read it**

- **Status**: *corrected* (code and test exist) · *partly* · *open* (clear fault, not corrected) · *decision* (a person must choose first) · *research* (needs evidence or a professional).
- **Checks**: the iPhone build and tests, UI tests, Watch build and Linux checks are green for `45883af` ([run](https://github.com/jado-op/athle/actions/runs/51037100152), 2026-12-22).
- **Proof**: *Linux* = the test runs without a Mac · *Xcode* = written for iOS, counts only once the Xcode job is green · *none* = no automatic test.
- **Confidence** is "certain" (seen happening, or computed with the app's own code) unless a row says *read* (follows from the code, not seen running).
- **Owner**: Claude for Dominik, unless a row names someone else. Nobody else has an open assignment on these files; Jacob's branch `ux-audit` holds a test-only walkthrough and changes none of this.
- "Remaining" always includes two things that are not repeated: an independent review, and the running app looked at by a person.

## In short

| | Corrected | Partly | Open, decision or research |
|---|---|---|---|
| Before launch (A1–A8) | A3, A4, A6, A7, A8 | A1, A2, A5 | – |
| Truthfulness (B1–B10) | B1–B5, B7–B9 | B10 | B6 |
| Structural (C1–C11) | C3, C8, C10 | – | C1, C2, C4, C5, C6, C7, C9, C11 |
| Found while correcting (N1–N22) | N1, N2, N4–N7, N22 | N3 | N8–N21 |

**The safety points N5, N6 and N23 are corrected on this branch.** The [first Mac run](https://github.com/jado-op/athle/actions/runs/51071214282) had one failing test, a mistake in the test itself. The [complete run on the Mac](https://github.com/jado-op/athle/actions/runs/51209734913) with the corrections is green. What still needs a decision there is listed as [S1 to S6](03-safety-gate.md#decisions-not-made-here).

## Root cause 1 · A guess is stored like an answer

The app saved assumed values in the same place as the athlete's own, so nothing downstream could tell them apart.

| ID | What the athlete got | Cause and code | Correction | Status | Proof | Remaining |
|---|---|---|---|---|---|---|
| A3 | A true beginner trained like someone with a year of experience: 251 working sets in four weeks, not 107 | `TrainingExperience` read "never asked" as intermediate | Asked in setup; "not sure" is its own answer and starts as beginner; existing athletes are asked once on Home | corrected | Linux | Existing athletes stay intermediate until they answer. Decision D5 |
| A7 | "6 of 10" recorded for a workout nobody rated | A preset in the phone and Watch summary | No preset, skipping allowed, heart rate is only a hint; old preset sixes no longer teach progression | corrected | Linux + Xcode | History is not rewritten. Readers still use different stand-ins for "not rated": N12 |
| B2 | "Checked in at 12:00 AM" every day | The time was taken from the start of the day | The real time, or no time | corrected | Linux + Xcode | – |
| B4 | "Legs 1 = ready", "Strain 0.0", "1 week of your data" on day one | No history was read as rested | "Nothing logged" and "not known yet" | corrected | Xcode | – |
| B3 | "Your sport isn't giving you enough aerobic intervals", said to someone never asked about practice | "No practice known" was read as "no practice" | Says that practice isn't known | corrected | Linux | – |
| N4 | "Went · hard" tapped on Home, and the plan treated practice as ordinary | The planner trusts "how hard" only with "how it went", which that card doesn't ask (`TodayEngine.practiceRead`) | `PracticeLog.saidHard` | corrected | Xcode | – |
| N8 | A Watch check-in invents mood and energy | Mood copied from the last one, energy taken from the heart (`WatchCheckInView`) | Ask, or save as not answered | open (*read*) | none | Also breaks a written rule |

## Root cause 2 · Several places decide the same fact

| ID | What the athlete got | Cause and code | Correction | Status | Proof | Remaining |
|---|---|---|---|---|---|---|
| A4 | A cancelled practice came back after the morning check-in | "Let ATHLE decide" deleted the earlier word (`DayChoiceStore.set`) | An automatic answer removes only its own earlier answer | corrected | Xcode | One order for all facts: N9 |
| A8 | Deleted calendar games came back at the next sync | The app read a "hidden games" list that nothing wrote | Written on delete; edited games keep the athlete's version | corrected | Xcode | A real calendar on a phone |
| B9 | A 40-minute gym plan the day before a game, 20 minutes on the day | The week builder set the length itself | The engine decides near games | corrected | Linux + simulator | – |
| B10 | "Upper body not trained in two weeks" next to "34 pushing sets" | Two counts with different content | The sentence names what it counts ("no upper-body workout") | partly | none | The two counts still differ on purpose |
| N9 | Calendar, planner, gate, Watch and widget can disagree about practice, game, sleep and illness | 31 questions with more than one answer: [contradiction register](stage-2/02-decision-architecture.md) | One `DayFacts` for each day | decision D4 | none | The largest piece of work here |
| N10 | "You slept 5.5 h — shorter today" above a 60-minute plan. Opening the gym sheet alone saves a length | The gym length replaces the planner's (`WorkoutEngine.swift:1078`, `GymSetupView.swift:287`) | The smallest of time today, own setting and planned length | open | none | Changes many sessions: compare in the simulator first |
| N24 | The watch measured 5.5 h of sleep. With a check-in the workout is lighter, without one it isn't | A measured night of 5 to 6 h, or several short nights, counts only inside `if let answers` (`ReadinessRule.swift:97`). Under 5 h counts always | Let the measured night count without answers, by the same existing rule | open | [Engine test](experiments/check-in-value/README.md): 195 of 435 days are fuller | Changes many sessions: compare first, with Jacob |
| N25 | "Quite a bit" of pain puts an easy session on a day that had no workout | That answer makes a recovery day (`ReadinessRule.swift:82`), and a recovery day has a session | None proposed: a professional decides whether a free day should stay free | open question | Same test: 134 days | A sports physician or physio |
| N26 | The same athlete gets a different plan in a US region than in a German one | The week plan starts on the phone region's first weekday (`WeeklyPlan`, `Calendar.current`), while the week shown always runs Monday to Sunday. Seen in the review pictures of Saturday 2026-12-26: US region, rest on Saturday and upper body on Sunday; German region, the other way round | One start of the week for the plan and the strip. Changes which days are gym days for athletes in Sunday-first regions | open question | Pictures of run 51935876836 | Jacob: training behaviour |
| N11 | Saying "didn't go" on Tuesday removes Wednesday's gym session | Past days are placed again (`WeekPlacement.swift:46`) | Place only from today, count what was done | open | none | – |
| N13 | The number of gym days depends on the game's weekday; Pro can get fewer than free | Days are dropped before they are moved (`TaperApplier`, `ProGate`) | Move first, then drop | open | none | Paid feature, so tell Jacob |
| N14 | A January joiner sees no scheduled practice before the season starts | The calendar hides it, the planner uses it | Show what the planner uses | open (*read*) | none | Rarer since A1 |

## Root cause 3 · Dates and seasons

| ID | What the athlete got | Cause and code | Correction | Status | Proof | Remaining |
|---|---|---|---|---|---|---|
| A1 | Winter athletes joining in January got next season's dates | The sport's start was always moved into the future | The season running now, or the next one | partly | Linux: all 60 sports on every day of a year | When a season ends nobody is asked about the next one: C6 |
| C6 | No plan beyond next week; seasons never roll over | Phases come from two dates | See [the time horizons](stage-2/00-stage-2-report.md) | decision D8 | – | – |
| C4 | A tournament weekend is stored as its first day; Sunday gets "recovery" | `Competition` has one date | An end date and an importance | decision D8 | – | Changes the stored data and the server |
| C5 | Weekly "meets" halve the main lifts all season | The taper depends on the word | Taper by importance, not by word | decision D8, coach review | – | Needs C4 |

## Root cause 4 · Content does not say what it needs

| ID | What the athlete got | Cause and code | Correction | Status | Proof | Remaining |
|---|---|---|---|---|---|---|
| A2 | Bike and rowing sessions for athletes without equipment | 12 machine exercises tagged "none" | New tags; a test reads every general exercise for machine words. In the simulator: 0 of 32 athletes without kit get a machine | partly | Linux | **Athletes get the new tags only when the server is redeployed** (server session). Sport drills on machines (rowing, cycling, triathlon) are still tagged "none" |
| B8 | "Aerobic" labelled "Anaerobic", with two different interval times | Fixed times in the text, plan times beside it | The text no longer names times; the label follows the plan | corrected | Linux | – |
| C9 | Of about 113 one-sided exercises, 7 tell the athlete to switch sides | The field is not filled in | Fill it in and count both sides' time | open | none | Content work of about 106 entries, then session lengths change |
| C10 | "How to do it" left out setup and equipment inside a workout | Two different views | Same content in both | corrected | none | Look at it on a phone |

## Root cause 5 · Words are not understood

| ID | What the athlete got | Cause and code | Correction | Status | Proof | Remaining |
|---|---|---|---|---|---|---|
| A5 | "I can't make practice" switched practice on; "I have a concussion" was not understood | The parser looked for words, not meaning | Negation, moved events, denial, other people, head and emergency first, unread parts named | partly | Linux + [benchmark](stage-2/tell/README.md) | 2 of 278 benchmark sentences and 1 of 40 fresh ones still reverse. No undo, no follow-ups. Apple's model path unmeasured |
| C11 | "20 minutes today" and "no gym" can only be said in words | No control exists | Six controls inside Tell | decision D6 | – | Jacob's layout |

## Root cause 6 · Continuing and coming back

| ID | What the athlete got | Cause and code | Correction | Status | Proof | Remaining |
|---|---|---|---|---|---|---|
| A6 | First session after a break heavier than the last one before it | Progression did not know about the break | Uses the existing 14-day rule: never above the last weight | corrected | Linux + simulator | How much lighter it should be is a coach's question |
| C8 | A swap lost the remaining exercises; resuming hours later recorded 240+ minutes | The open workout was not saved | Saved with swaps and skips; time away is left out | corrected | Linux + Xcode | Force-quit on a real phone |
| N6 | Weights could go up on an area easing back in after pain | Narrower than first written: since A6, ATHLE's own workouts held on return days. Open were own, coach and shared workouts, and from day 11 progress from *before* the pain | `PainProgression`: no step up while the area hurts or eases in, nor from sessions before the pain | corrected (`57a6b65`) | Linux + simulator + Xcode | green on the Mac. What weight is right after pain is a professional's question |

## Root cause 7 · Readings say more than they know

| ID | What the athlete got | Cause and code | Correction | Status | Proof | Remaining |
|---|---|---|---|---|---|---|
| B1 | "You're feeling good" after "Stressed" and moderate soreness | One sentence for every normal day | Says "good" only when the answers were | corrected | Linux | – |
| B5 | "Improvements" could never show a decline | Compared with the best | First against newest, both directions | corrected | Linux | – |
| B7 | Hiding "felt flatter" promised it was out of the plan; it wasn't | The plan did not read the hidden list | It does | corrected | none | – |
| B6 | "Building your plan" ticks steps on a timer | `SetupFlowView.finish()` | Name only what really happens | decision D7 (Jacob designed this page) | – | – |
| C1 | Recovery % and the workout can contradict each other | Recovery is only displayed | [Recovery options](stage-2/03-recovery-load-muscles.md) | decision D1 | [experiment](experiments/twin/) | – |
| C2 | Recovery looks more exact than it is | Own weights, no validation | Same | decision D1, research | same | – |
| C3 | Raised wrist temperature alone lowered Recovery | Counted alone against the rule | Only counts beside another sign | corrected | Linux | – |
| C7 | Barbell squats need a switch setup leaves off; dumbbell loads climb without limit | `trainsUnderCoach`, no ceiling | – | research: youth strength coach | – | No new limits without review |
| N12 | An unrated workout counts as 0, 4, 5, 7 or 8 of 10 depending on the screen | Each reader has its own stand-in | One "not rated" | decision D2 | – | – |
| N15 | "Your training load is up 40 % on your four-week average" | `LoadCalculator.swift:71`; the twin's 1.5-times rule is similar | Plain counts | decision D2 (rule A28 is Jacob's) | – | – |
| N16 | "Your more active days…" appears at some point for about half of athletes with purely random data | Looked at again and again with a small threshold (`TwinKnowledge.activeDaysAndSleep`) | [Pattern reliability](stage-2/04-patterns-and-time.md) | open | [experiment](experiments/twin/) | – |

## Root cause 8 · Privacy, deletion and backup

| ID | What the athlete got | Cause and code | Correction | Status | Proof | Remaining |
|---|---|---|---|---|---|---|
| N1 | After "Delete twin", every later twin was erased at each sync | The server's marker was applied every time | Applied once | corrected | Xcode | The weakness of the Campus reset (old apps, crossing uploads) is here too. Belongs to [#24](issue-24/PROPOSAL.md) |
| N2 | Pain areas, illness and head injury went to our server readable, against the privacy policy | The decision log was in an unsealed group | The log never leaves the phone | corrected | Xcode | **Copies already on the server stay until that athlete's next backup.** Cleaning them is server work: [handover for Jacob](04-privacy-handover.md). The sick and head-injury status and practice notes are still readable there |
| N3 | After "Log out", the emergency card, plan and Google Health sign-in stayed on the phone | Not on the wipe list | Added | partly | Xcode | The Watch keeps its own copy |
| N5 | "I'm ill" stopped the daily workout, but the gym sheet, other tiles and skill drills offered full sessions | Safety was asked while a workout was built, never when it was started or carried on ([seen on the Mac](https://github.com/jado-op/athle/actions/runs/51062783806)) | One gate (`TrainingGate`) for every start and resume: [all ways in](03-safety-gate.md) | corrected (`57a6b65`) | Linux + Xcode | green on the Mac. Device checks and questions S1–S6 in the linked page |
| N7 | Easy runs on recovery days for athletes without a bike | **Caused by the A2 correction**, found by the simulator before release | A recovery ride never becomes a run | corrected | Linux + simulator | – |
| N17 | One-tap marks, practice kinds and push-up counts vanish when a second phone or a restore takes the server's copy | The backup can't carry dictionaries or dates and deletes what it can't carry (`CloudSync.swift:300, 501`) | Encode them; never delete what can't be expressed | open | documented for Campus | Includes the known `revisionSeen` gap. Coordinate with #24 |
| N18 | The export leaves out most of what is stored | Written early, never extended | Export everything the athlete gave | open (*read*) | none | A legal question too |
| N19 | Injury history, tired muscles and devices are asked for and never used | [Unused answers](stage-2/01-athlete-model.md) | Use or stop asking | decision D9 | – | – |
| N20 | Two warning rules of our own can meet: jumps on the day after 24 landings | Before this work, for one simulated athlete returning from a break | Cause found, see T16 | decision J3 | simulator finds it | Not caused by the corrections |
| N21 | Private calendar links, practice notes, game reflections and chosen "struggles" are stored readable on our server | New names go up readable unless someone thinks of sealing them (`CloudSync.settingGroup`) | Seal these groups; a test for every new name | open | none | [Handover](04-privacy-handover.md), decision P2 |
| N22 | The 111 simulated athletes never met a step up during a return from pain, so the simulator could not see N6 | Found by breaking the rule on purpose | Two athletes and a planted fault added (`f104e60`, `d51b9c4`) | corrected | simulator | Other rules may have the same blind spot: stage 3 |
| N23 | A head-injury pause ended when the athlete saved "Kind of day", found through search, without a doctor | Every caller could overwrite the status | Only the Safety Center's button ends it (`86f3d56`) | corrected | Xcode, green on the Mac | ATHLE believes the athlete that a doctor cleared them |

**Independent review, 2026-12-23** (Jacob's Claude session): N23 and N6 approved, N5 approved with required fixes S1 to S5, more points on Tell and "Delete twin".
[Part 1](https://github.com/jado-op/athle/issues/39#issuecomment-7974973819), [part 2](https://github.com/jado-op/athle/issues/39#issuecomment-7982117460), [safety verdict](https://github.com/jado-op/athle/issues/39#issuecomment-8000077655).
That session corrects the Tell and training findings and prepares S1 to S5; not repeated here. So **"corrected" for N5, `c2eac8a` (Tell) and `bae0618` (Delete twin) means: approach right, fixes required.**

## Stage 3 and 3b

T1 to T13 are described in [stage 3](stage-3/00-training-and-development.md#what-we-found), the rest in [stage 3B](stage-3b/README.md).

| ID | What the athlete gets | Status | Proof | Next |
|---|---|---|---|---|
| T13 | One step up at almost every good workout | **corrected** (`ec3dc3e`), not on master | Linux, Xcode green | Review; Jacob confirms (J0) |
| T1 | Misses reps, gets the same weight again (29 of 9,108 times less) | **partly** (`3ca5e95`): ATHLE asks why, the athlete can set their own lighter weight. Suggesting one: J2, coach | [four years](stage-3b/02-four-years.md) | Ask why, offer less |
| T2 | "One more steady session" that never comes | open | run | Change the sentence |
| T3 | 2.5 kg steps for light weights too | coach | run | Smaller steps or reps first |
| T4 | "Stalled" on 70 % of gym days for the most reliable athlete | **corrected** (`3ca5e95`), not on master | Linux | Review |
| T5 | Experience asked once; **changing it doubles the sets overnight** | decision J4, coach | [clean test](experiments/four-years/levels.txt) | Come in over weeks |
| T6 | No second season; year four is all off-season | **corrected** (`3ca5e95`), not on master: offered, never set without the athlete | Linux | Mac check, review |
| T7 | No direction beyond two weeks | direction decided (D1), not built | run | Coach, then J6, then concept B |
| T8 | No ceiling for hand-held weights | coach | run | Offer another exercise |
| T9 | Easier week counted from the sign-up date | coach | read | After hard weeks |
| T10 | Only one sport counts | open | run | Practice of both first |
| T11 | A lighter week cut twice, or not lighter than last week | open, **cause not settled** | simulator alarms | Fairer long-run check, then judge |
| T12 | 17 planning reasons no simulated athlete reached | open | run | More athletes |
| T14 | Bodyweight reps and holds step up after every good workout | decision Jacob | read, run | The same rule as T13 |
| T15 | Never says whether a dumbbell weight is per hand or both | open | read | One word beside the weight |
| T16 | Jumps on two days in a row: 50 of 60 landing exercises are not remembered (cause of N20) | decision J3 | run, 84 times | Count the dose, not the group (`TodayEngine.swift:395`) |
| T17 | "30 minutes" changes nothing on gym days (part of N10) | decision J5 | run; app code read (`GymStore.swift:338`) | Ceiling for the gym planner |
| T18 | Same weight, or more, after six and more weeks away (11 of 11) | coach | run | Start below, together with the athlete |

## Stage 4

X1 to X17, the app as an athlete sees it: [findings](stage-4/01-findings.md). High and still open on this branch: X1 (half-translated sentences, pain text included),
X2 (recovery shown before the check-in), X6, X7 and X12 (large text). X3 and X4 are corrected here and not on master.

## Stage 5

K-1 to K-10, Campus: [evidence](stage-5/02-evidence.md). High and open: K-1 (the longest answer is best in 128 of 141 questions) and K-2 (the same questions return).

## Stage 6

S6-1 to S6-14, competitions and seasons: [findings](stage-6/README.md#findings). High and open: S6-1 (dates move after a flight), S6-2 (calendar events lose their identity), S6-3 (a camp becomes pre-season).
C4 needs no server table for competitions, unlike noted above. Only the parent page would read the last day.

## Stage 7

H1 to H5, the Home card on Jacob's branch: [findings](stage-7/01-home.md). High: H1 (a reason can be shown though the workout is identical, 174 of 2,436 pairs).
K-1 is answered in the [pilot](campus-pilot/README.md) for ten ideas. The app's own questions are unchanged.

## Zero to one

ZO-1 (high, run): Tell offers the opposite or a wrong day for some ordinary team messages, for example "ist abgesagt" and "Saturday the 18th". 9 of 40 invented messages. [Table](experiments/zero-to-one/results.md). Jacob's branch corrects both (22 right instead of 13). Left there: "Das Training … entfällt" offers the practice (40), departure or arrival taken as kickoff (07, 09), "19.01." read as 19:01 (21). [Table](experiments/zero-to-one/results-redesign.md).
ZO-2 (medium, run): in one in-season week, an extra practice or a trip raises workout time from 55 to 63 minutes, and an exam week changes nothing. For a coach to judge.

## The redesign, seen running

Pictures of `claude/ux-fixes` at `4971bba` from a simulator with a made-up athlete ([run](https://github.com/jado-op/athle/actions/runs/51809620234)).
Nothing was changed on that branch. English, light and dark, on a usual phone look finished.

UX-1 (high before a release, seen): 2,319 of 8,724 sentences have no translation yet, the same number in all six languages. About 120 of them
contain words such as pain, doctor or head injury (counted by keyword). In German, "Your knee hurt again… worth showing to a physio or doctor" shows in English,
where the old sentence was translated. Translate the safety sentences first.
UX-2 (medium, seen, today's app too): small phone with large text: Home's three doors break inside words ("Cam/pus", "Wor/kout"), the sport button shows "F…",
and "Tomorrow" and "Next game" are cut off.
UX-3 (low, seen): German "Nächste: spiel" (small s), "16. Dez.." (two full stops), "+16 reps".
UX-5 (medium, seen on our own branch, corrected there): small phone with large text: the answers on our two new Home cards ran off the right
edge. The shared chip layout never narrowed a chip, so the check-in, the library and Campus could do the same, and so does `claude/ux-fixes`
(same code). A chip wider than its row now wraps. New UI test at the largest text size. At usual size both cards look right in English and German, light and dark.
UX-4: Recovery before the check-in is X2, already reported to #40.

*N5 stands under privacy only because the safety gate and the wipe were checked together; it is a safety fault.*

## Corrections by commit

| Commit | Contains |
|---|---|
| `c2eac8a` | Tell |
| `782b74c` | Equipment and conditioning |
| `bae0618` | Delete twin, readable health facts, log out |
| `d34b8da` | Seasons, experience, effort, comeback, resuming, wording |
| `206bad8` | Tests |
| `740394f` and the next | Translations (machine-translated, not read by native speakers) |
| `45883af` | N4 and N7 |
| `57a6b65` | N5 and N6: the safety gate |
| `f104e60`, `d51b9c4` | Simulator checks for N6 |
| `86f3d56` | N23: head-injury pause |
| `6455435`, `ec3dc3e` | T13: tests first, then the weight rule |
| `c78dd52` | Screen tests for illness and head-injury pause |
| `3ca5e95` | Asking why after missed reps, offering the next season, no more "stalled" |

No training volume, formula or medical rule was added. Two existing rules reach further than before: the 14-day comeback also holds the weight (A6), and temperature no longer counts alone (C3).
