# The product foundation

**`claude/project-2b-foundation` is the authoritative development baseline for ATHLE.** Approved by Dominik on 30 December 2026
([P14](DECISIONS.md)). New product work starts from this branch.

The approval covers the baseline for development and nothing else. It approves no single screen, product decision, training rule,
integration into master or release.

## Branches

| Branch | What it is now |
|---|---|
| `claude/project-2b-foundation` | **The foundation.** Task branches start here and come back here after a review |
| `claude/project-2c-native-living-week` | Current task: the living week in the app itself ([page](project-two/native-living-week/README.md)) |
| `claude/vigilant-hypatia-r1rwtg` | Historical reference: our development until 29 December (`930e734`) |
| `claude/ux-fixes` | Historical reference: the combined redesign (`1a1c628`). Not continued, never written to |
| `fix/…`, `claude/project-2a-…`, other `claude/project-2b-…` | References. `fix/safetyrel` is the base of the separate safety release |
| `master` | What testers get. Changes only through the lock, an independent review and Jacob's OK where the [agreement](WORKING-AGREEMENT.md) asks for it |

No branch is deleted. [Pull request 42](https://github.com/jado-op/athle/pull/42) isn't merged as it is, and the foundation never goes to master in one piece.

**One path:** task branch from the foundation → checks and a review by a session that didn't write it → foundation → small reviewed packages → master.
A task branch lives as long as its task. Reviewed corrections from master are merged into the foundation, not copied by hand.
On 30 December the foundation contains everything on master.

## Approved

- The baseline (P14), the seven projects ([roadmap](ROADMAP.md)), one product direction (P12), the most value per minute of attention (P11),
  intelligence and experience built together, eight levels of "done" (P10), the [vision](VISION.md) (P8).
- The Living Week as the **preferred candidate** for the first setup, to be built in SwiftUI and tested (P14). The setup we have stays available until the new one has been evaluated.
- Dominik directs product experience and UI. Jacob works on privacy, storage, servers, security and backend, [posted from Jacob's account](https://github.com/jado-op/athle/issues/40#issuecomment-8193578027).
  Jacob's design canon is a reference and doesn't set the visual direction.

## Still open

| Question | Who decides |
|---|---|
| Does the Living Week replace the setup? | Dominik, after athletes tried both |
| May today's workout stand before the optional check-in? | Dominik and Jacob |
| Sleep and pain rules N24, N25; a possible hole beside a sore day, N26 | Jacob, with a professional |
| An easy run and the planned strength workout (T1) | Dominik, with a coach |
| What the goals should change ([options](project-two/goal-intelligence/README.md)) | Dominik, with a professional |
| Games without a time stored as a day, not a moment | Jacob |

## Safety and engineering still to finish

The 27 safety corrections are on the foundation, [line by line](project-two/realignment/safety.md), and their tests must stay. A change that weakens one isn't merged.
The small safety release for testers is prepared **on its own**, without any redesign, and waits for Jacob's recorded OK and an independent review.

| Open | What it means |
|---|---|
| F248 | Someone who tapped "head" by mistake has no honest way to take it back |
| F334 | Some start buttons stop correctly but don't say why |
| B208 | With Apple Intelligence reading the sentence, removed ticks can come back and a pain report can get lost |
| N24, N25, N26 | See above. Visible, not changed quietly |
| Sync and deletion | [#24](https://github.com/jado-op/athle/issues/24), [#25](https://github.com/jado-op/athle/issues/25), the lasting deletion design |
| Browser planner and app | Same answers for 77 athletes **without** training history. With history: not compared |
| Longer histories | Weeks and months of real use are simulated, never observed |

Green checks don't replace looking at a screen, a real iPhone, a professional or an athlete.

## Principles that stay

*Understand me. Adapt with me. Develop me.* · *Tell ATHLE once. See what changes. Try it before you decide.*

Start from the athlete's problem. Athlete value before engagement. Every decision can be explained. Nothing invented, unknown stays unknown.
Rest is a real answer. What the athlete said, what was measured and what ATHLE concluded stay apart. Private things belong to the athlete.
Simple on the surface, capable underneath. How a screen is made and judged: [how we design](DESIGN-V9.md#how-we-design-standing-direction), with [the thoughtfulness standard](DESIGN-V9.md#the-thoughtfulness-standard).
