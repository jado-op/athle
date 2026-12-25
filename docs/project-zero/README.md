# Project Zero: product, intelligence and experience audit

Commissioned by Dominik, 2026-12-22. Nothing is deployed or on master.
**Baseline:** master `a17ef04a916380a2b09429f14aa682906cdf148e` (2026-12-18). Work happens on `claude/vigilant-hypatia-r1rwtg`.
The audit is `docs/project-zero/`. Product corrections (stage 1B) are separate commits, listed in the [register](finding-register.md).

**Start with the [master roadmap](MASTER-ROADMAP.md)**, a draft for both founders to finish.

## Status

| Stage | Covers (parts of the brief) | State |
|---|---|---|
| 0 | #24 reset design ([proposal and model](issue-24/PROPOSAL.md)) | Done, awaiting Jacob's decision |
| 1 | [Baseline and five foundational journeys](01-foundational-journeys.md) (1, 5, parts of 2, 3, 4, 7) | Done |
| 1B | [Finding register](finding-register.md), corrections and the [athlete test layer](02-testing-layer.md) | Corrections on this branch, not on master. Independent review open |
| 1C | [Safety: every way into a workout](03-safety-gate.md) (N5, N6) and the [privacy handover](04-privacy-handover.md) (N2) | Corrected on this branch. Reviewed: right approach, [fixes required](stage-3b/08-safety-coverage.md) |
| 2 | [Founder report](stage-2/09-founder-report.md), [summary](stage-2/00-stage-2-report.md) (2, 3, 10) | Done, awaiting decisions |
| 3 | Training engine and long-term development (4, 7, 9) | [First report](stage-3/00-training-and-development.md) and [evidence](stage-3/01-evidence.md); continues |
| 3B | [Long-term athlete development](stage-3b/README.md): weight rule corrected (T13), four simulated years, three concepts, [short package for a coach](stage-3b/coach-review-short.md) | Done. Dominik decided D1 to D5 on 2026-12-25; the first three are built on this branch. Open: review and a professional |
| 4 | [The app as an athlete sees it](stage-4/README.md) (8, 5) | Done on simulator pictures. U1 to U5 decided 2026-12-25. Open: real iPhone, VoiceOver, athletes, and Jacob's redesign seen running |
| 5 | [Campus: does it teach, and could we tell?](stage-5/README.md) (6) | Done on content and code. K1 to K5 decided 2026-12-25. Open: the pilot, a teacher or sport psychologist, real athletes |
| 6 | [Competitions and seasons](stage-6/README.md) (7): 13 made-up calendars run through the engine | Done on the engine. Open: real phone, coach for amounts |
| 7 | **[Founder report](stage-7/README.md)**, [architecture](stage-7/04-architecture.md), [evidence index](stage-7/05-evidence-index.md), [master roadmap](MASTER-ROADMAP.md) (11) | Proposed, awaiting Dominik and Jacob |

| Beside the stages | State |
|---|---|
| **[Zero to one](zero-to-one/README.md)**, 19 ideas from first principles ([vision](../VISION.md)) | Proposed. Prototype with invented data. Nothing built into the app |
| **[Four cheap tests with people](zero-to-one/ask/README.md)** | Ready. Need Dominik, ten athletes and three professionals |
| [Campus pilot](campus-pilot/README.md), ten ideas | Second round passed the blind reading. Open: outside reader, athletes. Isolated from the app |
| [Three looks](design/README.md) | Drawn, awaiting a choice |
| [Competitors](competition-research/README.md) | Done from public pages, no app tested |
| [Test with athletes](usability-test/README.md) | Ready, Dominik runs it |
| **New:** [which check-in answers change the day](experiments/check-in-value/README.md) | Fewer than half, and most do the same. Repeatable |
| **New:** [events that hold a season](experiments/events/README.md) | Prototype works for dates, tournaments and camps. Repeatable, not in the app |
| Experiments: [Home card](experiments/home-states/README.md), [you said, we changed](experiments/you-said/README.md), [seasons](experiments/season/journeys.md) | Repeatable |

## How to continue

1. Fetch master. If it moved past the baseline, re-check a finding before quoting it.
2. Take the next step of the [master roadmap](MASTER-ROADMAP.md) that Dominik and Jacob have agreed. Update this table in the same commit.
3. Every finding: what happens, evidence, impact, severity, fix, alternatives, how to verify. Label it *run*, *rendered*, *computed*
   or *read*. No quality scores, no invented percentages.
4. Check other sessions' work first (`git branch -r`, open issues). Never mix audit and product changes in one commit.
