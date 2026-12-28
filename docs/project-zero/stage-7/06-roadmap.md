# Proposed roadmap

> **Replaced by the [master roadmap](../MASTER-ROADMAP.md)** (2026-12-25). Kept for its reasoning and details.

To discuss. **What everything supports:** *Tell ATHLE once. See what changes. Try it before you decide.*

**No dates on purpose:** steps wait for people (reviews, athletes, professionals) more than for code. A step begins when the one before it meets its test.

| Step | What | Who | Done when | Waits for |
|---|---|---|---|---|
| **1 · Bring it home** | Jacob's safety fixes S1 to S5, our corrections, then his redesign. One after the other, each reviewed by someone who didn't write it | Jacob and Dominik with their sessions | On master, all checks green, one tester build, tried on a real iPhone and Watch | Jacob back on 28 December; J0 to J6; the clinician for wording |
| **2 · Make it true** | Today's facts with source · dates that stay put after a flight · calendar events keep their identity · told time is the planned time · past days stop changing the future | Claude, coordinated with Jacob's branch | The same 12 days give the same answer on every screen. The time zone table is right everywhere | Z2, step 1 |
| **3 · Make it visible** | One Home card in the chosen look · the comparison behind "You said → we changed" · undo · sentences for the 47 reasons without one | Jacob's design, Claude's comparison | The card appears only when the workout differs. Readable at the largest text | Z1, Z3, step 2 for "based on" (the comparison itself can start earlier) |
| **4 · Ask athletes** | Five to eight athletes, invented profiles, consent. Same day given to three competitors by adults | Dominik | Most can say what changed and why, without help. If not: change it before step 5 | A build they can hold |
| **5 · Give the year a shape** | First and last day, importance, confirmed, zone · camps and trips · more than one sport · look back at season's end · later blocks | Claude, coach for every amount | The 13 calendars are planned without a contradiction. The coach has signed off the amounts | Z5, coach, readable by older versions |
| **6 · Learning that grows** | Outside review of the pilot · 40 ideas, 160 activities · a lesson at the moment of a reason · then stored answers | Claude, reviewer | Reviewer agrees, athletes understand, blind reading at chance | Privacy, deletion and sync: #24, #22, #34, #12 |
| **7 · The Twin as development** | Four lines over months, body map second, words before numbers | Both | Each statement shows its count. Patterns still hold in later weeks | Steps 2 and 5, statistician, D1 |

## The same roadmap, sorted by what it is for

As asked for in the [vision](../../VISION.md). Order within a group = athlete value, importance, what depends on it.

| Group | What belongs here | Steps |
|---|---|---|
| **Essential foundations** | One list of today's facts · events with an end, importance and a fixed day · backup, sync and deletion that hold on two devices · readable at every text size | 2, 5 |
| **Worth protecting** | One decision a day · pain, illness and head injury first · comparing only with oneself · works offline, without account or watch · privacy from coaches and parents · all sports · the live workout · checked Campus sources | every step |
| **Corrections for trust and safety** | S1 to S5 · every way into a workout behind the gate · no reason without a change · no score that doesn't know yet · our branch reviewed and on master | 1, 2 |
| **Improvements** | Seven-question start · one Home card · Workout shows today and this week · better Campus questions · weights that can come down | 3, 6 |
| **Distinctive ATHLE capabilities** | "You said → we changed", true and undoable · the open plan · season look back | 3, 5 |
| **Zero-to-one experiments** | Quiet by default · Rules from people you trust · Try it first · Bring the message · You plan, it checks · Then and now | beside 4, built only after their test |
| **Long-term research** | Patterns that hold up · small personal tests · growing bodies (professionals only) · the Twin over years | 7 |
| **We choose not to build** | Rankings and leagues · injury forecasts · food and weight tracking · a view for coaches or parents into private answers · outside AI for athlete data · a photo of the gym · more exercises as a goal | – |

### The experiments, cheapest first

| Experiment | Costs | Go on if | Stop if |
|---|---|---|---|
| **Ask ten athletes** "Show me the last change to your plan" and "What did someone last tell you not to do, and where is it written?" | Some conversations | Both happened to most in the last month | Rare: *Bring the message* drops out |
| **Quiet by default** against the daily check-in, on paper, then two weeks each | Two versions of one screen | More true exceptions reported with fewer questions | Pain stays unsaid more often |
| **Rules from people you trust:** three physios read the list | Two pages | They can state their usual limits with it | They find it dangerous or useless |
| **Try it first:** the [prototype](../zero-to-one/prototype/index.html) with eight athletes | Exists | They look before deciding and can say what they give up | They read it as permission or forecast |

**An experiment becomes a task only when athletes have shown that they want it** and the eleven tests in the vision are answered in writing.

## At the same time, without waiting

- Dominik: send the two short packages. Find the clinician. Prepare the athletes' test.
- Claude: small corrections of confirmed faults without a new training rule, tests first. The comparison of two plans as a separate, tested part.
- Jacob: the plan for deletion on the server, the readable health facts already stored there.

## Not on this roadmap

More sports, more exercises, more health charts, nutrition logging, outside AI, coach marketplace, rankings, Android. Each may be right one day. None makes "it listens" better now.

## What would make us change the order

- Athletes don't notice or don't care about the change → stop at step 4 and rethink Z1.
- A competitor already does it as clearly → lead with the season (step 5).
- The coach rejects parts of the engine → that comes before everything visible.
- A safety fault in a tester build → always first.

## Two alternatives

**Launch first:** steps 1 and 4, then the App Store, the rest later. Faster feedback from real people. But the first impression is made with contradictions we know of. Reasonable only if step 1 is complete.
**Season first:** step 5 before 3. Strongest for keeping athletes over years. But the change stays invisible, and the coach's amounts are missing.
