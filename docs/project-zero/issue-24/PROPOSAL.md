# Reset Campus that stays reset (#24)

Prepared 2026-12-22. **Proposal: designed and modelled, not implemented.** The repository's rules require Jacob's confirmation
(#24 is his decision) before app or server code changes.

## The problem

"Reset Campus" deletes the server's copy. The athlete's second phone still has its copy and uploads it at its next sync, so the
lessons come back everywhere. It doesn't need to be offline or old. `CampusSyncBaselineTests` shows it on iOS through the same sync code.

## The obvious fix isn't enough

"Delete twin" also leaves a dated marker. The model (`reset-model.mjs`) compares that with today and with a server-owned number:

| Situation | Today | Dated marker | Number |
|---|---|---|---|
| Two online phones | back | gone | gone |
| Both phones offline, both reset, new lessons | gone | **new lessons lost** | gone, new lessons kept |
| Old app version reconnects | back | **back** | gone |
| New phone or reinstall | back | gone | gone |
| Phone restored from its own backup | back | gone | gone |
| Log out while the deletion is pending | back | **back** | gone |
| Another phone's upload crosses the reset | back | **back** | gone |
| Encryption key missing on one phone | back | gone | gone |
| Answer lost, reset sent again after new lessons | back | **back** | gone, new lessons kept |
| One phone's clock is a day ahead | back | **back** | gone |
| Server restored from last night's backup | back | **back** | gone |

In 2,000 random histories deleted lessons returned 235 times today and 167 times with the marker. With the number: 0 in 20,000.
"Delete twin" uses the marker, so **it has the same weakness** and should move to the number later.

## The proposal

The server keeps one number per account and scope (`campus`), starting at 0. It never decreases.

**Server** (deployed first; older apps keep working)
1. `POST /sync/reset {scope, base}`, one transaction. If `base` equals the current number: number + 1 and delete
   `settings.campus`. Otherwise change nothing. Always answer the current number. Sending it twice is harmless.
2. `GET /sync/state` also returns `resets: { campus: n }`.
3. `PUT /sync/state`: a Campus document must name the current number. Otherwise it isn't stored, and the answer carries the stored copy, as
   with today's plain-text refusal. A missing number means 0, so old apps work until the first reset. Check and write in one transaction.

**App**
1. Reset: save `pending {account, scope, base}` first, then clear `campus.`. A crash in between can't lose the intent.
2. Sync sends the pending reset before anything else in that scope. Other backups continue meanwhile (today one failed deletion stops them all).
3. The server's number is higher: clear the local copy, take the number, then continue as a new phone.
4. The server's number is lower (server restored from a backup): send the reset again.
5. After an own reset, keep newer local lessons only if the answer is exactly `base + 1`. The random test found this rule.
6. After every wait, drop the result if the number, a pending reset or the account changed.
7. Log out keeps `pending` (account hash and numbers only) and sends it when that account signs in again. Account deletion removes it.
8. Never create an encryption key while **any** group on the server is sealed. Today the check looks at one group at a time, so a reset can make a phone
   whose iCloud Keychain hasn't arrived create a second key. Applies to new phones without a reset too (read from the code, not reproduced).

**What the athlete sees** in Me → Reset Campus:
- "Reset on this phone. Your backup will be deleted when you're online." while pending. Today it says "Done" either way.
- "Reset. Your other phones clear theirs the next time ATHLE opens there." once confirmed.

## Why this doesn't get in the way of 3.2B

It is the generation from the [approved 3.2B design](https://github.com/jado-op/athle/issues/13#issuecomment-7781866589), built alone. Answer
records would later carry the same number and be deleted in the same transaction. Nothing here would be thrown away.

## Limits to accept

- A phone with an old app version keeps its own copy until it is updated. It can no longer upload it, and its Campus progress isn't backed up after the reset.
- Lessons finished on a second phone since its last sync are cleared too. They carry no dates, so the app can't tell them apart.
- A phone backup made or restored while a reset was still unsent can bring that phone's lessons back. No record of the reset exists elsewhere.
- Encrypted database backups keep the deleted, unreadable copy for up to 14 days (30 where the offsite copy is set up).
- #25 (two phones overwriting each other) and the `revisionSeen` backup defect stay open.

## Acceptance

`node --test docs/project-zero/issue-24/reset.test.mjs` (18 tests) is the model. Breaking any of five rules on purpose makes it fail. For the real code:
1. Backend tests: both sides of each server rule, two simultaneous requests against real Postgres, old-client requests unchanged.
2. The scenarios above in XCTest with two simulated phones. The #24 expected failure in `CampusSyncBaselineTests` becomes a normal test.
3. Two real iPhones on one account: reset, airplane mode, log out while pending, reinstall.
4. A database migration tested up and back. The server goes live before the app.

**Alternatives rejected:** the marker (table above); never deleting but overwriting with an empty document (still decided by phone clocks);
waiting for 3.2B (the app promises something today that doesn't hold).

**Size:** one small table, one endpoint, one check in an existing one, and changes to `CloudSync`, `LocalWipe` and one row in Me.
