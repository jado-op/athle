# Project 1: the Athlete Intelligence Foundation

Goal: ATHLE understands what an athlete says once, shows what would change, and changes it only after a yes. Started 2026-12-26 (Dominik). Direction: [P9](../DECISIONS.md). Place among the seven projects: [roadmap](../ROADMAP.md).

## What an athlete can do on this branch

Workout → **Something different today?** (or "See what changes" after telling ATHLE) → one live page: tap that practice is off, how many minutes there are, that there is no gym, and
**the workout on top changes with every tap, with the reason for each real difference below** → "Use this plan", or close and nothing happened → the change stays named over the workout, with Undo, until the day ends.
Chosen from three tappable versions: [comparison](day-change/README.md).

- Trying it saves nothing. The preview works on a copy of the day's answers, with the same planner that makes the real plan.
- If something changed in the meantime (a game moved, a late short night arrived, illness), the old preview can't be accepted; the new one is shown first.
- Pain, illness and head injury come first, in the preview, on accepting and on taking back.
- If nothing would change, it says so.

Code: `DayChanges`, `DaySandbox`, `PlanComparison`, `DayChangeView`. Tests: `PlanComparisonTests`, `DayChangesTests`, `DayChangeUITests`. What is covered and what isn't: [the twenty journeys](JOURNEYS.md). **On the branch only; not in master or a tester build.**

## Who owns which fact

No second store was built. Each fact keeps the one place it already has; the slice adds only a list of today's confirmed changes, on this phone, so they can be taken back.

| Fact | Kept in | Said by | Ends | Corrected by | Wins over |
|---|---|---|---|---|---|
| Today's pain | `PainStore`, `PainFollowUp` | Athlete only | Never by itself; only "gone" | A new answer | Everything |
| Illness, away, head injury | `DayStatusStore`, `IllnessStore` | Athlete only | Date said, or "well again"; head injury only in the Safety Center | Same places | Everything but pain |
| Practice on a date | `PracticeOverride`, then calendar, then weekday routine | Athlete, calendar, routine | With the day | One tap; stays when the calendar syncs again | Athlete over calendar over routine |
| Competition | `Competition` | Athlete, calendar | With the day | Games hub | A confirmed game over any training |
| What today is ("gym", "rest", "light") | `DayChoiceStore` | Athlete | With the day | Check-in, Tell, this page | The week plan, never safety |
| Can't train, no gym | `BusyDays`, `NoGymDays` | Athlete | With the day | Edit week, this page | The week plan |
| Time, equipment, tired legs, hard practice | `AthleteContextStore` (time said, days it applies to, source) | Athlete | The said day; tiredness after four silent days | A newer note replaces the older, which is kept as replaced | Usual time and equipment |
| Sleep, heart | `MeasuredSleepStore`, `HeartStore` | Watch | Read as "last night" only for that night | Health | A guess about the same night |
| The plan | `PlanStore` | ATHLE | Rebuilt on every change | Never by hand | – |

**Known gaps**, not hidden: `PracticeOverride`, `DayChoiceStore` and `NoGymDays` don't store *when* they were said. A calendar event that moves is a new event. A time zone change can move what was stored as a moment
rather than a day. A competition has no "maybe". Jacob's branch reads the same places into one value (`DayFacts`); once it is in master, this page should read that value instead of the places themselves.

## For the Twin later

What is already kept, and what a true look back over years would miss. Nothing new is collected for it.

| Kept | How long | Enough to recompute later? |
|---|---|---|
| Check-ins, workouts with every set, competitions and results, reflections | Until deleted | Yes, these are originals |
| Each day's decision with its reasons (`DecisionTraceStore`) | 90 days, phone only | It says what was decided, not everything the decision read |
| Pain reports, day answers, cancelled practices | The last 60 entries | **No.** After some months the reason a week was light is gone |
| The plan | Eight days ahead, overwritten | No, by design |
| What the Twin concluded | Recomputed each time | Yes, conclusions are never stored as facts |

Three rules follow: originals are never overwritten by a conclusion; a conclusion can always be thrown away and made again; whatever is kept longer needs a delete that truly deletes ([#24](https://github.com/jado-op/athle/issues/24)) **first**.
Keeping pain or day answers longer is therefore not proposed now.

## Three check-ins to try

Ask everything, ask only what's different, or ask nothing: [comparison and clickable prototype](check-in/README.md). Not in the app.

## Packages for review

Read against `master` (`5ac4cbc`) and Jacob's `claude/ux-fixes` (`4971bba`) on 2026-12-26. **Jacob's branch already contains everything of ours up to `0f4eecb`**: Project Zero corrections A1–A8, B1–B9, C3, C8, C10, N1–N6, N23 and the Campus work. They arrive with his branch; nobody needs to port them again.

| | Package | Commits | Status |
|---|---|---|---|
| **A** | All corrections up to stage 1C | up to `0f4eecb` | In Jacob's branch. Merges into master without a conflict if it should go first. Needs his recorded OK (safety) |
| **B** | A heavier weight needs two workouts at that weight (T13) | `6455435`, `ec3dc3e` | Ours only. Approved by Dominik. Waits for A |
| **C** | Real-app tests: ill athlete, head injury; the tapped tests get the exercise library; a button behind the tab bar is scrolled clear before the tap | `c78dd52`, `check.yml` part of `43dbe76`, `511ffe6` without its two `DayChange`/`LaunchTaps` tests and page | Ours only. Tests, one invisible name on the tab bar, and `check.yml` (shared: Jacob's OK). Tried on `5ac4cbc`: applies cleanly |
| **D** | Why were reps missing · next season · no more "stalled" | `3ca5e95`, `08096c6` | Ours only. Waits for B |
| **E** | Large text wraps, pictures without a release | `3e47e3c`, `app/Shared` part of `8ae640c` | Ours only. Independent. Tried on `5ac4cbc` and on `0d31f28`: applies cleanly. The rest of `8ae640c` (a shorter German button and its test) belongs to D, whose button it is |
| **F** | Something different today? | `fb3930a`, strip `c737388`, why panel `efc0208`, "was 46 min" `5d5dc2d`, safety rules see a tried game `1b05de6`, open pages hear that the exercises arrived `225bb8a`, Tell's answer clear of the keyboard, "Rest day · only if you feel like it" and the demo day with practice (the rest of `c22cbab`) | Ours only. **Jacob's `ChangeTodaySheet` asks the same question without preview or undo; there should be one.** Proposal: [his sheet stays the door and opens this preview](ONE-DOOR.md). **Only after Jacob's `1bc1c5a` and `024e431` (N074)**, see below |
| **G** | The minutes an athlete says are a limit; very short workouts say their real minutes; the plan names only what the workout contains | `415406b`, `a5a05b4`, `06c5507` (words only) | Ours only. [Before and after](time/README.md). Training behaviour: Jacob's OK before master |
| **H** | No English left in the other six languages, with a check; the evening message says the practice time in every language, not only in English | localization part of `b791db7`, `95a412f`, `e2884c2`, language part of `c22cbab`, `4e43e1a`, `8e5e4a4` | Fixes the tool that collects the words, and gives every sentence with a value its own translation ("race", "run" and "ride" were one word as a verb and as a noun). Jacob closed part of the same gap another way in `d5f201c` and in his own word list: a small conflict in `tools/l10n.mjs`, keep either |
| **I** | A new phone without a connection: the planned day keeps its name, nothing says "0 min" or offers to start an empty workout, and the exercises are asked for again when the app comes back | `a5d41ef` without its `DayChangesTests` part, listeners from `225bb8a` | Ours only. After H (three translated lines) |
| **J** | An explanation only names what the finished workout holds: no "pulling comes first" over ten easy minutes, no "0 min of work" | `8f0bad2` | Ours only. After H (two translated lines) |
| **K** | Tell: "the gym is open" against "the gym is closed" is asked, not decided; unused words stand before the button; "Das Gym ist zu" is understood | `9abca42` | With F (same screen) |
| **L** | Tell loses nothing in a longer message: a time beside another change, "an hour and 15 minutes", a limit until Friday, a game "now on Sunday", dumbbells although the gym is closed | `30f048d` | After K |
| **M** | Undo is whole inside a longer note; an own workout that needs more time or equipment than was said steps aside for that day; a moved game stays the same game and never appears twice next to the calendar's | `1eb602a`, `b97a9d3` ("Before: Team practice"), `ef2396b` (a practice day says that strength afterwards stays optional), `f9620c6` (reminders that go with an undo, checked by tests) | With F, after L. Four translated lines |
| **N** | Tell never reads the opposite of what was said ("verlegt" was corrected to "verletzt", "nicht viel Zeit" was 90 minutes); "the game got cancelled" without a day names the next one; "I got injured" without an area shows the existing safety line; practice's own length is never free time, and "but I can run" is shown as not used | `96dceb9`, `f68d928` | After L. The safety line is shown more often, its words are unchanged: Jacob's OK |
| **S** | The sore-knee correction, taken over from `claude/ux-fixes` (`1bc1c5a`, `024e431`, `c310a7e`) so that no tester ever sees F without it | `d1dd2fc`, `d3737b3` | Jacob's work, unchanged in effect. Arrives with his branch; safety, needs his recorded OK. 113 simulated athletes: 8 with a different workout, all on or right after a pain day |
| **O** | A lighter day names what made it lighter (pain, short night, hard workout, very hard evening, unsure if ill) instead of blaming a check-in nobody made; every exercise stands with its own reason; easy movement says why it is easy movement | `de2aec8` and the commit after it | Words only: 113 simulated athletes, 0 different workouts. After G, J. Pain and illness wording: Jacob's OK |
| **T** | Tell: the lengths of a workout's parts add up and no part is dropped ("30 min bike and 30 min weights" was 30 min of bike); "I trained for an hour yesterday", "I did 45 min legs", "I ran 20 min" are understood | the commit "Tell adds up a workout's parts" | After N |
| **U** | A cancelled practice doesn't cost the week its gym day when the freed day holds only easy movement (pain, no gym): the easy movement stays, the gym days go back to where they were; the parts of a workout's time add up to its total; open pain stays named on practice and game days | the commits "A freed day…", "The minutes of a workout…", `d6cfd8d` | After O. No change for the 113 simulated athletes (none of them has this day). It moves gym days: Jacob's OK before master |
| **V** | Large text and VoiceOver: a symbol inside a sentence is no longer read out by its name; a unit goes under its number, and the push-up count and "Why this?" get their own line when the text is very large; the picture walk checks what VoiceOver would stop at | `849f1eb`, `6a7b52a`, `47569e6`, `6d49dbe` | Ours only. Independent. Normal text sizes look the same |
| **W** | "Practice is on" counts after "Didn't go", with undo | the commit "Practice after all…" | With F |
| – | Studies, prototypes, pictures | `docs/project-zero`, `docs/project-one` | Never together with app code |

Joining this whole branch with Jacob's touches the same lines in nine files (`TellView`, `WorkoutTabView`, `LiveSessionView`, `GymStore`, `GymFocus`, `PlanStore`, the simulator, two test lists). Hours of work, not a rebuild.

## Open questions this project found

- **"No gym" can put a deep squat hold in front of a sore knee.** The review pictures of `a5fa524` show it: knee pain open, no gym, and the new easy workout holds a deep squat (an athlete can reach it without
  this page too). Jacob's `1bc1c5a` treats that hold as load on the knee, and his `024e431` (tidied in `c310a7e`) keeps such movements out of stretching, after-practice and travel workouts. Since 2026-12-28 both are on this branch (package S): the hold no longer appears with an open sore knee. Neither is in master, so package F must not go in before both.
- [A short night nobody answered, and a workout that pain adds](sleep-and-pain/README.md) (N24, N25): reproduced, nothing changed, decision needed.
- **A gym workout with nothing to train.** The review pictures showed "Upper body, 5 min" made of two warm-up drills. In a sweep of 1,152 made-up gym days it came up 114 times; the ones listed first
  all had pain in knee, shoulder and back at once. On this branch such a day is called what it is, easy movement, with the reason. Not solved: offering another part of the body instead is a training decision.
  Training behaviour, so Jacob's OK before master.
- **After this update, practices before the season may be announced once** as newly added, because ATHLE used to leave them out of the plan. To settle before master.
- **"Train as planned instead" can stand beside "Changed today … Undo"** on the Workout tab and reads as if it took the change back. It only lifts a lighter day, never pain or a missing gym. Jacob's page, nothing changed.
- **The plan depends on where the phone thinks a week starts** (N26). In a US region the week is planned Sunday to Saturday, in Germany Monday to Sunday; the week on screen is always Monday to Sunday.
  The same made-up athlete rested on Saturday in one and trained in the other. Each phone is consistent with itself. Nothing changed: it moves gym days, so Jacob's OK first.
