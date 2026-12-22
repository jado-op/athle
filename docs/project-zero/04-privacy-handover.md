# Handover for Jacob · Health facts our server can read (N2)

2026-12-22. Written from the code; **no athlete record, server or backup was opened**. Examples are invented. Nothing here was deployed or deleted.

## In short

- The privacy policy says pain notes are encrypted on the phone and our server "stores them only in a form it cannot read".
- **For one copy that was not true.** A log of ATHLE's daily decisions named pain areas, illness and head injuries, and went up readable.
- The correction (`bae0618`, not on master, in no build) keeps that log on the phone. **Copies already on the server stay until something changes them.**
- A few other personal facts are still readable. Some are covered by the policy, some are at best unclear.
- **Needed from you:** three decisions at the end. Until a build with the correction is out, the log keeps going up.

## 1. What is still readable

| What | Example (invented) | Where it goes | In the policy? | Status |
|---|---|---|---|---|
| **Decision log**, 90 days | "2026-11-03 · SAFE-PAIN-04 · knee" | Backup group `progress` | **No, contradicts it** | Stopped by the correction. Old copies remain |
| **Sick or head-injury status** | "concussion since 3 November" | Backup group `app` (`dayStatus.v1`) | "Day status" is listed, but nobody would read that as "head injury" | Open |
| **Practice notes** and tired muscles | "Coach was angry, shoulder felt odd" | `progress` | Not mentioned | Open |
| **Game reflections**: went well, to improve, note | "Froze in the last minute" | `progress`; notes on a competition also in `competitions` | Unclear: "evening reflections" are promised as encrypted | Open |
| **Struggles** chosen in the profile | A list of difficulties | `profile` | Not mentioned | Open |
| **Calendar links** | A private subscription address | `calendar` | Not mentioned. Such a link can open the whole calendar | Open, found while writing this |
| Workout notes | "Knee felt fine" | Workout rows | Workouts are listed, notes are not | Open |
| Check-in: sleep, soreness and where, energy, stress | "soreness 4, legs" | Check-in rows | **Yes**, said openly | As promised |
| Pain and pauses shared with a team | "knee, some" | Own table, only while the athlete shares | **Yes** | As promised |

Unreadable, as promised: evening reflections, pain reports, the Twin, Campus progress. (groups `mindset`, `safety`, `academyTwin`, `campus`)

## 2. How it gets there

`CloudSync.sync` runs when the app opens or closes, for signed-in athletes. It sorts settings into groups by the first word of their name. Four groups are sealed on the phone (`CloudSeal`); all others go up as they are.
The log was called `progress.decisionTraces`, so it landed in an unsealed group. Nobody chose that; the name did.
Check-ins and workouts take their own way (`SyncQueue`). Athletes without an account, and under-16s waiting for a parent, send nothing.

## 3. Are copies still there?

| Place | How long |
|---|---|
| Live database | Until that athlete opens a corrected version **and** their `progress` group is written again, normally the first time they open it. If another phone wrote last, only at the next change. **Never**, if they don't open the app again |
| Server backups (encrypted) | Up to 30 days after the live copy changed, as the policy says |
| Phones | The log stays there, as intended |
| An old app version on a second phone | Uploads it again |

No count is given here. Only you can find out how many accounts hold a copy. Counting rows whose `progress` document *has the key* needs no look inside.

## 4. How to stop it for good

1. **Seal `progress`, `profile`, `calendar` and the day status**, like the four groups today. The server reads none of them: the parent page uses `competitions` and `summary`, the activity count only dates.
2. **Refuse readable copies on the server** for these groups. The mechanism exists (`SEALED_KEYS` in `state.js`).
3. **Make forgetting impossible:** a test that fails when a stored name is in neither list, "sealed" or "readable on purpose". Today new names go up readable by default; it should be the other way round.
4. **Then correct the policy text** so that it names what is readable.

### What must be watched

- **Moving to sealed copies already works.** The app replaces a readable copy with a sealed one when it finds one. It was used when sealing was introduced.
- **Older app versions can't read a sealed group.** They keep working, but stop backing up that group until updated. So: app first, server refusal one or two builds later.
- **The key lives in the athlete's iCloud Keychain.** Without it, a new phone can't restore the group. For `progress` that means push-ups, results and practices. That is the price of the promise and should be said in the app.
- **N17 first.** The backup loses some kinds of values today. Fix that in the same step, or sealing carries the loss along.
- Day status sits in a mixed group (`app`) with reminder times. Move only the status, and let both names be read for a while.
- [#24](issue-24/PROPOSAL.md) changes the same sync code. One after the other, not in parallel.

## 5. The copies that exist

| Option | For | Against |
|---|---|---|
| A · Wait for each athlete's next backup | No server work | Never ends for athletes who left |
| **B · Remove only the log's key from the stored `progress` documents, once, on the server** | Ends it for everyone; nothing the athlete sees is lost, the phone keeps the log | A write to live data: backup first, trial on the restored test database, your OK |
| C · Delete the whole `progress` documents | Simple | Loses practices and results of anyone without their old phone. **Not recommended** |
| D · Also clear old backups early | Shortens 30 days | Costs the safety net. The files are encrypted and expire anyway |

**Recommended: B, after the corrected build is out**, otherwise older versions fill it again. Keep each document's date when writing, or phones take the cleaned copy as newer and overwrite their own. Repeat once after a month. Then wait 30 days for the backups.

## 6. Decisions

| # | Question | Recommended |
|---|---|---|
| P1 | Clean the existing copies? | B |
| P2 | Seal `progress`, `profile`, `calendar`, day status? | Yes, together with N17, before or after #24 as you prefer |
| P3 | Must athletes or parents be told, and is this reportable? | **Ask a data protection lawyer.** Health facts of minors, against our own text. I can't judge that |
