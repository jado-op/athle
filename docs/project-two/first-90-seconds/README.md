# The first 90 seconds

Project 2A, asked for by Dominik on 2026-12-29. A prototype beside the app. Nothing here changes the app, and nothing here is approved.
The review page lets you use everything: four ways to start, Jacob's rebuilt setup for comparison, and Home in 17 moments.

**Result:** keep the rebuilt setup and make it answer while people fill it in. No new concept clearly beats it on taps or words.

## What is real
- **Real:** every workout, length, reason, week and day change, and what concept C understands about days, games and equipment. The app's own
  Swift code from `claude/ux-fixes` at `1a1c628` runs in the page (WebAssembly). Some answers are recorded in advance so the page opens faster;
  they come from the same code.
- **Rebuilt by hand:** the look of the screens, and how C finds sport and experience in a message.
- **Proposal:** concepts A to D and three Home moments (day before a game, day after a game, before the optional check-in).
- **Invented:** all six athletes.

## The concepts
| | Idea | What speaks for it | What speaks against it |
|---|---|---|---|
| R | Rebuilt setup, seven pages | Built, short, safe | Nothing comes back until the last page |
| A | Same questions; workouts appear under the week while it is filled in | Shows what ATHLE does while you answer | Still page after page |
| B | "What would you like help with today?" | The countdown to a competition | One more decision before the sport; the doors ask nearly the same things |
| C | Say it in your own words | Few taps, easy to correct | Typing is slow; one of 12 messages was misread |
| D | One page of sentences, each can be tapped and changed; "Or say it in one go" inside it | Fixing a wrong sport takes 5 taps instead of 9 | A lot changes on one page |

## Counted and estimated
Six invented athletes, each concept, English and German, by script (`measured.json`). Eight birthday digits come on top everywhere.

| | R | A | B | C | D |
|---|---|---|---|---|---|
| Taps to the first real answer | 10–13 | 8–11 | 10 | 4–7 | 8–11 |
| Letters typed until then | 0 | 0 | 0 | 91–123 | 0 |
| Words until then | 211–222 | 184–222 | 197–198 | 208–255 | 199–239 |
| Pages up to the plan | 7 | 6–7 | 6 | 3 | 3 |
| Taps to the plan | 10–13 | 9–15 | 10 | 6–8 | 9–15 |
| Taps to the first saved set | 15–18 | 15–20 | 15 | 11–13 | 15–20 |
| Estimated seconds to the first real answer | 65–70 | 55–70 | 60–65 | 90–105 | 60–75 |
| Estimated seconds to having read the plan page | 75–85 | 80–100 | 80–85 | 110–125 | 80–105 |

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
| Part of the season | 6 of 48 | 38 of 48 | Day 2 |
| Position | 3 of 26 | 10 of 26 | Optional, under the sport |
| Goals | 4 of 48 | 9 of 48 | After the first workout |

It says how often an answer matters to the planner, not how much it matters to an athlete.
The later moments, up to the first season, are on the page under "Journey".

## The comparison with athletes
Rules, consent and notes: [usability test](../../project-zero/usability-test/README.md). Eight athletes, 20 minutes, their own sport and week.
Half start with the rebuilt setup (`#test-r`), half with D (`#test-d`). The phone stands alone, without names or counters; the numbers are folded away below it.
What to say, what to ask and when each concept is dropped is on the page under "Decide". Fix those limits before the first athlete.

## Not checked
No athlete, no real iPhone, no VoiceOver, no one-handed use, no native German reader, five languages missing. The planner's branch still has failing tests.

## Build it again
You need a checkout of the app with its content built.
1. `bridge/`: put the files of `tools/engine-sources.sh` and the generated files next to `Bridge.swift` in `Sources/athle`, then `build.sh` in the `swift:6.2` image with the WebAssembly SDK.
2. `node tools/pack-engine.mjs`, `node tools/data.mjs <checkout> page/data`.
3. Serve `page/` on port 8123. `node tools/measure.mjs <measured> <answers> en` (and `de`), then `merge.mjs` and `numbers.mjs`.
4. `node tools/shots.mjs <folder>`, `node tools/film.mjs <folder> <A|B|C|D|D2|home>`, `node tools/home.mjs`.
