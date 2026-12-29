# The planner in a browser

**Experimental and internal.** It runs ATHLE's real planning rules on a web page, so an idea can be tried with real answers before anyone builds it in the app. It is not a product, not a training service and gives no medical advice. Never point an athlete at it for actual training, and never connect it to real accounts. It holds invented athletes only.

## How it is built

`tools/engine-sources.sh` lists the app's planning files. `build.sh` copies them, compiles them twice (once for the browser, once for Linux to compare against) and packs the result into the page.

```bash
WASM_OPT=<binaryen's wasm-opt> sh tools/browser-planner/build.sh <work folder> <page folder>
```

Needs Docker, Node, the built content (`npm run build` in `content/`) and Swift's WebAssembly SDK in `<work folder>/sdk` (address at the top of `build.sh`).

| File | Job |
|---|---|
| `build.sh` | The whole build |
| `adjust.mjs` | The few lines that differ in a browser |
| `Bridge.swift`, `main.swift` | Take a question from the page, call the app's rules in the app's order, give the answer back |
| `data.mjs`, `words.mjs` | The app's exercise figures, content packs and German texts for the page |
| `about.mjs` | Stamps the build with the exact app sources it came from |
| `parity/` | The comparison with native builds |

## What is real

Everything that decides: session planner, week plan, gym focus and advisor, conditioning, session builder, safety gate, exercise knowledge and withdrawals, taper, Home's card and list, "Change today", Tell ATHLE's reading, all explanations. These files are copied unchanged.

**The only changes for the browser** (all in `adjust.mjs`; the build stops if the app's text no longer matches):

- two file writes without the "atomic" option,
- no download of new Tell ATHLE words, no notifications,
- the language comes from the page instead of the iPhone,
- days off are kept in memory, because the browser build crashes when a list is saved in the settings store,
- two small rules that sit in app-only files (days off, which competitions count for a taper) are cut out of those files at build time, never written again by hand,
- "now" is the page's chosen day.

## What is simulated or missing

| Not in the browser | What the page does instead |
|---|---|
| Saved workouts, check-ins, games | The question carries them ("last leg day: two days ago"). The exact sets are not known. Unless told otherwise, the trunk counts as trained whenever legs or upper body were, as in the app |
| Weight progression from logged sets | None. A new athlete has none either |
| Apple Health, watch, heart and sleep history | Only a typed or given sleep value |
| The glue in `TodayEngine`, `WeeklyPlan`, `DayFactsBuilder` | Repeated in `Bridge.swift` in the same order. **This is the part that can drift**, and why the check against the real app exists |
| Accounts, sync, teams, coach workouts, reminders | Not there |
| Screens | Drawn again for the web. A picture from the page is never a picture of the app |

So it can stand in for a **new athlete's** plan and for one changed day. It must not be used to judge plans after weeks of training; the simulation lab (`devportal/sim`) does that.

## When the planner must say no

- A question it does not fully understand (unknown sport, pain area, place, a misspelt field) is **refused**, naming the field. It is never answered as if the field were missing.
- Recorded answers exist for phones where the planner doesn't load. Each belongs to one exact question and one exact build. The page shows it only for that question, marked as recorded; anything else says the planner didn't load.
- The stamp in `engine/about.json` covers every shared app source, the bridge and the content. Changing any of them without a rebuild makes the stamp differ.

## Withdrawn exercises

The app has a built-in list of withdrawn exercises (empty today) **and** asks the server for a newer one. The browser has no server, so an empty list is only true for the moment it was built.

- `about.mjs --release <file or address>` stores the current release with its date; the page hands it to the planner.
- Without it the page says "Withdrawals not checked".
- The check withdraws an exercise that is really in use and fails if it still appears in one plan.

## Refresh after an engine change

1. Build the content, then run `build.sh`.
2. Run the comparison below. Any difference stops the refresh.
3. Record the page's fallback answers again (`docs/project-two/first-90-seconds/tools/measure.mjs`, `merge.mjs`).
4. Run `tools/living-check.mjs` in the same folder.

If `adjust.mjs` stops with "expected text not found", look at what changed in the app first.

## The comparison

```bash
node tools/browser-planner/parity/parity.mjs engines <page folder> <work folder>/pkg/.linux/release/athle .
```

Asks both builds the same 313 questions for 77 invented athletes: eleven sports, a known and an unknown season, experience levels, places, time limits, games, training days, pain, illness, travel, days off, one withdrawn exercise, and five questions that must be refused. Every decision, exercise, set, repetition, minute and sentence has to match.

This proves the *browser* computes like a native build. It does not prove that `Bridge.swift` calls the rules like the *app* does. That is the job of `.github/workflows/parity-app.yml`: the iPhone app answers the same questions in a simulator (`parity/PlannerParityTests.swift`) and `parity.mjs app` compares. Current results are in `docs/project-two/living-week/README.md`.

The first app run (29 December) found one real gap and one false alarm. The gap: `Bridge.swift` never told the engine that a new athlete's first two strength sessions are lighter, so the browser planned them heavier than the app; the bridge now says so (breaks of 14 days or more are not simulated). The false alarm: the app keeps a built workout for two minutes without the athlete's id, so one invented athlete was handed the previous one's plan; the test now starts clean for each. On a phone with one athlete that cannot happen.

The second app run found that 62 of 68 athletes matched. The six others were again our bridge, not the app: it didn't pass on that reported pain makes the whole day lighter (five athletes got stretching or intervals where the app gives easy movement, or nothing until the check-in), and it counted travel for today only. In every pain case the app was the more careful one. The bridge now asks the app's own rule (`ReadinessRule`), all 68 match, and nine harder cases on pain and travel were added so it can't slip back.
