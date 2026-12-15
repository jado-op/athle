# Campus Phase 3.2 — proposal (not started)

Written 2026-12-15 at the end of Phase 3.1B. Nothing here is built. It turns the 3.1B findings into a plan the owner can
accept, change or cut. Evidence: `docs/CAMPUS-LEARNING-SCIENCE-3.1B.md` (R/S/F/T/A blocks), `docs/CAMPUS-KNOWLEDGE-3.1.md`,
`docs/CAMPUS-RELATIONSHIPS-3.1B.md`.

## Fixed limits (carried over, not up for change here)

On the phone, backed up only sealed; the athlete can reset it. No score, level, XP, badge, streak or leaderboard. No lesson
is ever required or locked. No guilt, no "you're behind". Three new lessons a day free; safety content always free.
Reflections stay unsaved. Held content stays held. No outside language model. Campus never changes a workout.

## What to build, in order

1. **Personal learning record (on the phone).** Per objective, not per lesson: when it was last met, on which item, and
   whether that item was scored. Self-marked retrievals are kept as "you checked yourself", never as met. Stored under
   `campus.` like today's review queue (`campus.review`), which is already in the sealed `campus` group
   (`CloudSeal.sealedGroups`) and cleared on the phone and the server by "Reset Campus progress" (`CloudSync.resetCampus`)
   and by Delete account.
2. **Review by objective.** Today's review asks two scored scenario steps per lesson. Switch the unit to the objective: a
   review asks the steps that check the objectives due, so a lesson with three ideas doesn't come back as one block. Keep
   the 1/3/7/14/30/60-day spacing (evidence supports expanding gaps, not a precise schedule). Only objectives with a scored
   item join review; the 67 with nothing yet and the 83 unscored-only wait for items.
3. **Close the item gaps that review needs.** Write scored steps for the 13 `no-assessment` and 10 `unscored-only` visible
   concepts first. Rewrite the transfer questions that repeat their lesson's retrieval nearly word for word, then deliver
   transfer questions in review (none is delivered today), clearly as "try it somewhere new", unscored at first.
4. **Read next from the record.** When a lesson's objectives are met, Read next may prefer an edge to an unread concept that
   `builds_on` it; when one isn't, offer the lesson it builds on. Always optional, always with the authored reason, empty
   when nothing fits. The twin's readings keep their place first in "Read recommended" (unchanged).
5. **Graph clean-up.** Retype the 5 directed `same_mechanism` edges, decide the 2 weak ones, and add `shared_principle`
   with a pack schema version and `FEATURE_FIRST_BUILD` entry (an older app must never receive an unknown type).
6. **Scientific literacy lessons.** Three missing skills, in this order: regression to the mean (fits "your own usual"),
   correlation vs causation (the twin's "goes with"), statistical vs practical significance with the smallest meaningful
   change. Then reading a chart. Each with checked claims only.
7. **Legacy follow-through.** Carry the unique lines of the 21 merges and 4 migrations into their targets (with sources),
   then hide the old lessons; settle the nine owner calls.

## What not to build (and why)

- **Mastery estimates or knowledge-state models** (BKT, knowledge spaces): today's items are too few per objective, most are
  scenario steps with one best answer, and self-marks can't count. An estimate would look precise and be noise — and it
  would read as a score.
- **Gating or prerequisites that block** a lesson: against the fixed limits, and the evidence for forced sequencing in
  voluntary learning is weak.
- **Streaks, reminders to learn, or progress bars on pathways**: the motivation evidence for adolescents points to choice
  and relevance; the product rules forbid guilt.
- **Inferring anything about the athlete from what they read** (interest profiles, "you might be anxious"): misconceptions
  describe ideas, not people.

## Decisions the owner is asked for

1. Accept steps 1–4 as Phase 3.2's scope? (5–7 can run alongside as content work.)
2. Should Delete twin also clear the learning record? Today it lives with Campus (sealed, cleared by "Reset Campus
   progress"), apart from the twin.
3. The nine legacy "Owner" calls (list in `docs/CAMPUS-3.1B-REPORT.md`, item 19).
4. Whether to commission the outside reviews (`docs/review/`) now — held content stays hidden until one really happens.

## How we'd know it works (without claiming learning)

Only what the phone can count without a score: review questions answered, share answered right on the second exposure of
the same objective (shown to no one, used only to check the schedule isn't too short), lessons opened from Read next.
None of this goes to a server or describes an athlete; any claim that athletes learned more needs a real study.
