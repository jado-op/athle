# The first 90 seconds

Project 2A, asked for by Dominik on 2026-12-29. A prototype beside the app. Nothing here changes the app, and nothing here is approved.
The review page lets you use everything: four ways to start, Jacob's rebuilt setup for comparison, and Home in 18 moments.

**Result after round two (Project 2B):** a fifth concept, [E · the living week](../living-week/README.md), is the candidate to test against the rebuilt setup. It isn't faster; it explains more. Until athletes have tried it, the rebuilt setup stays.
Round one had ended with "keep the rebuilt setup and make it answer while people fill it in". E is that idea, worked out. This page keeps all numbers and tools; the reasoning for E is in its own document.

## What is real
- **Real:** every workout, length, reason, week and day change, and what concept C understands about days, games and equipment. The app's own
  Swift code from `claude/project-2b-foundation` runs in the page (WebAssembly). Some answers are recorded in advance so the page opens faster;
  they come from the same code.
- **Rebuilt by hand:** the look of the screens, and how C finds sport and experience in a message.
- **Proposal:** concepts A to E and three Home moments (day before a game, day after a game, before the optional check-in).
- **Invented:** all seven athletes. Six go through the setups; Maya, with a sore knee from before, only appears on Home.

## The concepts
| | Idea | What speaks for it | What speaks against it |
|---|---|---|---|
| R | Rebuilt setup, seven pages | Built, short, safe | Nothing comes back until the last page |
| A | Same questions; workouts appear under the week while it is filled in | Shows what ATHLE does while you answer | Still page after page |
| B | "What would you like help with today?" | The countdown to a competition | One more decision before the sport; the doors ask nearly the same things |
| C | Say it in your own words | Few taps, easy to correct | Typing is slow; one of 12 messages was misread |
| D | One page of sentences, each can be tapped and changed; "Or say it in one go" inside it | Fixing a wrong sport takes 5 taps instead of 9 | A lot changes on one page |
| E | One week from the first page to Home; everything is said and answered inside it | Says what it doesn't know; a wrong sport takes 3 taps | More words; athletes may not find that a day can be opened |

## Counted and estimated
Six invented athletes, each concept, English and German, by script (`measured.json`). Eight birthday digits come on top everywhere.

| | R | A | B | C | D | E |
|---|---|---|---|---|---|---|
| Taps to the first real answer | 10–13 | 8–11 | 10 | 4–7 | 8–11 | 8–15 |
| Letters typed until then | 0 | 0 | 0 | 91–123 | 0 | 0 |
| Words until then | 211–222 | 184–222 | 197–198 | 208–255 | 199–239 | 204–290 |
| Pages up to the plan | 7 | 6–7 | 6 | 3 | 3 | 6 |
| Taps to the plan | 10–13 | 9–15 | 10 | 6–8 | 9–15 | 9–16 |
| Taps to the first saved set | 15–18 | 15–20 | 15 | 11–13 | 15–20 | 14–19 |
| Estimated seconds to the first real answer | 65–70 | 55–70 | 60–65 | 90–105 | 60–75 | 60–85 |
| Estimated seconds to having read the plan page | 75–85 | 80–100 | 80–85 | 110–125 | 80–105 | 85–110 |

The seconds are an **estimate** from words, taps and letters. Nobody has been timed. "90 seconds" stays a hypothesis.

## Which questions are worth asking
One answer changed at a time for 48 invented athletes, decided again by the planner (`tools/worth.mjs`).

| Question | First workout changed | Week changed | When |
|---|---|---|---|
| Practice days | 48 of 48 | 48 of 48 | Setup |
| Games | 48 of 48 | 48 of 48 | Setup |
| Strength experience | 21 of 48 | 34 of 48 | Setup |
| Sport | 16 of 48 | 48 of 48 | Setup |
| Birthday | 13 of 48 | 34 of 48 | Setup, also for the age limit and consent |
| Place and equipment | 11 of 48 | 48 of 48 | Setup, not for beginners |
| Part of the season | 4 of 48 | 38 of 48 | Day 2 |
| Position | 3 of 26 | 11 of 26 | Optional, under the sport |
| Goals | 4 of 48 | 8 of 48 | After the first workout |

It says how often an answer matters to the planner, not how much it matters to an athlete.
The later moments, up to the first season, are on the page under "Journey".

## The comparison with athletes
Rules, consent and notes: [usability test](../../project-zero/usability-test/README.md). Twelve athletes, 25 minutes, their own sport and week.
Each uses two of the three versions (`#test-r`, `#test-d`, `#test-e`), every pair in both orders. The phone stands alone, without names or counters; the numbers are folded away below it.
What to say, what to ask and when each concept is dropped is on the page under "Decide". Fix those limits before the first athlete.

## Not checked
No athlete, no real iPhone, no VoiceOver, no one-handed use, no native German reader, five languages missing.

## Build it again
The planner and the page's data come from [tools/browser-planner](../../../tools/browser-planner/README.md).
1. `sh tools/browser-planner/build.sh <work folder> docs/project-two/first-90-seconds/page`
2. `node tools/browser-planner/parity/parity.mjs engines …` must say that both builds answer the same.
3. Serve `page/` on port 8123. `node tools/measure.mjs <measured> <answers> en` (and `de`), then `merge.mjs` and `numbers.mjs`.
4. `node tools/shots.mjs <folder>`, `node tools/film.mjs <folder> <E|E2|A|B|C|D|D2|R|home>`, `node tools/home.mjs`.
