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

<!--COUNTED-->

**Estimated** seconds, from words, taps and digits. No person was timed.

<!--ESTIMATED-->

**Judgment, not measured:** R gives nothing back until its last page. D is shortest in pages but changes a lot under the athlete's eyes. E costs more reading and more taps and is the only one that says what it doesn't know. Its biggest risk is that athletes don't find that a day can be opened or drawn.

## Asking athletes

Twelve athletes, two of the three versions each, every pair in both orders. Links without names or numbers: `#test-r`, `#test-d`, `#test-e`. The script, the questions and the limits that decide are on the page under "Decide". Two questions carry it:

- Before: "What do you know about your training this week?"
- After: **"What do you understand about your training now that you did not understand before opening ATHLE?"**

E replaces the setup only if at least as many athletes can say what they do today and why, six of eight fix a wrong day alone, and seven of eight know whether a tried change is saved. One athlete who believes they can train although something hurts stops any version. Liking comes last. Rules and parental consent: [usability test](../../project-zero/usability-test/README.md).

## Plans the real planner made

<!--EXAMPLES-->

## The eight findings

| # | Finding | Where it was | Cause | Now |
|---|---|---|---|---|
| 1 | Home doesn't mention tomorrow's game when practice is today | App | The card shows practice, the game stood in "Next", below the visible part | Date line says "Game tomorrow". Tested |
| 2 | "Easy movement" twice, with different lengths | App | The card and the list each worked it out | One source, shown once. Tested |
| 3 | Evening questions hide the finished workout and ask about practice again | App | The evening card replaced the confirmation, and Home and the evening page each asked | Finished stays named until midnight; asked once. Tested |
| 4 | One game or a weekly game changes the first workout | Planner, **correct** | A weekly game also takes the next Friday and Saturday, so the workouts move to after practice earlier that week. Today's workout was the same in all 1,560 pairs tried | No change. The living week asks "Only this one" or "Every Saturday"; the rebuilt setup can't record a weekly game |
| 5 | Home announces a first workout after one is done | App | "First" was read from the join date, not from what was done | Tested |
| 6 | The after-practice workout can be started before practice | App, setup's last page only | That page didn't ask the rule Home asks | Same rule. Tested |
| 7 | German Tell reads practice days as games | App | "Ich spiele Tennis" made the whole sentence about a game | Practice days are practice days. Tested, and asked again of the finished build |
| 8 | A gym explanation for someone without a gym | App | The sentence didn't look at the equipment | Says what is true. Tested |

None of these changed a training rule. The corrections are on the foundation branch and in none of Jacob's.

Seen along the way, not changed: a beginner with four practices and a game gets no workout for ten days (planner's rule for full weeks); "Mon Wed Fri practice" isn't understood by Tell, "Monday through Thursday" is read as next week only.

## Does the browser decide like the app?

<!--PARITY-->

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
| Home corrections, app | yes | yes | <!--APPUI--> | yes | <!--APPLOOK--> | no | no | no |
| Browser planner | yes | – | – | yes | – | – | – | – |

## Open decisions

| Question | Who |
|---|---|
| May today's workout stand before the optional check-in? A bad night would then go unheard on silent days | Dominik and Jacob |
| Which of the [goal options](../goal-intelligence/README.md) should Project 3 take up? Some need a coach | Dominik, a professional |
| Games without a time stored as a day, not a moment | Jacob (server) |
| Whether E replaces the setup | Athletes |
