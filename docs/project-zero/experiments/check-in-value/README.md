# Which morning answers can change today's workout?

**Answer: fewer than half of them, and most of those do the same thing.** Leaving out pain, illness and "what's on today", the check-in offers 17 answers other than the usual. On a typical morning only 6 of them change the workout: slept under 6 hours, slept poorly, low energy, very sore, stressed, very stressed. Five of the six give exactly the same lighter workout.

So a quiet morning loses little if there is always a one-tap way to say **pain, ill or tired**, with two conditions: the app keeps reading the watch, and what's on today stays easy to change.

We planned 435 invented days (29 sports, three seasons, ages 14 to 18) with the app's real rules, then changed one answer at a time. 272 of the days have a workout.

| Question | First answer that changes something | Days it changes (of 272) | Same as "low energy"? |
|---|---|---|---|
| Sleep hours | Under 6 h | 243, but 0 when a watch measured the night | yes |
| Sleep quality | Poor | 243 | yes |
| Energy | Low | 243 | - |
| Soreness | High | 243 | on 122 days |
| Mood | Stressed (first week: very stressed) | 243 | yes |
| Ill? | Not sure / Yes | 243 / 272 (no workout) | "Not sure": yes |
| Pain | Any, even a little | 243 to 272 | no |
| What's on today | Anything different from the plan | 156 to 272 | no |

Where 29 days are missing, it is the day after a game: only the explanation changes.

"Lighter" usually means fewer sets (155 days, on the middle day 10 sets and 15 minutes less). On 40 free days the workout is dropped.

## Four ways of asking

| Way | Questions | Taps | What can't be said |
|---|---|---|---|
| Full check-in | 8 | 8 to 15 | nothing |
| Short path ("What's different?") | 3 | 5 | nothing |
| One tap "Feeling normal, no pain" | 0 | 1 | says "all normal" |
| Quiet, with pain / ill / tired | 0, unless something is due | 0 | sleep, soreness, mood, what's on today |
| No check-in | 0 | 0 | everything |

This is a morning with nothing to report. The quiet way is only an idea. Whatever an athlete keeps quiet, every way misses.

When sleep, soreness or mood changes the workout, "tired" gives exactly the same workout 1,094 out of 1,215 times. The rest is "very sore". **"What's on today" is the real gap.** No feeling can replace it. Outside the check-in it can already be changed from Home or by telling ATHLE.

## What surprised us

- **Without a check-in, part of the watch goes silent.** After a measured 5.5 hour night, or several short nights, the workout is lighter only if the athlete checked in. Without one, 195 of 435 days are fuller after that 5.5 hour night. Quiet by default would have to fix this first.
- **"Okay" can matter.** For athletes whose answers vary from day to day, one "Okay" on sleep or energy, or "Moderate" soreness, already makes 243 days lighter. For steady athletes it takes two such answers together.
- **Hours between 6 and 8 matter only sometimes:** when one of the last two nights was short for that athlete (174 days).
- **"Quite a bit" of pain adds a session on 134 days that had none:** easy movement or recovery. Worth an expert's look.
- **Two problems together weigh more:** low energy after a short night makes it a recovery day. One "tired" button can't say that.

## Pain and illness

Keep asking about both. The app can't know pain or illness that nobody mentions. This experiment decides nothing about safety.

## Why ask when today stays the same

Answers also feed the low-energy warning, the athlete's own usual, Recovery and the twin (list in [results.md](results.md), part 8). The app needs three real check-ins in two weeks to know what "usual" is, and seven in four weeks to compare a morning with it. An athlete who is never asked loses both.

## What this can't say

- How often athletes feel any of this, or would speak up unasked.
- Whether a changed workout is better.
- The rules are the app's own files, but the step that feeds the answers into them is copied by hand. We assumed a full gym, and that "tired" means "Energy: low".

## Run it

`sh run.sh <repo> <empty folder>` (Docker, Python, built content packs; about 4 minutes). Two full runs matched on every line. Planted errors were found on 272 of 272 days.
