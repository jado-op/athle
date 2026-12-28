# Three ambitious ideas, tried with the app's own code

Can today's engine carry them? Everything here is invented: messages, athlete, weeks. No app code was changed.
All tables: [results.md](results.md). Run again: `sh run.sh <repo> <empty folder>` (Docker, Python; mostly compile time).

## 1 · Bring the message: not ready on the built-in rules alone

40 team messages in English and German; the facts in each were written down before the first run.

| Right | Partly | Missed | Wrong |
|---|---|---|---|
| 13 | 7 | 11 | **9** |

"Wrong" = a wrong date or time, the opposite, or something the message didn't say. After the first run one rule of counting
was made clearer: the right first day with too few days counts as "partly" (two messages moved from wrong to partly).

The nine wrong ones:
- **The opposite** (2): "Das Spiel am 25.01. ist abgesagt" offers the game again; "Das Training … entfällt" offers a practice.
- **Changes** (2): "moved to Sunday the 19th" becomes Sunday the 12th; German "verlegt" offers only the old day.
- **Weekday plus date** (1): "Saturday the 18th" becomes the 11th.
- **Arrival taken as start** (1): "meet at 9:15, kickoff 10:30" becomes 9:15.
- **A table's "Away"** (1) becomes a week away from home.
- **Another team's game** (1) is offered as the athlete's own.
- **A trip next week** (1) also says "no gym" today.

Lists and tables are mostly missed: of five, none was read fully.

**The redesign branch reads better:** 22 right, 3 partly, 6 missed, 9 wrong ([table](results-redesign.md)). "Das Spiel … ist abgesagt" and
"Saturday the 18th" are right there. What stays wrong matters most: "Das Training … entfällt" still offers the practice (40), departure or arrival taken as the start (07, 09), and "auf den 19.01. … verlegt" gets the
time 19:01, made from the date (21). Two of its nine are strict counting: in 10 it also offers a practice the message does name, in 23 the right day without the new time.

The athlete confirms before anything is saved. That catches a strange offer. It does not catch a believable one
(right game, wrong hour), and a missed line only shows as "not used".

A rule-based reader on the phone would need: one event per line or table row with the header's meaning; weekday and date
checked against each other; arrival, departure and start kept apart; date ranges; cancel and move words in every language;
which team is meant; a time for practice (there is no place to save one today); and the original line shown beside each offer.

**Not tested:** text from a photo needs Apple's on-device text recognition, and newer iPhones also let Apple's on-device
model read the message (`TellModelReader`). Neither runs here, so results on such a phone may differ. The messages were
written by one author, not collected from teams.

## 2 · Try it first: the engine can do it

Mia (invented), 17, soccer midfielder, in season. One week, six changes, planned by the lab's simulator, which copies the
app's steps. Five weeks take under half a second on this computer, loading included; an iPhone was not measured.
Five of the six changes alter the week. What looks wrong and should be settled before anyone sees a preview:

- **Exam week changes nothing.** The reason "exam" appears, the workouts are identical.
- **An extra practice adds gym time**: 63 instead of 55 minutes, because Wednesday's 15 minutes become 23 on Tuesday.
- **A trip adds training too** (63 minutes), and the day before the game has leg work instead of the short game-eve workout.
- **Moving the game** also changes the next Monday (legs → recovery). A preview must look past Sunday.

These are observations for a coach to judge, not proof of a mistake.

`prototype-data.json`: `athlete`, `weeks[]` → `id`, `title`, `comparedWith`, `minutes`, `nextMonday`,
`days[7]` (`day`, `date`, `game`, `practice`, `skipped`, `gate`, `reasons` as codes,
`workout` or null: `kind`, `focus`, `title`, `minutes`, `main[]`, `items[]` with `name`, `dose`, `block`, `role`) and
`changes[]` (`day`, `before`, `after`, `removed`, `added`, `otherDose`).

## 3 · Rules from people you trust: possible, but not with today's inputs

1,392 invented days, 29 sports.

| Rule | Today | With a test filter (not in the app) |
|---|---|---|
| No jumping | "No room to jump" still leaves a jump on 63 days (128 with nothing set) | 0 by the exercise fields, 29 days by the words |
| No running | "No room to run" still leaves running on 763 of 804 days | 0 by fields, 64 by words; 584 days get clearly shorter |
| No overhead pressing | No input | 0 by fields, 16 by words |
| No legs the day before a game | No main leg lift on 174 such days, but 168 have light leg work | Someone must say what "no legs" means |
| At most 20 minutes | 12 of 1,392 workouts are longer, at most 22 minutes | – |

The word check is rough: "pass down the line" or "drive like a jump" are not violations, but skipping drills are.
Reporting knee pain instead removes every jump and also every main leg lift (558 → 0), and it would be untrue.

Mia's in-season week has no jumps, so "no jumping" changes nothing there. A pre-season week is included for that:
Explosive Wall Reach Jump → Medicine Ball Rotational Throw; Split-Squat Jump → Med-Ball Scoop Toss.

**Missing:** a saved rule with who said it, what, and until when; one more reason in `ExerciseEligibility`, the gate shared by
the builder, editor, swaps and live additions; "overhead", "jump" and "run" marked by a person on every exercise, sport drills
included (697 are only marked "skill"); and a clear answer when a rule can't be kept. What a rule means, and when it ends, stays with the
person who gave it. This says nothing about whether any restriction is right for anyone.
