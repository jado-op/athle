# Real-athlete validation — plan (Phase 2.7, 2026-12-14)

**This is a plan only. Nothing has been collected.** No real athlete has used ATHLE under this plan. No timing, no feedback
and no outcome exists yet. When something is collected, it goes in a results file of its own, with dates. This page then
links to it.

## Why this plan exists

The simulation lab runs synthetic athletes on the real engine. It has no physiology. It can't show:

- real strength, sprint or jump changes;
- fewer injuries;
- better competition results;
- whether athletes keep using the app, or like it;
- whether the coaching is right in every real situation.

This plan is about **how the app works for real athletes**: are sessions understandable, do they fit the day, do they
complement sport, and does the app respect the athlete's decisions. It is not a trial of training outcomes. It makes no
outcome claim, and nothing found here will be reported as one.

Taking part is **not** medical supervision and **not** a research study with ethics approval. If the team ever wants
outcome data, that needs a proper study design and the right approvals first (Stage 4).

## Stages

| Stage | Who | What | Gate to start |
|---|---|---|---|
| 0. Device matrix | The team | Run every row of `docs/validation-2.7/device-matrix.md` on a real iPhone and Apple Watch with a TestFlight build. Record build, device, OS, date, tester, observed result. | None. This is the first step. |
| 1. Internal adult testing | Adults on the team (18+) | Real workouts: does it work, is the timing right, are the instructions clear, is the live workout usable, does the plan stay consistent, any obvious programming problem. | Stage 0 done, no open failure on a safety row (D5–D7, D10, D17–D19, C8). |
| 2. Professional review | Qualified reviewers | They review the fictional programs and the policies in `docs/EXPERT-REVIEW-MASTER.md`. No real athlete data is used. | None (can run alongside Stage 1). |
| 3. Invited, supervised athlete testing | Invited athletes with a supervising coach or athletic trainer | The feedback and timing strands below. | All P1 clinical questions (ER-01 to ER-07) answered, and every "Change" on them handled. Consent in place (see Who can take part). Stage 1 found no open safety defect. |
| 4. Longer-term evaluation | — | Usefulness over a season, and athlete outcomes, by a suitable method. | A separate design, with appropriate approval. Not planned here. Uncontrolled observations never support a causal claim. |

Any recommendation a Stage 2 reviewer flags as unsafe is turned off for younger users before Stage 3. It is not tested on
them to see.

## Supervision

Every Stage 3 athlete has a named supervising adult: their own coach or athletic trainer, who agrees to take part.

- The supervisor sees the athlete train, as they normally would. They don't get app access to the athlete's twin, check-ins,
  reflections or health data. The app's privacy rules don't change for this.
- The supervisor can stop any session.
- The supervisor and the athlete talk about the feedback questions. The athlete decides what is written down.
- The team gives the supervisor the workout as the athlete sees it in the app. Nothing more is shared from the phone.

## Who can take part

| Group | Can take part | Consent |
|---|---|---|
| Adults 18+ | Stage 1 and Stage 3 | Their own written agreement. |
| 16–17 | Stage 3 only | The athlete's agreement **and** a parent's or guardian's written consent. |
| 13–15 | Stage 3 only, after the 16–17 group has run without a safety stop | The athlete's agreement **and** a parent's or guardian's written consent. |
| Under 13 | No | ATHLE is for 13 and up. |

- The parent consent for taking part is separate from the app's own consent flow. It is needed for every participant under
  18, wherever they live.
- The app's consent flow still applies on top. Under 16 with the phone's region in the EU/EEA or Switzerland, the app keeps
  everything on the phone until a parent confirms on the emailed link (`ParentConsent`; the server also refuses sign-in
  without it). Taking part never bypasses or pre-fills that.
- Anyone can stop taking part at any time, with no reason. Their notes are deleted on request.
- Not eligible: an open pain report or a head knock not yet cleared at the start, or illness at the start. The athlete can
  join later.

## What feedback is collected (no new scores)

Feedback is optional, short and in words. No athlete-quality score, no rating of the athlete, no new compulsory
questionnaire in the app. The athlete may skip any question.

After a training week, the supervisor asks some of these:

1. Was the recommended workout right for the time you had?
2. Did it go well with your sport practice that week?
3. Were the exercises understandable?
4. Did you have the equipment and room it needed?
5. Was any recommendation unexpected? Which one, and why?
6. Did the app understand what happened at practice?
7. When the plan changed, was the reason clear?
8. Did recovery or rest advice feel right?
9. Did the app respect your decisions (declining an optional session, picking your own focus)?
10. Did you feel pressured to do optional training?
11. Did the app misread anything you told it (Tell ATHLE, the check-in, a Health workout)?

The supervisor adds their own view where they have one:
- Was any exercise beyond the athlete's technique?
- Did anything look unsafe?

Answers are written in plain words with a date and the app build number. No names. The athlete is a code (A01, A02 …).

## Workout timing (one strand of Stage 1 and 3)

The protocol is fixed in `docs/ENGINE-AUDIT.md` §14.8. In short:

- **Who:** at least 5 athletes per stage (foundation, development, performance). Stage 1 adults first.
- **What:** per finished session, from the set times the app already saves: work time, rest, setup between exercises,
  ramp-up time, and total time against the app's estimate and the time available.
- **How many:** 30+ sessions per stage, at least 10 of them 60-minute sessions (where the two time models disagree most).
- **Decision rule:** change a time constant only when its median differs from the model by more than 15 % in two stages.
  Report the median and middle half, never one session.
- **No coaching changes** during the measurement.

Open point: the app has no way yet to send timings off the phone. Before timing starts, the team decides how the athlete
shares **only** the timing fields, and only by choice. Until then, nothing is collected.

## Privacy

ATHLE's privacy rules stay as they are. Taking part changes none of them.

- The twin, check-ins, reflections, health data and pain history belong to the athlete. They are **never** exported for
  this plan. Coaches and parents, the supervisor included, never get access to the twin or written reflections.
- Nothing leaves the phone except what the app already sends today. The plan adds no new upload, analytics or tracking.
- Collected: the feedback answers the athlete agrees to write down, and (once a sharing method exists) session timings.
  Nothing else.
- Data minimisation: an athlete code, age band (13–15 / 16–17 / 18+), sport, stage, build number and date. No names,
  no birth dates, no health values.
- Professional reviewers see fictional programs only (`docs/validation-2.7/programs/`), never real athletes' data.
- The notes are kept by the team, not in the app and not in this repository. They are deleted when the plan ends, or on
  request.

## Stop rules

Stop at once and report to the team the same day:

- **Any pain report** during or after an ATHLE session, from the athlete or seen by the supervisor. The athlete follows
  the app's "stop and get checked" and the supervisor's normal procedure.
- **Any head knock**, any illness during training, any fall or injury.
- **Any safety concern** from the athlete, a parent or the supervisor, even without harm.
- **Any app behaviour that breaks a safety rule**: a pain area loaded, training while sick, heavy legs the day before a
  game, a coach-only lift given to an athlete without a coach, a sprint or jump with no confirmed room.

What happens next:
- One athlete stops until the cause is understood. Their return needs the supervisor and, for pain or a head knock, a
  professional's say.
- A safety-rule break in the app stops the whole Stage for every athlete. It is filed as **P0** and fixed, with a test or
  simulator check that would have caught it, before anyone continues.
- Nobody pushes through a stop to finish a measurement.

## What counts as a finding, and where it goes

| Finding | Example | Goes to |
|---|---|---|
| Software defect | The app shows 40 min, the session takes 65. A swap offers an exercise that needs a barbell the athlete doesn't have. | A fix in the code, with a test. Safety defects are P0. |
| Misread input | "We did sprints" read as a hard sprint session. | A fix in the parser or the input flow, with a test. P0 if it caused an inappropriate recommendation. |
| Coaching concern | The supervisor thinks a 14-year-old's rest is too short, or a drill doesn't suit the sport. | A new or updated question in `docs/EXPERT-REVIEW-MASTER.md`. The engine is not changed until a qualified reviewer answers. |
| Usability problem | The athlete can't find "Something hurts". | A design task. |
| Timing result | A median measured against the model, per stage. | The §14.8 decision rule. |
| Nothing wrong | A week that worked as planned. | Kept as is. Not reported as a benefit. |

A finding is one observed case, written down with its build and date. A pattern needs several athletes. Neither is
evidence that the training works.

## What this plan will not claim

No claim of clinical validation, guaranteed safety, injury prevention, optimal youth prescriptions, or improved strength,
speed or power. No claim of professional endorsement. A supervisor taking part is not an endorsement. Positive feedback
means only that the app worked for those athletes in those weeks.
