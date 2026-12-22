# Project Zero: product, intelligence and experience audit

Commissioned by Dominik, 2026-12-22. An investigation: no production functionality is changed, nothing is deployed.
**Baseline:** master `a17ef04a916380a2b09429f14aa682906cdf148e` (2026-12-18). Work happens on `claude/vigilant-hypatia-r1rwtg`;
only `docs/project-zero/` belongs to this audit.

## Status

| Stage | Covers (parts of the brief) | State |
|---|---|---|
| 0 | #24 reset design ([proposal and model](issue-24/PROPOSAL.md)) | Done, awaiting Jacob's decision |
| 1 | [Baseline and five foundational journeys](01-foundational-journeys.md) (1, 5, parts of 2, 3, 4, 7) | Done |
| 2 | Intelligence and Twin in depth (2, 3) | Open |
| 3 | Training engine and long-term simulation (4, 7, 9) | Open |
| 4 | Every screen, accessibility, design (8) | Open. Reuse the walk-throughs of branch `ux-audit` first |
| 5 | Campus and assessment (6) | Open. Start from [the 3.2B assessment](../CAMPUS-3.2B-ASSESSMENT.md) |
| 6 | Research and competitors (10) | Open |
| 7 | Architecture, roadmap, founder decisions (11) | Open |

## How to continue

1. Fetch master. If it moved past the baseline, re-check a finding before quoting it.
2. Take the first open stage. Add one file per stage here and update this table in the same commit.
3. Every finding: what happens, evidence, impact, severity, fix, alternatives, how to verify. Label it *run*, *rendered*, *computed*
   or *read*. No quality scores, no invented percentages.
4. Check other sessions' work first (`git branch -r`, open issues). Never edit production code for the audit.
