# Stage 1C · Every way into a workout, and what protects it

2026-12-22. Covers N5 (ill, but full workouts on offer) and N6 (heavier weights after pain). On `claude/vigilant-hypatia-r1rwtg`, **not on master, in no build**.

## In short

1. **It was one architectural problem, not two bugs.** ATHLE's safety rules were applied while a workout was *built*. Nothing asked them again when a workout was *started* or *carried on*. So every path that did not go through today's plan, or was older than the athlete's last answer, could slip past.
2. **Now one gate decides** (`TrainingGate`), and every start, resume and later answer asks it. It holds no rule of its own. It applies the rules ATHLE already had.
3. **Reading, looking back and logging what already happened are never blocked.**
4. No new medical advice, thresholds or return times were added. What needs a professional or a founder is listed at the end.

## What happened before (reproduced first)

| | Seen |
|---|---|
| **N5** | With "I'm ill" answered in the check-in, the app's own code still returned four full workouts: full body, after-practice strength, travel, aerobic base ([Mac run of the failing test](https://github.com/jado-op/athle/actions/runs/51062783806)). |
| **N6** | Narrower than first written. On the return days ATHLE's *own* workouts already kept the weight, thanks to the correction for breaks (A6). Still open were own, coach and shared workouts, and **day 11**: steady workouts from *before* the pain were cashed in as a step up. |

## Ways into a workout × what protects them

**●** new with this work · **✓** already there · **–** does not apply · **D** not enforced, a founder's decision (below)

| Way in | Head injury | Sick, or "I'm ill" | A lot of pain | Painful area | Area easing back in | Age, coach needed | Equipment | Game day, taper |
|---|---|---|---|---|---|---|---|---|
| Today's workout (Home, Workout tab, calendar) | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Gym by focus; speed, conditioning, travel and other tiles | ✓ | ● | ● | ✓ | ✓ | ✓ | ✓ | ✓ inside the workout, D for starting one |
| Own or shared workout, shared link | ● | ● | ● | ● at start (was: only in the preview) | ● | ● | D | D |
| Coach's workout | ● | ● | ● | ● | ● | – the coach answers for it | D | D |
| Single exercise, "Try it now" | ● | ● | ● | ● | ● | ● | D | D |
| Skill drills | ● (was: hidden only when paused or sick) | ● | ● | ● | ● | ✓ | ✓ | D |
| A workout built before the answer | ● | ● | ● | ● | ● | ✓ | ✓ | ✓ as built |
| Carrying on an interrupted workout | ● | ● | ● | ● | ● | ● | – | – |
| Swap or add during a workout | ● | ● | ● | ✓ | ● lighter dose too | ✓ | ✓ | – |
| Siri, notification, link into the app | – opens a screen; its start button asks the gate | | | | | | | |
| Planned workout on the Watch | ● | ● | ● | ● pain said on the Watch counts there at once | ● through the phone's plan | ✓ | ✓ | ✓ |
| "Track an activity" on the Watch | D | D | D | D | D | – | – | – |
| Logging something that already happened | never blocked | | | | | | | |

*Easy mobility* stays open when ill and on the first days back, as the Workout tab always allowed. Not after a head injury, on a "Sick / rest" day, or with a lot of pain.
An exercise ATHLE does not know never counts as easy, and is left out while something hurts.

## Found while checking: a head-injury pause could be lifted by accident (N23)

While training was paused, search still opened "Kind of day". It started on "active". **One tap on save ended the pause, without any doctor.** Sick, travel or holiday did the same.
ATHLE's own rule was already that only the Safety Center may end it. Now the place that stores the status refuses everything else, and "Kind of day" leads to the Safety Center during a pause.
Shown with the app's own file before and after: four of four choices lifted the pause, now none does. "A doctor has cleared me" still does. ATHLE takes the athlete's word for that, as before.

## Weights after pain: the whole path

| Moment | What happens to a lift that loads the area |
|---|---|
| Pain reported, not yet said gone | Left out. Nothing else in the workout steps up either |
| "No pain" said by the athlete, days 1 to 10 | The existing return steps: fewer sets, easier effort. **Never more than last time.** Not a promise that last time's weight is right: on these days the weight field opens itself so the athlete looks at it |
| Day 11 on | Progress from before the pain does not count. New steady workouts have to earn the step |
| Pain again | Starts over |

- **Compound, one-sided and supporting lifts count.** The question is "does this lift load the area?", through muscles, joints and what the hands hold, not "is it the main muscle?".
- **Swaps and additions** get the same lighter dose, and get it once. Closing and reopening the workout does not reduce it twice.
- **The rest of the body** keeps progressing once no pain is open.

## What the athlete reads

> **Not today**
> You said you're ill or under a new restriction, so there's no added training today.

The sentence is the one the rule already had. Someone whose answer was a mistake corrects it, and the workout opens again at once.

## Checks

| Check | Result |
|---|---|
| Engine tests on the real exercise library | 703 run, 0 failed |
| New gate tests | 18: every rule, every source, unknown exercises, interrupted workout, day 1 to 11, several areas, healthy athlete unchanged |
| App tests | 7 more: ill before and after building, corrected answer, own/coach/library, restart offline, pain after building, Watch report. [First full Mac run](https://github.com/jado-op/athle/actions/runs/51071214282): app, Watch and UI tests build; UI tests pass; 1,048 of 1,052 app tests pass, 3 are skipped (food log, switched off), **1 failed**. The app was right and the test wrong: it forgot that a sick day before the head injury still means two easy days. Test corrected in `86f3d56`; in the [second run](https://github.com/jado-op/athle/actions/runs/51205718760) **all 8 gate tests pass**, N23 included. That run failed on an unrelated older test that only works outside the first half hour after midnight; corrected. Its Watch and UI jobs got no Mac. **The [complete run on the Mac](https://github.com/jado-op/athle/actions/runs/51209734913) is green**: 1,050 app tests passed, 3 skipped, 0 failed; Watch builds |
| **Breaking each guard on purpose** | 20 deliberate faults in the gate and the weight rule. 18 were caught at once. One survivor led to a missing check, now added. The other is covered by a second line of defence; removing both is caught |
| Simulated athletes | 113, no safety violation |
| **Breaking the weight rule in the simulator** | At first **nothing** failed: none of the 111 athletes reached the situation. Two were added whose lifts were due for a step up; both now fail without the rule |

The gate's connection to the screens (start page, resume, voice, Watch) is only checked by the Mac tests and by reading, not by deliberately breaking it.
Tests and corrections have the same author. That is not an independent review.

### Still to be looked at on real devices

1. Say "ill" during a running workout: the calm page appears, rest timer, Lock Screen activity and voice stop, logged sets remain.
2. Force-quit mid-workout, report pain, reopen: affected exercises are out, finished ones stay.
3. Airplane mode, restart, start a workout while ill.
4. Watch away from the phone: report pain, start; then reconnect. The report arrives once.
5. The "Not today" page at large text sizes and in all seven languages.

## Decisions, not made here

| # | Question | Today | Who |
|---|---|---|---|
| S1 | May an athlete start their own workout on a game day, or after six days in a row? | Yes. ATHLE advises in its plan, does not forbid | Dominik, Jacob |
| S2 | Should "Track an activity" on the Watch warn when training is paused? It only records | Records without a word | Dominik, Jacob |
| S3 | "Sick / rest" closes everything, "I'm ill" leaves easy mobility. Same thing, two answers | Both kept as they were | Jacob, with a physician |
| S4 | Own and shared workouts and "Try it now" now follow the age and "needs a coach" limits, as plans always did. Athletes training without a coach may notice | Enforced | Dominik to confirm |
| S5 | A Watch out of reach can't know what was told to the phone | Uses the last plan it got | Technical limit; accept or show the plan's age |
| S6 | "Not sure" about being ill makes the day lighter. The app's text already promised that; the plan did not do it | Now true | Dominik to confirm |

## For a sports physician or physiotherapist

1. **What weight after pain?** ATHLE holds the last one. Nobody has checked whether it should start lower, and by how much.
2. **Is a fixed ten days right** for every area and every kind of pain? Which areas should never return on the athlete's word alone?
3. **When does a lift load an area?** ATHLE ignores muscles with a small share. Is that line right for shoulders, backs and knees?
4. **Left or right.** ATHLE doesn't ask. Both sides hold back, which is careful but may be more than needed.
5. **After illness:** are two days without training right, and for which symptoms not?
