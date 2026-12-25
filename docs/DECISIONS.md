# Decision register

[CLAUDE.md](../CLAUDE.md) is the shared product constitution. This index identifies precedence and evidence.
Dominik directs product, features and UI/UX. Jacob directs infrastructure, pricing and releases
([working agreement](WORKING-AGREEMENT.md)). Safety content, sensitive data, shared infrastructure and releases need Jacob's recorded OK first.
Entries by Jacob before 2026-12-25 stay valid until he changes them or his OK to a change is recorded.
One exception, stated openly: the branch ban in E1 is replaced on Dominik's report of Jacob's agreement (E4), and his written confirmation is open.
Use the latest explicit verified owner amendment within scope. If evidence conflicts, stop that decision, preserve
both records and ask the relevant human. The current code describes implementation, never automatic approval.
Historical sections of BUILD-PLAN, ROADMAP and phase reports reflect their dates.
P5 to P7 are recorded on the [Project Zero branch](https://github.com/jado-op/athle/blob/8ae640c436a9c3e953c384cf88bb7052e75d9ebc/docs/DECISIONS.md) (#39) and arrive with that work.

| ID, date, status, owner | Decision and reason | Alternative, consequences, supersession and task |
|---|---|---|
| P1 · 2026-12-08 · Approved · Jacob | 13+, sport first, Workout, Campus and Reflection. Preserve sports and private personal evidence. | Supersedes older upper age and gym-first assumptions. See CLAUDE product rules and V10, [#7](https://github.com/jado-op/athle/issues/7). |
| P2 · 2026-12-11 · Approved · Jacob | Teach nutrition and independence. Tracking, dosing and food incentives excluded. | Earlier food foundation stays disabled. Preserve free safety, entitlements and held review boundaries. CLAUDE What this is and Campus, #31. |
| P3 · 2026-12-08 · Approved · Jacob | V10 allows Recovery, Strain and muscle readiness within the established scope. | Supersedes older blanket score ban. No new scores or risk ratios. Rest-safe streak only, no compulsory learning. CLAUDE V10 and workout rules, #12–18. |
| P4 · 2026-12-11 · Approved · Jacob | Seven languages. Keep safety reachable and translations reviewable. | Supersedes English-only roadmap. Machine translation carries no professional sign-off. CLAUDE Languages, #31. |
| P8 · 2026-12-25 · Approved as lasting direction · Dominik | Foundational product vision, zero to one: a personal intelligence system that understands the athletic life and develops alongside the athlete. Start from athletes' problems, not from competitors' features. Eleven tests for every significant feature. | Kept in [VISION](VISION.md). Prepared to reconsider architecture. It changes no rule or decision by itself: safety, privacy, professional review and Jacob's decisions stay. Not every idea becomes a task. [Investigation](https://github.com/jado-op/athle/blob/8ae640c436a9c3e953c384cf88bb7052e75d9ebc/docs/project-zero/zero-to-one/README.md), [#39](https://github.com/jado-op/athle/issues/39). |
| E1 · 2026-11-17 · Superseded in part by E4 · Jacob | Serialize direct master integration to protect shared inputs. | Still valid for the step into master. Branches: E4, on Dominik's report. Jacob's written conditions of 2026-12-17 aren't met yet. EF1 changes the client coordination procedure only. #7. |
| E2 · 2026-12-16 UTC · Approved within mandate · Dominik | Persist specifications, task handovers and session-specific grants to survive interruptions. | Replaces clone ownership, time-only takeover and single Now queue. [EF1 §§15–36](specifications/ENGINEERING-FOUNDATION-1.md), #7, review #10. |
| R1 · 2026-12-15 · Approved in principle · Jacob | Use App Store Connect allocation to avoid collisions. | Supersedes run counter and offsets. [Release record](RELEASES.md), commit 2353682. Local exception and schedule unresolved. |
| E3 · 2026-12-17 · [Confirmed with conditions](https://github.com/jado-op/athle/issues/33#issuecomment-7794172533) · Jacob | [Hybrid and protection proposal](HYBRID-PROPOSAL.md) for parallel work. | All three conditions still open on master (tool fixes, pilot, protection), #33. Day-to-day branch work: E4. |
| E4 · 2026-12-25 · In use on Dominik's report that Jacob agreed; Jacob's written confirmation open · Dominik and Jacob | [Working agreement](WORKING-AGREEMENT.md): both develop independently in their area, on task branches. | Four areas are coordinated: safety, sensitive data, shared infrastructure, releases. Builds on Jacob's decision of 2026-12-17. Replaces E1's branch ban on that basis. #33. |
| R2 · 2026-12-17 · [Confirmed in writing](https://github.com/jado-op/athle/issues/33#issuecomment-7794172533), not built · Jacob | Single coordinator and gated scheduled release, #11. | Existing automation unchanged, no upload authorized by it. Watch exception kept. Details arrive with the #33 patch. See [candidate design](RELEASES.md). |
| C1 · 2026-12-17 · [Confirmed for 3.2A](https://github.com/jado-op/athle/issues/33#issuecomment-7794172533) · Jacob | Contract before observations, conservative migration and separate review. | [A–G](specifications/README.md) refine the earlier 3.2 proposal. 3.2A, with separate Twin deletion and Campus reset. Details arrive with the #33 patch. The rest stays a proposal, #12–31. |

For every addition record ID, date, Proposed / Approved / Rejected / Superseded / Awaiting owner decision,
responsible owner, exact decision, reason, alternatives, architectural effect, linked tasks, evidence and prior ID
(or none). Mark the previous entry superseded with a link back. Update the authoritative rule and all affected
specifications and issues together. Do not convert advice into an approval.
