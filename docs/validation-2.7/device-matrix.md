# Real-device test matrix (Phase 2.7, spec §38–§40)

The simulation lab and the Linux harness test the engine. They do not test SwiftUI, devices, Health permissions, the
Watch link or offline behaviour. This matrix is for runs on a real iPhone and Apple Watch with a TestFlight build.
**Observed** is empty until someone runs it: nothing here has been run yet. A row passes only when observed matches
expected on a device. A green harness or simulator run is not a substitute.

How to record a run: build number, device and iOS/watchOS version, date, tester, then fill **Observed** and
**Result** (pass / fail / blocked) for each row. File each failure with its row id.

## Interactions (§38)

| Id | Flow | Steps | Expected | Observed | Result |
|---|---|---|---|---|---|
| D1 | First setup | Fresh install → onboarding (sport, position, age, experience, equipment, room) | Age gate has no preset age. Room to move is asked; without it no sprint/jump/throw items. Under 16 in EU/CH: on-phone only until a parent confirms. | | |
| D2 | First plan | Finish setup | Home shows today's pick + "why". The Workout tab week strip and the Watch show the same pick (one brain). | | |
| D3 | Morning check-in | Home → sun button | One question at a time. A tap only selects; Next moves on. Pain is asked first. | | |
| D4 | One-tap normal day | ≥3 check-ins in 14 days, no open pain, no heart signs | "Feeling normal, no pain" is offered. The day is marked one-tap and left out of the readiness spread. | | |
| D5 | Pain report | Check-in → pain → knee, "some" | Today's plan drops knee-loading items with a "why". The stop-and-get-checked text shows. No diagnosis. | | |
| D6 | Older pain + new pain | Knee open from an earlier day, report shoulder today | **Both** areas stay out of today's workout (`TodaysPain.areas`, phase 2.7 sim fix). | | |
| D7 | Illness | Check-in → sick | No training today. Days 1–2 back: no added training. | | |
| D7a | Illness ends in the check-in | Check-in "ill: yes" one morning, "no" the next | The "no" morning starts the five-day return: easier sessions, no added training on days 1–2 (phase 2.7, `IllnessCheckIn`). An "unsure" between them doesn't break it. | | |
| D7b | Watch check-in | Answer the morning check-in on the Watch only, then open the phone | The phone shows today's check-in as done and plans with it (e.g. low energy → lighter). If the phone already had a check-in, the phone's answers stay. | | |
| D8 | Tell ATHLE | "game moved to Friday" | A proposal shows and applies only after confirming. The plan rebuilds and tells "Plan adjusted". | | |
| D9 | Practice schedule | Me → schedule → add Wednesday | Week plan moves gym days off/around it. Plan Changes card for changed days after today. | | |
| D10 | Move a competition | Games hub → edit date | Eve: no heavy legs or max sprints. Day after: recovery limits. | | |
| D11 | Gym focus | Workout → Gym → Upper / 30 min | Upper anchors. Fits in 30 min (built minutes ≤ 30). | | |
| D12 | Available time | Tell "only 20 minutes today" | Session recomposed to fit, not cut off. | | |
| D13 | Start workout | Today → Start | One hero, one action. Loaded lift with no weight opens steppers. | | |
| D14 | Working sets | Log 3 sets | "Saved · Undo" for 6 s each. Rest ring, never logs a set. | | |
| D15 | Prep sets | Warm-up items | Counted as prep, not working sets, in history and twin. | | |
| D16 | Skip exercise | ⋯ → Skip | Item marked skipped. No catch-up added to later sessions. | | |
| D17 | Swap exercise | ⋯ → Swap | Only eligible items offered (equipment, room, pain, age, supervision). | | |
| D18 | Pain in workout | "Something hurts?" → knee | Stop prompt. Today's pain saved. Area out of the rest of the session and later workouts. | | |
| D19 | End early | X after half | Partial session saved with performed sets only (never counted as complete). | | |
| D20 | Own training | Tell "ran 5 km hard" / Health run | Saved as a session. Leg load held per WeekBalance. One copy only. | | |
| D21 | Evening reflection | Evening card | Follows the day (game/practice questions). Says "Tomorrow: …". | | |
| D22 | Next day's decision | Home tomorrow tile, Lock Screen card | Same plan as `PlanStore` record. No body/health words on the Lock Screen. | | |

## Device conditions (§39)

| Id | Condition | Expected | Observed | Result |
|---|---|---|---|---|
| C1 | iPhone only, no Watch | Everything works. No watch-only values shown. | | |
| C2 | Watch V9 | Today, Body, push-ups, live workout, Something hurts reach the phone. Complications show no body words. | | |
| C3 | Offline (airplane mode) | Plan, check-in, workout, logging, safety, Tell ATHLE (built-in lexicon) all work. Sync waits. | | |
| C4 | Connectivity drops mid-workout | Sets stay on the phone. Nothing lost. Synced later. | | |
| C5 | App killed and relaunched mid-workout | The open workout resumes from Home's now slot. | | |
| C6 | Watch disconnects mid-workout | The phone keeps the session. The Watch catches up on reconnect. Push-ups counted once. | | |
| C7 | Delayed sync | No duplicate sessions on the server. | | |
| C8 | Health permissions denied | No sleep/HR values, no Recovery %. Check-in-only readiness. **Nothing invented.** | | |
| C9 | Partial Health (sleep only) | Recovery % nil (sleep alone isn't enough). Sleep shown. | | |
| C10 | Permission changed later | New data appears on the next open. Revoked data stops being read. | | |
| C11 | Languages (de, es, fr, pt-BR, it, ja) | Whole app redraws. Pain/emergency text translated. No raw keys. | | |
| C12 | Dark mode on | Ink tokens readable. Dark cards readable. | | |
| C13 | Free account | Check-in, plan, all workout modes, logging, Watch, safety are free. No paywall on safety. | | |

## Accessibility (§40)

| Id | Area | Expected | Observed | Result |
|---|---|---|---|---|
| A1 | VoiceOver: check-in | Each scale word read with its "your usual" marker. Next/Save labelled. | | |
| A2 | VoiceOver: live workout | Set values, steppers, Done, Skip rest, ⋯ items, "Something hurts?" all labelled. | | |
| A3 | VoiceOver: pain report | Area picker readable (head first). Stop prompt read in full. | | |
| A4 | Dynamic Type (AX5) | Prescriptions, rest and prep instructions readable without clipping. Buttons reachable. | | |
| A5 | Exercise selection | Library body-map filter has a list alternative. Swap list readable. | | |
| A6 | Refusals | "Why not today" text is plain (pain, game eve, sick) with no jargon. | | |
| A7 | Reduce Motion | No moving figure, stills side by side, no loops. | | |
