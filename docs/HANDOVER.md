# Shared workstream index

[Start here](START-HERE.md). Read remote [issues](https://github.com/jado-op/athle/issues) and
[lock](https://github.com/jado-op/athle/blob/master/WORK-LOCK.md) for current assignments. UTC snapshot
2026-12-16. Preserve each stream. Detailed handovers, tests, checkpoints and next actions belong on that issue.
See [roadmap](ROADMAP.md), [decisions](DECISIONS.md), [working agreement](WORKING-AGREEMENT.md) and [release evidence](RELEASES.md).
Last verified upload 282. Live Campus 6 and animations 11. Do not reuse a build number.

## Now

| Stream | Responsibility, evidence and next action |
|---|---|
| [Mac build numbering #37](https://github.com/jado-op/athle/issues/37) | Jacob / Codex. Mac releases use whole numbers only. The read-only workflow checks Apple before archive and upload. No number reservation. See #37 for validation. |
| [Onboarding #36](https://github.com/jado-op/athle/issues/36) | Jacob / Codex. Optional first question, guest path, goal and motivation preview, light/dark choice. See #36 for review and test evidence. Check first launch and returning sign-in on iOS. |
| [EF1 #7](https://github.com/jado-op/athle/issues/7) | Dominik / Codex. Specifications landed in d55491d. Verify the integrated tooling, then pause for [independent Claude review #10](https://github.com/jado-op/athle/issues/10). No release-policy cutover. |
| [Admin #8](https://github.com/jado-op/athle/issues/8) | Jacob / Claude server session. Admin phases 1–4 (security, alerts, inbox, server page) and the phone/PWA version deployed 2026-12-16 and pushed after Jacob's OK; plan and progress in [ADMIN-PLAN](ADMIN-PLAN.md). Next: phase 5 (money). Also pushed: fix for the crash on opening Me (builds 281–282), needs build 283 from the Mac. |
| [Exercise #9](https://github.com/jado-op/athle/issues/9) | Jacob / Claude. Paused per 900a2e7. [Figure handover](FIGURE-HANDOVER.md) and #9 contain the seated cable row plan. No Codex takeover. |
| [Release #11](https://github.com/jado-op/athle/issues/11) | Principle confirmed by Jacob (R2). Open: named coordinator, local exception, gate implementation and protections. No EF1 release authority. |
| [Redesign #40](https://github.com/jado-op/athle/issues/40) | Stopped on 2026-12-29. `claude/ux-fixes` and the `fix/…` branches stay untouched. What we reuse: [realignment](project-two/realignment/README.md). |
| [Project 2C](https://github.com/jado-op/athle/issues/39) | Dominik / Claude, on `claude/project-2c-native-living-week`, from the approved [foundation](FOUNDATION.md), not on master. [State and next step](project-two/native-living-week/README.md). |
| [Safety release](https://github.com/jado-op/athle/issues/40) | Separate from the redesign. `fix/safetyrel` plus the sore-knee correction. Waits for Jacob's recorded OK and an independent review. [Matrix](project-two/realignment/safety.md). |
| [Project Zero #39](https://github.com/jado-op/athle/issues/39) | Dominik / Claude, finished, contained in the foundation, not on master. [Status by stage](project-zero/README.md), [findings](project-zero/finding-register.md), [founder report](project-zero/stage-7/README.md). The seven projects follow from it. Open: [four tests with people](project-zero/zero-to-one/ask/README.md). Independent review partly done, required fixes and later corrections open. |
| [Working agreement and vision #41](https://github.com/jado-op/athle/issues/41) | Dominik / Claude. Documents only. Open: Jacob's written confirmation, and the start tool's STOP on task branches. |
| [Campus 3.2A #12](https://github.com/jado-op/athle/issues/12) | Suggested next Codex development task after approval and assignment. [Contract](specifications/CAMPUS-3.2A.md) first. [Audit](CAMPUS-AUDIT-EF1.md) and [A–G](specifications/README.md) remain proposals. |
| Validation and launch | No new assignment. Await [professional review #31](https://github.com/jado-op/athle/issues/31), device evidence and release decisions. Preserve existing content review issues #3–6. |

No assigned work: pick the next step of your founder's current assignment, or ask them. A paused task never becomes somebody else's by default.
