# Realignment: one product direction, one foundation

29 December 2026, for Dominik's assignment "Product ownership and redesign realignment". Branch `claude/project-2b-foundation`. Nothing is on master, released or deployed.

> **30 December 2026:** Dominik approved this branch as the development baseline. What that covers and what it doesn't: [the foundation](../../FOUNDATION.md).

## In five sentences

1. Jacob's redesign is stopped. Dominik asked for it, and Jacob's session [confirmed it on GitHub](https://github.com/jado-op/athle/issues/40#issuecomment-8193578027) the same day.
2. It holds far more than a new look: 26 of the 27 safety corrections we know of are in the combined branch, and most of them nowhere else.
3. So we keep the engineering, and we decide the product again, point by point.
4. The foundation for that is one clean branch: the combined code, plus our corrections, minus what nobody decided.
5. "Nothing from `claude/ux-fixes` goes to master" now also means: its safety corrections reach athletes only if we carry them there.

## 1 · Where everything is

Checked on GitHub on 29 December 2026.

| What | Branch | Commit | State |
|---|---|---|---|
| Current app for testers | `master` | `5ac4cbc` | App code from 23 December. No safety gate yet |
| Our development | `claude/vigilant-hypatia-r1rwtg` | `930e734` | 169 commits ahead of master, all checks green |
| Jacob's redesign alone | inside `claude/ux-fixes` | `bc70566` | Before it was joined with ours. Mac tests failed |
| Combined | `claude/ux-fixes` | `1a1c628` | Everything of ours except one test. 22 of 1,582 unit tests and 3 of 38 screen tests fail |
| Project 2A prototype | `claude/project-2a-first-90-seconds` | `0f4e969` | Browser prototype and documents |
| Project 2B corrections | `claude/project-2b-home-corrections` | `1e00699` | Six corrected findings on top of the combined branch |
| **Project 2B foundation** | `claude/project-2b-foundation` | this branch | Recommended baseline |
| Small safety release | `fix/safetyrel` | `baaf2f1` | 17 commits directly on master, 13 of the 27 corrections |
| Paused check-in rework | `fix/checkin2` | `d8bd292` | 5 commits that exist nowhere else, among them the Watch version of the two safety questions |
| Paused, fully contained in the combined branch | `fix/campus2`, `fix/progress`, `fix/misc` | `c2e7beb`, `2129b54`, `ddf249d` | Nothing to rescue |
| Contributor pages | `community/contributor-onboarding` | `f76366e` | One commit that exists nowhere else |

The branch `ux-audit` no longer exists on GitHub. When and by whom it was removed isn't known; its last commit `7a90c82` is kept in our working copy.
[Pull request 42](https://github.com/jado-op/athle/pull/42) says it is a Campus change but would carry our whole branch into master. It must not be merged as it is.

## 2 · What the redesign changed

[Thirteen parts of the app, side by side](compare/index.html) (open the folder in a browser) · [every change, grouped and judged](classification.md) · [safety, line by line, in five versions](safety.md)

Of 96 groups we retain 60, adapt 32 and reject 4. The four:

| Rejected | Why |
|---|---|
| An easy run no longer counts as the day's training | It adds training (one simulated runner went from 0 to 36 extra strength workouts), and the coach question behind it is open. It was switched on while a second switch of the same name said off. Now there is one, and it is off |
| Tabs renamed to Body and Learn | Not built, only prepared. A name is a question for athletes |
| Jacob's design canon as the fixed baseline | A thorough proposal, but it decides our product on one side's word, without athletes |
| Pull request 42 as described | See above |

## 3 · Which foundation

| | A · Our branch, then pick from Jacob | B · Combined, then restore ours | **C · Clean branch from the combined code, product decisions reopened** |
|---|---|---|---|
| Keeps what works | Loses 60 useful groups until each is picked | Everything | Everything |
| Safety | 19 corrections missing until picked | Loses one test | 27 of 27 |
| One architecture | Two Home pages, 26-page setup stay | One | One |
| Tests | Green today | 25 fail | All green: the causes of the 25 are repaired. 1,598 unit and 38 screen tests, 0 failures (4 and 25 are skipped on purpose), iPhone and Watch build |
| Effort | Highest: only 55 of 203 commits apply without conflict | Lowest | Low, plus the decisions |
| Our direction | Yes, but slow | No: undecided product choices are simply in | Yes: they are reopened one by one |

**Recommended and set up: C.** It isn't "the redesign with our name on it". The code is the ground; no screen in it counts as decided.
A clean start from today's master was ruled out: master has no safety gate, so N5, N6, N23 and N074 would all be missing on the first day.

Already done on this branch: the two missing pieces of ours joined, seven of the eight Home and planning findings corrected (the eighth is a correct decision of the planner), the easy-run rule switched off, one contradicting switch removed.

## 4 · What still holds things up

| Needed | From whom | For what |
|---|---|---|
| Recorded OK for safety content | Jacob | Any safety correction to reach master. The small safety release is the shortest way |
| Independent review | A session that didn't write it | Every package before master |
| Reading by a doctor | A professional whom Dominik finds | Chest-pain rule, new health texts, stretching while ill |
| Server redeploy | Jacob | Consent pages in the reader's language |
| Head-pain dead end (F248), silent blocked buttons (F334), Apple Intelligence dropping a pain report (B208) | Us | Open in every version |

## 5 · The way forward

1. **Safety first, alone.** `fix/safetyrel` plus the sore-knee correction as its own small package, without any redesign. That needs Jacob's OK and one review.
2. **Foundation green on the Macs.** Done. A test of a screen that is gone was rewritten for the new journey, never deleted.
3. **Rebuild screen by screen**, in the order of [the living week](../living-week/README.md): first setup, then Home, then check-in and Tell. Each screen replaces its old one only after athletes tried it.
4. **One branch per screen**, from this foundation. Nobody continues `claude/ux-fixes`; it stays as it is.
