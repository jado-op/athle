# The living week

Project 2B, asked for by Dominik on 2026-12-29. Concept E is a working prototype beside the app. Nothing here is on master, released or deployed, and it doesn't replace the setup.

**Result:** E is the candidate to test against the rebuilt setup. It isn't faster. It explains more, a wrong sport takes 3 taps to fix instead of 9, and the week an athlete fills in is the week they find on Home. Whether athletes see it that way, nobody knows yet.

## What it is

One week is on the screen from the first page to Home, and everything the athlete says happens inside it.

| Step | What the athlete sees | What ATHLE knows after it |
|---|---|---|
| First page | The dots of the logo become the days | Nothing |
| Sport and birthday | Their sport's own words from here on | Words, age rules, consent |
| The week | They tap or draw practice and games into the days, or say it in a sentence. What was read from a sentence is drawn hollow until they confirm | Which days are taken. **Still no workout:** the page says what isn't known yet |
| Two circumstances | Experience and place. The workouts land in the days as they answer | Enough for a plan |
| The first plan | The same week, now with ATHLE's part and the reason inside the day it belongs to. Every answer is a chip and can be corrected there | Confirmed plan |
| Pain and illness | Two questions before the first Start | Whether it is safe to begin |
| Home | The week comes along, small | – |

Trying a change ("What if the game is a day earlier?") uses the same week with a dashed edge, and says "Not saved yet". Undo and "Put it back" are always there.

## Compared

Six invented athletes by script, English. Eight birthday digits come on top everywhere. All numbers: [`measured.json`](../first-90-seconds/measured.json), the page "Compare".

**Counted**

| | R · Rebuilt setup | D · One page | E · Living week |
|---|---|---|---|
| Questions answered | 5 | 4–5 | 5 |
| Pages up to the plan | 7 | 3 | 6 |
| Taps to the first real answer | 10–13 | 8–11 | 8–15 |
| Words on screen until then | 211–222 | 199–239 | 204–290 |
| Taps to the plan | 10–13 | 9–15 | 9–16 |
| Words up to and on the plan | 245–268 | 284–361 | 290–374 |
| Taps to the first saved set | 15–18 | 15–20 | 14–19 |
| Taps to fix a wrong sport | 9 | 5 | **3** |
| Taps to take out a wrong practice day | 3 | 4 | 3 |
| Closed halfway, opened again | same page, same answers | same page, same answers | same page, same answers |
| Letters that must be typed | 0 | 0 | 0 |

**Estimated** seconds, from words, taps and digits. No person was timed.

| | R | D | E |
|---|---|---|---|
| Seconds to the first real answer | 65–70 | 60–75 | 60–85 |
| Seconds to having read the whole plan page | 75–85 | 80–105 | 85–110 |

**Judgment, not measured:** R gives nothing back until its last page. D is shortest in pages but changes a lot under the athlete's eyes. E costs more reading and more taps and is the only one that says what it doesn't know. Its biggest risk is that athletes don't find that a day can be opened or drawn.

## Asking athletes

Twelve athletes, two of the three versions each, every pair in both orders. Links without names or numbers: `#test-r`, `#test-d`, `#test-e`. The script, the questions and the limits that decide are on the page under "Decide". Two questions carry it:

- Before: "What do you know about your training this week?"
- After: **"What do you understand about your training now that you did not understand before opening ATHLE?"**

E replaces the setup only if at least as many athletes can say what they do today and why, six of eight fix a wrong day alone, and seven of eight know whether a tried change is saved. One athlete who believes they can train although something hurts stops any version. Liking comes last. Rules and parental consent: [usability test](../../project-zero/usability-test/README.md).

## Plans the real planner made

Invented athletes, Tuesday 6 October 2026, 15:40, first day with ATHLE. Everything in the table comes from the app's own rules.

| Athlete | Today | The week |
|---|---|---|
| Ski racer, 17, lifts regularly, gym. Training Saturday and Sunday, race in 11 days | Full body, 21 min | Tue 21 min · Thu 26 min · Sat, Sun training · Mon 27 min |
| … only 20 minutes today | Full body, 18 min. One exercise and the closing stretch are gone | Otherwise the same |
| … no gym today | Full body, 20 min. Squat with the hands at the chest instead of the goblet squat, planks instead of the bird dog | Otherwise the same |
| Linebacker, 16, the basics, gym. Practice Monday to Thursday, game every Friday | After practice, 20 min: "No free day this week, so strength comes after practice." | Sun full body 21 min · Mon after practice 20 min |
| Soccer player, 14, new to strength, no equipment. Practice Tuesday and Thursday | Practice only | Wed 15 min · Fri 14 min · Mon 15 min |
| Volleyball player, 22, many years of lifting, off-season | Full body, 24 min | Thu 29 min · Mon 29 min |
| … knee hurts | Upper body, 13 min: "It leaves out what hurts." | The next days still show full body. Whether it is right then, the pain question decides again before each Start |
| … sick | Nothing | Nothing before Thursday, and only after the two safety questions |

Two athletes with the same answers can differ by a few minutes, because exercises rotate from athlete to athlete.

Writing these examples showed one more mistake: a linebacker on their first day read "Your legs haven't lifted for a week." ATHLE can't know that. Now it says what it plans: "One leg lift for strength this week." The rule itself is unchanged.

## The eight findings

| # | Finding | Where it was | Cause | Now |
|---|---|---|---|---|
| 1 | Home doesn't mention tomorrow's game when practice is today | App | The card shows practice, the game stood in "Next", below the visible part | Date line says "Game tomorrow". Tested |
| 2 | "Easy movement" twice, with different lengths | App | The day's workout can itself be easy movement, and the list still offered the optional one | Not offered beside it. Tested |
| 3 | Evening questions hide the finished workout and ask about practice again | App | The evening card replaced the confirmation, and Home and the evening page each asked | Finished stays named until midnight; asked once. Tested |
| 4 | One game or a weekly game changes the first workout | Planner, **correct** | A weekly game also takes the next Friday and Saturday, so the workouts move to after practice earlier that week. Today's workout was the same in all 1,560 pairs tried | No change. The living week asks "Only this one" or "Every Saturday"; the rebuilt setup can't record a weekly game |
| 5 | Home announces a first workout after one is done | App | The practice and game cards checked "first day" but not "first workout done" | They name the finished workout. Tested |
| 6 | The after-practice workout can be started before practice | App, setup's last page only | That page said "Do it after practice" beside a Start button | No Start before practice, as on Home. Tested |
| 7 | German Tell reads practice days as games | App | "Ich spiele Tennis" made the whole sentence about a game | Practice days are practice days. Tested, and asked again of the finished build |
| 8 | A gym explanation for someone without a gym | App | The sentence for a first workout always said "gym" | It names no gym when there may be none. Tested |

None of these changed a training rule. The corrections are on the foundation branch and in none of Jacob's.

Seen along the way, not changed: a beginner with four practices and a game gets no workout for ten days (planner's rule for full weeks); "Mon Wed Fri practice" isn't understood by Tell, "Monday through Thursday" is read as next week only.

| New, also not changed | What happens | Where it belongs |
|---|---|---|
| Later days ignore pain | An open sore spot counts for today only. Thursday still says "Legs · 48 min". Nothing unsafe can be started, because the question comes again each morning, but the week promises something it can't know. The prototype shows "Workout?" instead | Display only: week strip and Tomorrow, with the living week. **Done on the 2C branch (1 January 2027)**: a later workout that loads the sore place says it was planned without the pain |
| Later days repeat themselves | The week ahead doesn't assume that the workouts in between happen. 22 of 68 invented athletes see the same title every day, mostly "Full body" | Project 3, [what goals change](../goal-intelligence/README.md) |
| "Change today" after the workout is done | Still offers "Less time" and "No gym" for a finished workout | With the Home screen |

## Does the browser decide like the app?

**Browser against native build:** 313 questions, 77 invented athletes, 11 sports, and all 313 answers are the same. Five of them must be refused and were. "Single-side Goblet Squat", withdrawn as a trial, was in 66 plans before and in none after.

**Browser against the real iPhone app:** 77 invented athletes, asked inside the real app on an iPhone simulator at GitHub: all 77 plans are the same. These are athletes without a training history; the app test doesn't fill one in, so plans after weeks of training are **not** compared.

How it is built, what is simulated and what must never be done with it: [browser planner](../../../tools/browser-planner/README.md).

## What can be used in the app

| Part | State |
|---|---|
| Corrected Home, evening, Tell and setup rules | In the app's code on the foundation branch, waiting for a review |
| `DayFacts` as the one source for "what is true now" | In the app's code, extended. [Time](../temporal-model.md) |
| Hold-and-draw week with VoiceOver-friendly buttons, chips that correct an answer, the dashed "not saved" week | Prototype. The behaviour is settled; the app needs one SwiftUI week view for setup, Home and trying a change |
| The order and rules of Home | [Home model](../home-model.md) |

## How far each part is

| | Logic | UI | Interaction tried | Automated tests | Looked at | Accessibility | Real device | Athletes |
|---|---|---|---|---|---|---|---|---|
| Concept E, prototype | yes | yes | yes | yes | yes, 6 athletes, 2 languages, small, dark, large text | labels, focus and reduced motion by script; no screen reader | no | no |
| Home corrections, app | yes | yes | on a simulator, by script | yes | not yet: pictures exist of the combined app, not of these corrections | no | no | no |
| Browser planner | yes | – | – | yes | – | – | – | – |

## Open decisions

| Question | Who |
|---|---|
| May today's workout stand before the optional check-in? A bad night would then go unheard on silent days | Dominik and Jacob |
| Which of the [goal options](../goal-intelligence/README.md) should Project 3 take up? Some need a coach | Dominik, a professional |
| Games without a time stored as a day, not a moment | Jacob (server) |
| Whether E replaces the setup | Athletes |
