# Stage 3B · Safety: what is tested, what isn't

State on 2026-12-23. Corrections N5, N6 and N23 are kept unchanged, on this branch, not on master and in no build.

## The review

[Jacob's Claude session reviewed them at `0f4eecb`](https://github.com/jado-op/athle/issues/39#issuecomment-8000077655): **N23 approved, N6 approved, N5 approved with required fixes.** It found more ways around the gate:

| | What | Who |
|---|---|---|
| S5 | Sprint, jump and push-up **tests** can be started while ill or paused for a head injury | Jacob's session, own safety candidate |
| S4 | A head injury told in the check-in pauses only until midnight, unless "Pause training" is tapped too | same |
| S2 | An ill athlete can add a full exercise during an easy workout | same |
| S1 | "Skip this exercise" after pain also skips the next one | same |
| S3 | Old pain on the Watch comes back after log out | same |
| S6 | "I'm ill" ends at midnight | Decision: Jacob and a physician |

We don't fix these a second time. **"N5 is complete" was too strong**: tests had no gate, and our register missed it.

## Coverage of the eight situations

| Situation | Tested in the running app (simulator) | Tested below the screen | Open |
|---|---|---|---|
| Ill athlete tries another workout | **Yes, new**: gym sheet held after a restart | Every start (`SafetyGateTests`) | S2, S5 |
| Older workout resumed after saying "ill" | No | Yes | A screen test |
| Return after pain | No | Yes: rule, store and simulator | A screen test |
| Head-injury pause, then another day status | **Yes, new** | Yes | S4 |
| Search into a held screen | **Yes, new** ("Kind of day" leads to the Safety Center) | – | Other results |
| Restart during a hold | **Yes, new** | Yes | – |
| Watch to phone | No, two devices can't be driven together here | Message content only | **Real Watch**, S3 |
| No network | No | Answers are stored on the phone and need no network (*read*) | **Real phone, flight mode** |

The new screen tests are in [`SafetyHoldUITests.swift`](../../../app/ATHLEUITests/SafetyHoldUITests.swift) (`c78dd52`).
**Mac result for `c78dd52`:** all green: iPhone build and tests, UI tests, Watch build, Linux checks ([run](https://github.com/jado-op/athle/actions/runs/51380971541)). 8 UI tests ran and passed, both new ones among them; 15 are screen recordings and tours that are skipped on purpose.

## Still outstanding, on purpose

No real iPhone and no real Watch has been used. That needs a person: say "ill" on the phone, look at the Watch; report pain on the Watch, look at the phone; both again in flight mode; pause for a head injury, restart both.
