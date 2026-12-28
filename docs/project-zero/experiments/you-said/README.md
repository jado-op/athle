# You said → we changed: is it true?

Every made-up day is planned twice by the real engine: without and with one answer of the athlete. Same seed, so any difference comes from the answer.
29 featured sports × 3 phases × 2 athletes (14 and new, 17 and trained) = 174 days, 14 answers, 2,436 pairs. [Results](results.md).

**What it shows**

- The engine is repeatable: 174 of 174 days come out the same when planned twice. So "what changed" can be computed and never needs to be guessed.
- A *reason* is not a *change*. In 174 of 2,436 pairs the engine gave its reason and the workout stayed the same: exam week 55, short nights 55, feeling lower than usual 29, a very hard evening 29, three others 2 each. Mostly in season, where the workout is already short.
- No workout changed without a reason.
- 13 changed workouts were neither shorter nor lighter, 26 kept the same minutes. So comparing minutes alone isn't enough.
- "I have 20 minutes" came out at 22 in the example below the table. Small, but the athlete said 20.

**What it doesn't show:** whether a change is right, or how often real athletes give these answers. The gym history is the same for all days (three days since each region), weights are left out, and the app adds facts the lab doesn't have.

**Run it:** put the engine sources (`tools/engine-sources.sh`), the lab's runner up to `MARK: - Meta` and `twice.swift` into one `main.swift` of an executable package, build the content, set `AOS_CONTENT_DIST` to `content/dist`, run with Swift 6.
