# Stage 1 · Baseline and five foundational journeys

2026-12-22, master `a17ef04`. Labels: **run** (real engine or parser executed), **rendered** (seen on a simulator screen), **computed**,
**read** (from the code). Screens come from the `ux-audit` walk-throughs of the same code. No real athlete was observed.

## The answer in short

ATHLE's decision engine is careful, explainable and worth keeping. The weak part is around it: **what it is told, whether a correction
sticks, and whether the words on screen match what it did.** Most serious findings are small defects in that layer. No engine rewrite is needed.

Three patterns explain most of them:

1. **It asks what it doesn't use and doesn't ask what it needs.** Onboarding asks for a goal and discards it. It never asks how long
   the athlete has trained or when practice is.
2. **Missing information is shown as knowledge.** "You're feeling good", "Ready", "Your sport isn't giving you enough", "1 week of your data".
3. **Several places answer the same question.** Readiness, "is there practice today", "is there a game", working weights and session
   minutes each have more than one source, and they can disagree.

## Where the product stands

| State | What |
|---|---|
| Integrated and uploaded | Master `a17ef04` is in TestFlight (build 284 and later). iOS tests are green on the branch built on it |
| Available to athletes | TestFlight only. The App Store listing was last recorded as "prepare for submission" (2026-12-14, not rechecked) |
| Validated with real athletes | Nothing. A plan exists (`docs/REAL-ATHLETE-VALIDATION.md`), and no professional has reviewed the programming |
| Waiting | Campus 3.2A: tested on a branch, needs an independent review |
| Current rules | `CLAUDE.md`, then `docs/DECISIONS.md`. `PRODUCT.md` is outdated (old name, old tabs, "readiness is never a percentage") |

The code has about 380 SwiftUI views. **Unreachable or unused:** food logging (off on purpose), `GlanceTile`, `TwinDoors`, `TwinQuestion`, `FirstDayDemo`,
`SectionTitle`, two unused Home panels, and the free-lesson limit for long reads. **Works only in demo data:** weekly practice times. The app
reads them in several places, but no screen lets an athlete enter them, so demo screenshots show something real athletes can't have.

## Findings by priority

### A · Fix before the January test launch

| # | What happens today | Evidence | Fix |
|---|---|---|---|
| A1 | **Athletes joining in January are given next season's dates.** On 15 January, 22 of 60 sports are in season (basketball, wrestling, ice hockey, swimming, skiing …) but pre-filled with a start months away. The plan becomes off-season: more gym, no in-season limits | computed, read (`SetupComponents.swift:34`); no test exists | Choose the season that contains today or comes next. Test every sport and month |
| A2 | **Athletes without equipment get bike and rowing sessions.** 12 machine exercises are tagged "no equipment". 18 of 32 simulated beginners without kit got a machine in their first week. A 14-year-old soccer beginner got 10 × 60 s hard on **four of the first seven days** | run, rendered | Tag them, add bodyweight options, limit hard conditioning in the first weeks and on consecutive days |
| A3 | **Experience is never asked; "6 months to 2 years" is assumed.** The same true beginner gets 251 working sets in four weeks instead of 107 | run, read (`TrainingExperience.swift:23`) | Ask it in onboarding. Until answered, assume beginner |
| A4 | **A cancelled practice comes back.** Told in the evening, it is silently restored when the morning check-in is saved with "Let ATHLE decide" | run, read (`DayChoiceStore.swift:31`) | An "automatic" answer must not erase an explicit one |
| A5 | **Tell ATHLE reads common sentences as the opposite.** "I can't make practice today" → practice on. "No game on Saturday" → adds a game. "The game got moved to Sunday" → nothing visible | run (about 110 sentences) | Handle negation and "moved". Keep these sentences as tests. Always say when nothing was understood |
| A6 | **The first session after a break can be heavier than the last one.** After a simulated three-week break, all four lifts followed came back one step above their last weight | run, read (`LiveSessionView.swift:1257`) | Pass the comeback state and the days since the lift into progression |
| A7 | **Effort is preset to 6.** One tap on Save records a rating the athlete never gave. It feeds strain, recovery and progression | read (`LiveSessionView.swift:57`) | No preset; allow "not sure" |
| A8 | **Deleted calendar games return** at the next sync. The app reads a "hidden games" list that nothing writes | read (`CalendarSync.swift:57`) | Write it on delete; keep edits to imported games |

### B · Truthfulness: small fixes, large effect on trust

| # | What happens today | Evidence |
|---|---|---|
| B1 | After a check-in with moderate soreness and "Stressed", the app says "You're feeling good — train as planned" | rendered, read |
| B2 | "Checked in at 12:00 AM" for everyone, every day. "Recovery: after your check-in" still shows after the check-in, for about a week without a watch | rendered, read |
| B3 | "Your sport isn't giving you enough aerobic intervals" to someone never asked about practice | rendered, read (`PlanExplanation.swift:80`) |
| B4 | A new athlete sees Legs, Core and Upper body "1 = ready", "Strain 0.0" and "1 week of your data" on day one | rendered |
| B5 | "Improvements" compares the first result with the **best** one, so a decline can never appear | read (`TwinChanges.swift:70`) |
| B6 | "Building your plan" ticks off "game days" and "this week's workouts" on a timer | read (`SetupFlowView.swift:350`) |
| B7 | Hiding the "felt flatter" line says "stopped using it in your plan". The plan keeps using it | read (`TodayEngine.swift:342`) |
| B8 | "Aerobic intervals" is labelled "Anaerobic" in the workout, and its instructions give other times (30/90 s) than the plan (60/60 s) | rendered, read |
| B9 | The plan shown for the day before a game can be a 40-minute gym session; on the day it becomes a 20-minute primer | run, read (`WorkoutEngine.swift:798`) |
| B10 | "Upper body not trained in two weeks" next to "34 pushing sets this week" (push-ups count for one and not the other) | rendered |

### C · Structural

| # | What happens today | Evidence |
|---|---|---|
| C1 | **Recovery % doesn't influence the workout**, and the app doesn't say so. Recovery 83 % with an eased plan, or 30 % with a normal one, are both possible | read, computed |
| C2 | **Recovery looks more exact than it is.** A completely usual day scores 66 %, one point under "Recovered". One answer changed by one point moves it 2–5 points with a watch and 8–19 without one. Its weights are the authors' own choice, without a cited source | computed |
| C3 | Raised wrist temperature alone lowers Recovery from 66 to 54 %. The product rule says temperature never counts alone. It rises with the menstrual cycle, so some athletes are marked down every month | computed, read (`BodyScores.swift:106`) |
| C4 | **A competition has no importance and no end date.** A tournament weekend is stored as its first day; on Sunday the app offers recovery. The simulator hides this because it can hold several days | read |
| C5 | The taper depends on the word: weekly **meets** halve the main lifts all season (48 sets against 96 for the same calendar entered as games) | run |
| C6 | **There is no plan beyond next week.** Season phases come from two dates and never roll over to the next year. The text that explains a phase's purpose is never shown | read |
| C7 | Barbell squats need a "trains under a coach" switch that setup always saves as off. Loads then climb on dumbbell lifts: a simulated year ends at 80 kg dumbbell presses and 72.5 kg one-legged goblet squats. The simulated athlete always succeeds, but nothing in the engine sets a practical ceiling | run, read |
| C8 | An interrupted workout can lose its remaining exercises after a swap, and resuming hours later can record 240+ minutes | read |
| C9 | Of about 113 exercises done one side at a time (found by their text), 7 are marked "each side". The others don't tell the athlete to switch, and their time is counted for one side | computed, rendered |
| C10 | In a workout, "How to do it" leaves out setup and equipment. The library has them | read |
| C11 | Only the athlete's words can report "20 minutes today" or "no gym". There is no button, and Tell itself is no longer on Home | read |

C3 breaks a written product rule, and so does one twin rule that compares this week with the average of earlier weeks and removes hard conditioning
at 1.5 times: close to the load ratio rule A28 forbids. Both need Jacob's word.

## What the five athletes experience

1. **New athlete.** 27 screens in the automated walk, 6 of them a tour. Nothing about training background or practice. The first workout is an exercise machine
   they may not have. The honest parts are good: "I'd rather wait than guess".
2. **Competition.** Single games are handled well: legs protected, a short primer, recovery after. Tournaments, important events and anything beyond next week are not.
3. **Schedule change.** Many ways in, but they don't agree. Four taps cancel a practice, and the next check-in can bring it back.
4. **Real workout.** One tap logs a planned set, "Something hurts?" is always there, sets are saved instantly. First-time weights are the weak spot: no
   starting suggestion, and 24 taps to reach 60 kg.
5. **Twin and progress.** Rich and mostly honest. "Am I getting better?" has no one-sentence answer, no season comparison and can't show a decline.

## What to protect

One decision function with traceable reasons · pain and head-injury paths ahead of everything · comparison only with the athlete's own
usual · minimum data before a claim · confirm before Tell changes anything · one plan record that every screen reads · immediate,
offline set logging · full use without an account · the calm voice and the halftone body.

## Do different sports get different training?

**Yes, clearly.** Ten sports, the same athlete, eight weeks: in season two sports shared a median 41 % of their working sets, off-season 53 %.
Basketball is the exception: almost none of its working exercises are unique to it (2 % in season, 1 % off-season), against 10–31 % for most others.

## Why today's tests didn't catch this

The 111-athlete suite passes completely. It checks that the engine stays safe **given correct inputs**. These defects sit in the inputs, the
app code around the engine and the wording. The next tests should start where the athlete starts: answers in, visible plan and sentences out.

## Reproduce

`node docs/project-zero/experiments/make.mjs IN`, run `aos-engine suite IN OUT` (build: `.github/workflows/simulation.yml`), then
`python3 docs/project-zero/experiments/analyse.py OUT`. The simulated athletes are fictional and always perform; the results show software behaviour, not training effects.
