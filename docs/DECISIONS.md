# Decision register

[CLAUDE.md](../CLAUDE.md) is the shared product constitution. This index identifies precedence and evidence.
Dominik directs product, features and UI/UX. Jacob directs infrastructure, pricing and releases
([working agreement](WORKING-AGREEMENT.md)). Entries by Jacob before 2026-12-25 stay valid until changed here.
Use the latest explicit verified owner amendment within scope. If evidence conflicts, stop that decision, preserve
both records and ask the relevant human. The current code describes implementation, never automatic approval.
Historical sections of BUILD-PLAN, ROADMAP and phase reports reflect their dates.

| ID, date, status, owner | Decision and reason | Alternative, consequences, supersession and task |
|---|---|---|
| P1 · 2026-12-08 · Approved · Jacob | 13+, sport first, Workout, Campus and Reflection. Preserve sports and private personal evidence. | Supersedes older upper age and gym-first assumptions. See CLAUDE product rules and V10, [#7](https://github.com/jado-op/athle/issues/7). |
| P2 · 2026-12-11 · Approved · Jacob | Teach nutrition and independence. Tracking, dosing and food incentives excluded. | Earlier food foundation stays disabled. Preserve free safety, entitlements and held review boundaries. CLAUDE What this is and Campus, #31. |
| P3 · 2026-12-08 · Approved · Jacob | V10 allows Recovery, Strain and muscle readiness within the established scope. | Supersedes older blanket score ban. No new scores or risk ratios. Rest-safe streak only, no compulsory learning. CLAUDE V10 and workout rules, #12–18. |
| P4 · 2026-12-11 · Approved · Jacob | Seven languages. Keep safety reachable and translations reviewable. | Supersedes English-only roadmap. Machine translation carries no professional sign-off. CLAUDE Languages, #31. |
| P5 · 2026-12-25 · Approved · Dominik | Honest progression first, then season planning. ATHLE may ask why after repeated missed reps (optional, pain takes the safety path), no longer says "stalled", and offers the next season for the athlete to confirm. | "Keeping strength" only when holding is the aim. Training amounts wait for a youth strength professional whom Dominik finds. AI research isn't professional validation. [Stage 3B](project-zero/stage-3b/README.md), [#39](https://github.com/jado-op/athle/issues/39). |
| P6 · 2026-12-25 · Approved as direction, to prototype and test · Dominik | App experience, U1–U5. One adaptive main card on Home and one navigation. "You said → we changed" as the signature interaction. Workout shows today and this week first, the rest one level down. Twin stays the working name and grows towards the athlete's whole development. Dominik runs usability tests with 5–8 athletes, made-up profiles and consent. | Every "we changed" must match a decision the engine really made. Changes the swiped Home with three doors (V10, 2026-12-08); reuse Jacob's `NowCard`, #40. Not a production redesign yet. [Stage 4](project-zero/stage-4/README.md), [#39](https://github.com/jado-op/athle/issues/39). |
| P7 · 2026-12-25 · Approved · Dominik | Campus assessment, K1–K5. Rewrite and validate the questions before storing any answers. Pilot of 10 ideas with four activities each, then about 40 ideas and 160 activities. "I'm not sure" is neutral. No percentage and no time after a review. External educational reviewer, whom Dominik looks for. | At most three activities scored, the explanation never. No new learning evidence is stored until privacy, deletion and sync are solved (#13, #24, #25), so C1 and 3.2B wait behind the pilot. [Stage 5](project-zero/stage-5/README.md), [#39](https://github.com/jado-op/athle/issues/39). |
| E1 · 2026-11-17 · Superseded in part by E4 · Jacob | Serialize direct master integration to protect shared inputs. | Still valid for the step into master. The ban on branches is over (E4). EF1 changes the client coordination procedure only. #7. |
| E2 · 2026-12-16 UTC · Approved within mandate · Dominik | Persist specifications, task handovers and session-specific grants to survive interruptions. | Replaces clone ownership, time-only takeover and single Now queue. [EF1 §§15–36](specifications/ENGINEERING-FOUNDATION-1.md), #7, review #10. |
| R1 · 2026-12-15 · Approved in principle · Jacob | Use App Store Connect allocation to avoid collisions. | Supersedes run counter and offsets. [Release record](RELEASES.md), commit 2353682. Local exception and schedule unresolved. |
| E3 · 2026-12-17 · [Confirmed with conditions](https://github.com/jado-op/athle/issues/33#issuecomment-7794172533) · Jacob | [Hybrid and protection proposal](HYBRID-PROPOSAL.md) for parallel work. | Pilot and master protection still open, #33. Day-to-day branch work: E4. |
| E4 · 2026-12-25 · Agreed, Jacob's agreement communicated by Dominik · Dominik and Jacob | [Working agreement](WORKING-AGREEMENT.md): both develop independently in their area, on task branches. | Four areas are coordinated: safety, sensitive data, shared infrastructure, releases. Builds on Jacob's decision of 2026-12-17. No separate GitHub confirmation by Jacob. Supersedes E1's branch ban. #33. |
| R2 · 2026-12-16 UTC · Awaiting owner decision · Jacob | Single coordinator and gated scheduled release, #11. | Existing automation unchanged. See [candidate design](RELEASES.md). |
| C1 · 2026-12-16 UTC · Proposed · Jacob | Contract before observations, conservative migration and separate review. | [A–G](specifications/README.md) refine the earlier 3.2 proposal. No implementation authorized, #12–31. |

For every addition record ID, date, Proposed / Approved / Rejected / Superseded / Awaiting owner decision,
responsible owner, exact decision, reason, alternatives, architectural effect, linked tasks, evidence and prior ID
(or none). Mark the previous entry superseded with a link back. Update the authoritative rule and all affected
specifications and issues together. Do not convert advice into an approval.
