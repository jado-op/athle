# UX and bug audit: handover for the next session (#40)

> **Status since 2026-12-29:** the redesign described here is stopped ([Jacob's session](https://github.com/jado-op/athle/issues/40#issuecomment-8193578027)). The findings stay useful.
> The designs are proposals; which parts we keep stands in [the realignment](../project-two/realignment/README.md). Where this folder and [DECISIONS](../DECISIONS.md) disagree, DECISIONS wins.
> The rest of this page is unchanged history.

**Start here.** Everything found in the audit of 2026-12-22 is in this folder, so a session without the earlier conversation can finish the work. Written 2026-12-26 by Jacob's Claude session.

## The numbers

823 rows were found; 157 are the same thing seen twice, so there are **666 findings**.

| Status | Count | Meaning |
|---|---|---|
| Built | 435 | In this branch, read by a second agent. List: [BUILT.md](BUILT.md) |
| In Dominik's corrections | 21 | Already in this branch through his commits; confirm only |
| Started | 17 | **Code exists, don't write it again.** Continue on the `fix/…` branch named in the finding (below) |
| Open | 176 | Not finished. 104 of them say **Partly built**: a merged commit names them, so read the code first |
| Needs a person | 17 | Name test, clinician, coach, translators: [open/people.md](open/people.md) |

"Built" does not mean tried: no Mac build of the merged state has been fully green, and nothing ran on a real iPhone or Watch. The seven-language pass is also open.

## Where things are

| File | What |
|---|---|
| `open/<area>.md` | **The work lists.** Per finding: files, steps, what happens, fix, texts before and after |
| `findings.json` | All 666 with every detail and status, for tools |
| `design/canon.md` | The one version of the redesign. It wins over the other design files |
| `design/*-final.md` | Full design per page |
| `design/changes-de.md`, `week-de.md` | The 25 changes (CH01 to CH25, KL small ones), in German |
| `hooks/<area>.md` | Lines one area still needs in another area's files. Part of them is done: check the code first |
| `foundation-api.md` | Shared pieces already built |
| `strings/<area>.json` | Translations waiting for the one language pass |
| `clinician-texts.md`, `coach-review.md` | Safety texts and training rules a professional must read |
| `steps-open.md`, `lessons-to-check.md` | Exercises without short steps, lessons to read |
| `simulation-report.md` | Engine changes against fictional athletes |

Ids: B = bug, F = redesign finding, N = seen in screenshots, CH and K = larger changes, KL = small ones, DEC = decision, BT = large text and dark mode, DE = German, XD/XS/XR = extra, NP = needs a person.

**Two different N lists:** `N5`, `N6`, `N23` without zeros are Dominik's Project Zero numbers in #39. `N005`, `N006`, `N023` are ours.

## What is left

| Area | Open | Started | Confirm only |
|---|---|---|---|
| [Watch, widgets, languages, shared design](open/outside.md) | 25 | 0 | 2 |
| [Me and data](open/me.md) | 25 | 0 | 0 |
| [Body (Twin) and health](open/body.md) | 18 | 0 | 3 |
| [Single items](open/misc.md) | 16 | 0 | 3 |
| [Check-in and evening](open/checkin2.md) | 1 | 13 | 1 |
| [Shared foundation](open/foundation.md) | 12 | 1 | 0 |
| [Setup](open/setup.md) | 11 | 0 | 1 |
| [Logging, history, progress](open/progress.md) | 11 | 0 | 0 |
| [Workout tab and week](open/workouttab.md) | 6 | 2 | 1 |
| [Twin knowledge](open/twin.md) | 9 | 0 | 0 |
| [Games](open/games.md) | 7 | 1 | 1 |
| [Home](open/home.md) | 4 | 0 | 4 |
| [Training engine](open/engine.md) | 8 | 0 | 0 |
| [Live workout](open/live.md) | 4 | 0 | 3 |
| [Campus](open/campus2.md) | 7 | 0 | 0 |
| [Talk to ATHLE](open/tell.md) | 4 | 0 | 2 |
| [Team, parents, Pro](open/team.md) | 6 | 0 | 0 |
| [Stored data](open/data.md) | 2 | 0 | 0 |

## Order

1. **Read #39 and #40 first.** Dominik's branch `claude/vigilant-hypatia-r1rwtg` has moved on. He took over: why reps were missing, next season, the word "stalled". Don't build those again. Take his small-phone fixes (`FlowLayout`, `WrapLayout`, `Chip`).
2. Get `check.yml` green on this branch.
3. Finish the started areas by continuing their branches: checkin2, campus2. Don't start them over. The Watch safety lines in `hooks/checkin2.md` come first.
4. Safety and privacy from the review of his corrections, see below.
5. All remaining `open/*.md`, package 0 first, then the open hooks.
6. **One** language pass: `strings/`, extract, translate, build. Safety sentences first. `tools/back-words.test.mjs` has 7 red tests until then.
7. Walk through the simulator with pictures before and after, in English and German, small phone and large text. Then check `findings.json`: nothing skipped.
8. An independent review, then a summary for Jacob and Dominik: what changed, how to try it, how to undo it.

## Also open, from the review in #39

Full texts: [part 1](https://github.com/jado-op/athle/issues/39#issuecomment-7974973819), [part 2](https://github.com/jado-op/athle/issues/39#issuecomment-7982117460), [N5, N6, N23](https://github.com/jado-op/athle/issues/39#issuecomment-8000077655).

| Points | State |
|---|---|
| Tell T1 to T15, engine majors | Fixed on this branch |
| Safety N5, N6, N23, S1 to S5, S7, S9, S10 | Built and approved as a small separate release on [`fix/safetyrel`](https://github.com/jado-op/athle/tree/fix/safetyrel). Not in this branch yet. Take its commits, don't rebuild them |
| S6 (how long "I'm ill" counts), S11 (same-day clearance) | Decision for Jacob or a physician |
| Privacy PD1 to PD11 | Open |
| Tests, translations and build order of his corrections | Never reviewed |

## From Dominik's look at this branch (25 December)

- No recovery number before the check-in; only measured sleep.
- After each rest the next timed interval waits for a tap. Suggestion: one start for all rounds.
- Tell still misreads: "Das Training am Donnerstag … entfällt", "Abfahrt 8:00, Anpfiff 10:30" (game at 8:00), "auf den 19.01. … verlegt" (time 19:01).
- A reason is not a change: a "You said, we changed" line must compare the two plans.
- Pro promises tournaments, but a tournament is stored as one day (XD08).
- To decide together: Z1 to Z9 in his [report](https://github.com/jado-op/athle/blob/claude/vigilant-hypatia-r1rwtg/docs/project-zero/stage-7/README.md).

## Work that already exists: don't do it again

Five branches were uploaded on 2026-12-26 with Jacob's OK. **If a finding says "started", its code is on one of them.** Read the branch, finish it, have it reviewed, then merge it into `claude/ux-fixes`.

| Branch | State | What to do |
|---|---|---|
| [`fix/progress`](https://github.com/jado-op/athle/tree/fix/progress) | **Merged 2026-12-27**, reviewed, corrections built | Left: F080, F081, F094, F098, F262, F289, F339, K3; partly F268, F342 |
| [`fix/checkin2`](https://github.com/jado-op/athle/tree/fix/checkin2) | Check-in and evening rebuilt, stopped in the middle (last commit is WIP) | Read the WIP commit, finish, review, merge. Then the Watch lines in `hooks/checkin2.md` |
| [`fix/campus2`](https://github.com/jado-op/athle/tree/fix/campus2) | Lessons and reader rebuilt, stopped in the middle (last commit is WIP) | Read the WIP commit, finish, review, merge |
| [`fix/misc`](https://github.com/jado-op/athle/tree/fix/misc) | **Merged 2026-12-27**, reviewed, corrections and hooks built | Nothing |
| [`fix/safetyrel`](https://github.com/jado-op/athle/tree/fix/safetyrel) | Safety N5, N6, N23, S1 to S5, S7, S9, S10. Reviewed and approved. Separate small release from `a17ef04` | Take its commits into this branch. It goes to master only when Jacob says so. Mac and device test missing |

The first four start from an older state of `claude/ux-fixes`, so expect conflicts with the new Home. In `PracticeCards.swift` keep the version of this branch. Their Mac checks were cancelled on purpose; run the check after the merge. These branches are never deleted either.

## Rules for this work

- Jacob, 2026-12-23: fix every finding as recommended, skip nothing. Everything stays on `claude/ux-fixes`. **Master stays untouched until Jacob and Dominik both approve. Never delete this branch.**
- It must be easy to undo: stored data only gains fields; no key or raw value is renamed or removed.
- Migration, deployment, release and price are Jacob's separate decisions. #24 waits.
- "Twin" is not renamed to "Body" before the name test (NP01).
- New pain, head, illness and emergency texts need a clinician. Never mark a `held_domain_review` lesson as reviewed.
- Never edit the language files in parallel. New sentences go into `strings/<area>.json`.
- Give `tools/engine-harness.sh` its own folder per run. Run the content build first.
- A push that touches `app/**` starts the Mac check; use `[skip ci]` for documents. Cancel the "marketing-assets" run that starts with it.

## Waiting for Jacob

1. The small safety release to master, yes or no.
2. Weight goes up only after two successful workouts at the same weight, yes or no.
3. Old copies on the server (N2): when, and who checks it first.
4. #24 after the safety release, yes or no.
