# How an athlete's data travels, and where it gets lost

2 January 2027. App: `376c191c`. Server: the live code (`origin/master`, 2ced55e3). Branch: `task/data-integrity`.

## In plain words

- **With one phone, the backup lost or brought back something in rare cases. Nine causes are corrected here**, in the app's own sync code.
- **The most urgent problem is open and needs a decision:** a sign-in ends after 90 days, or when the athlete logs this phone out from another
  device. Backup then stops without a word, and the only way to sign in again is "Log out anyway", which deletes what isn't backed up.
- **With two phones, changes still overwrite each other.** A whole group (all games, the whole schedule, all pain notes) is replaced, not joined.
  That can be fixed on the phone alone, without changing anything stored on the server.
- **"Reset Campus" still doesn't hold** when a second phone exists (#24). The numbered reset proposed there is right for Campus and Twin. It is the wrong
  tool for games, settings and workouts.
- **After restoring an old server backup**, workouts and check-ins made since then stay on the phone and never go up again.
- No data of one account appeared in another in any test. One way a log out could make the *next* athlete's twin count as deleted is corrected.

None of this ran on an iPhone.

## How sure is each statement

| Level | Meaning |
|---|---|
| **S** | The app's real `CloudSync.swift` and `SyncQueue.swift` ran on Linux, with stand-ins for SwiftData, CryptoKit, Keychain and server (`tools/data-lifecycle/swift/run.sh`, 17 tests) |
| **N** | Simulation: the real server routes on an in-memory database, the phone's rules ported by hand (`tools/data-lifecycle/run.sh`, 70 tests) |
| **R** | Read in the code only |
| **–** | Not checked; needs devices |

## Each data group

"Group" = one document per name on the server. The newer one replaces the older one as a whole. Every group comes back on a new phone unless noted.

| Data | On the phone | Goes up | Conflict | Deleting |
|---|---|---|---|---|
| Campus history | settings `campus.` | each sync, one group | whole group, last sync wins | Reset deletes the row; a second phone puts it back |
| Twin | settings `academyTwin.` | same | same | row deleted + dated marker for other phones |
| Evening answers, goals | settings `mindset.` | same | same | inside the group |
| Pain, illness, context | settings `safety.` | same | same | inside the group |
| Workouts and sets | SwiftData rows | one by one when finished | by id; the last upload wins; **edits and deletions never reach a second phone that has the workout** | row deleted, no trace kept |
| Workouts from Health or told to ATHLE | SwiftData rows | **never** | – | gone with log out, not on a new phone (the log out dialog says so; told ones are Jacob's open decision) |
| Check-ins | SwiftData rows | one by one | one per day; the last to arrive wins, without a time | only with the account |
| Games and competitions | SwiftData rows | one document with **all** games | whole list | missing in the newer list = deleted |
| Results, practice logs, push-ups | settings `progress.` | one group | whole group | inside the group |
| Calendar links, hidden games | settings `calendar.` | one group | whole group | inside the group |
| Schedule, edited plans, tests | settings `schedule.` `plans.` `benchmark.` | one group each | whole group | inside the group |
| Profile, sports | SwiftData rows | one document each | whole document | with the account |
| App settings, **day status** | settings, group `app` | one group | whole group | inside the group |
| Holidays told ahead, end of the last illness, weights picked for next time | settings `dayStatus.planned`, `dayStatus.lastSickEnd`, `lift.` | **never** | – | gone on a new phone |
| Team | server; copies under `teamsCache.` | at once | server decides | leaving the team |
| Pain notes for the team | `healthOutbox.v1` | in order, kept 7 days | – | waiting ones go with log out |
| Health data, emergency card | phone only | never | – | gone with log out |
| Watch workouts | Watch rows | by the Watch itself, same id | by id | see workouts |
| Account | – | – | – | one transaction on the server; kept out of restored backups by the deletion list |

## Each scenario

Before = `376c191c`. After = this branch.

| Scenario | Before | After | Proof | Severity |
|---|---|---|---|---|
| Two phones offline, a game added on each | one game lost | same | N | high |
| Two phones, different settings in one group | one change lost | same | N | high (pain notes are such a group) |
| An older offline edit arrives after a newer one | the older wins: the time is that of the sync, not of the edit | same | N | medium |
| A game removed on one phone, another added on the other | the removed game returns | same | N | medium |
| Sync cut at any step | nothing lost except the next row | | N | – |
| Upload arrived, answer lost, athlete goes on | the later edit could be replaced | kept | S, N | medium |
| Duplicate uploads | one copy | one copy | N | – |
| Phone clock behind | the edit vanishes | kept | S, N | high |
| Phone clock ahead | fine since the server corrects it; one rare case left (below) | same | N | low |
| Workout deleted offline, or before an edit went up | returns on a new phone | gone | S, N | medium |
| Workout deleted on one phone | stays on the other | same | N | medium |
| Campus reset with a second phone | returns | same | N | high |
| Twin deleted with a second phone | gone in the simple cases; can return or take new answers with it in others | same | N | medium |
| Removed game returning | only with two phones editing | same | N | medium |
| Switching accounts, log out in the middle of a sync | nothing crosses; the next athlete's twin could be taken as deleted | corrected | S, N | medium |
| "Log out anyway" with pending uploads | lost, as the dialog says; a pending Campus reset or workout deletion is forgotten too | same | N, R | low |
| Reinstall | comes back like a new phone | same | N | – |
| New phone, iCloud key not there yet | makes a second key | waits | S | **critical if Apple lets the second replace the first (–)** |
| Written while the key is missing | replaced when the key arrives | joined | S, N | high (pain notes) |
| Log out without the key, or a document over 512 KB | the only copy deleted without a word | the existing "Not everything is backed up" | S, N | high |
| Phone unused for weeks | workouts older than two weeks never arrive | all arrive | S, N | medium |
| Old server backup restored: groups | phones bring the newer ones back | same | N | – |
| Old server backup restored: workouts, check-ins since | never go up again | same | N | high, only after a restore |
| Old server backup restored: a workout deleted since | returns to the server | deleted again if it started in the last two weeks or so | N | low |
| Old server backup restored: Campus or Twin deleted since | returns | same | N | medium |
| Old and new app on one account | unknown settings survive; an unknown new field of a game, sport or profile is dropped when the old app edits | same | N, R | low today, a rule for new fields |
| 401 `signed_out` in the middle of a sync | **nothing on the phone is lost**, nothing more goes up, and nobody is told | same | N | high (next section) |
| One refused workout deletion | (new queue) | dropped on a 4xx, kept on 401, 403, 408, 425, 429 or 5xx, **never holds up the backup** | S | – |

### Random histories

2,000 per row, fixed seed, 14 steps each, a quarter of the requests fail. At the end all phones are online, then a new phone signs in. A history breaks when
something entered is missing, or something deleted is still anywhere. The steps are far denser than real life: compare columns, don't read them as rates for athletes.

| Setup | Before | After | With the proposals |
|---|---|---|---|
| One phone, bad network | 91 | **0** | 0 |
| One phone, wrong clock | 116 | 2 | 1 |
| Two phones | 1,045 | 1,030 | 173 |
| Two phones, key arrives late * | 2,000 | 400 | 156 |
| One phone, server restored | 163 | 107 | 93 |
| Account switched in the middle of a sync | 227 | **0** | |

\* Assumes that a second key replaces the first in iCloud Keychain. Not proved; it decides the "before" number.

Shortest histories that break (A and B are phones):

| What breaks | History |
|---|---|
| Campus returns (582 of the 1,045) | `A: reset` |
| A game is lost | `A: add a game → B: remove a game` (both before syncing) |
| A pain note is lost | `B: add → A: add` |
| A deleted twin returns | `A: delete → B: add an answer → B: log out` |
| A workout is lost after a restore | `snapshot → log → sync → restore` |
| Left after the corrections, one phone | `delete twin → new answer → clock set back two days → log out`; `clock ahead → add a game, answer lost → remove it` |

With the proposals, what is left with two phones is workouts deleted on one phone and still on the other, and unsent Campus or Twin answers on a phone when the other one resets.
The second is the limit #24 already accepts.

## Confirmed defects

Line numbers are those of `376c191c`.

### Corrected on this branch

| | Defect | Where | Commit |
|---|---|---|---|
| D1 | A second encryption key while other groups are sealed | `CloudSync.swift:123` | Backup: never a second key… |
| D2 | What was written without the key is replaced | `CloudSync.swift:124, 151` | Backup: what was written while the key was missing… |
| D3 | An edit loses to this phone's own older copy (clock behind) | `CloudSync.swift:151` | Backup: an edit is never undone… |
| D4 | The same after a lost answer | `CloudSync.swift:151` | same commit |
| D5 | Log out deletes what the server left out or what had no key | `CloudSync.swift:124, 204`, `MeSettingsView.swift:384` | Log out asks first… |
| D6 | A workout deleted offline stays in the backup | `SessionHistoryView.swift:124` | A deleted workout leaves the backup… |
| D7 | A workout deleted with an unsent edit stays, even online | `SessionHistoryView.swift:124` | same commit |
| D8 | A phone away for weeks misses workouts and check-ins | `CloudSync.swift:245` | A phone that wasn't used for weeks… |
| D9 | A twin deletion written after the log out counts for the next account | `CloudSync.swift:92` | A twin deletion on its way… |

They add only notes this phone keeps for itself (`cloud.waitingForKey`, `cloud.sending`, `cloud.sessionDeletes`), which log out removes. No stored or sent format changes, no new text.
17 tests hold them, five of them from the independent reviews. Of the first eleven, ten failed on the old code and one guards behaviour that was right. All pass now.
**Not compiled:** `MeSettingsView.swift`, `SessionHistoryView.swift`. `CloudSync.swift` compiled on Linux against stand-ins, not with Xcode.

### Open

| | Defect | Severity | Where |
|---|---|---|---|
| O1 | **Corrected on `task/signin-and-backup`, needs the screen.** After 90 days, or after this phone is logged out elsewhere, backup stops silently. Nothing renews the sign-in. `LogOutNotice.signInAgain` exists and nothing uses it. Log out then says "We couldn't reach the server" and the way back deletes unsent data | **critical** | `sessionToken.js` (90 days), `MeSettingsView.swift:384`, `LogOutNotice.swift:69` |
| O2 | **Corrected on `task/signin-and-backup`**, except uploads in the same seconds. Two phones replace each other's groups (#25) | high | `CloudSync.swift:151-166` |
| O3 | **Corrected on `task/reset-generation` and `task/signin-and-backup`.** Reset Campus returns (#24); Twin has weaker forms of it | high | `CloudSync.swift:632` |
| O5 | After a server restore, workouts and check-ins already marked as sent never go up again | high, only then | `SyncQueue.swift` |
| O6 | Edits and deletions of a workout don't reach another phone | medium | `CloudSync.swift:289` |
| O7 | Two check-ins for one day: the last to arrive wins, also when it is the older one | low | `sync.js`, `CloudSync.swift:261` |
| O8 | The edit page accepts up to 99,999 seconds or kg, the server takes 86,400 s and 1,000 kg: such a workout waits forever and blocks a quiet log out | low | `SessionEditView.swift:327, 359, 376` |
| O9 | Holidays told ahead: **corrected on `task/signin-and-backup`.** Holidays told ahead and the end of the last illness are not backed up | low | `DayStatus.swift:108`, `SeasonPrograms.swift:9` |

### On the server, already fixed on `task/backend-reliability`

Read there, and covered by that branch's own tests on a real Postgres:

- Two phones saving one group at the same moment could end with the older copy (read first, write after).
- A workout could be stored without all its sets, and another phone could restore it like that.
- The same workout, set or check-in arriving twice at once could end in an error. So could a second workout with the same Health id.

This simulation can't show these: its database answers one request at a time. It was run against that branch too (`8107b1e4`, 300 histories): **70 of 70 pass, with the same counts as on the live
code.** So that branch doesn't fix or worsen any finding above. Everything in "Corrected" and O2, O3, O6 comes from the app's rules. O1, O5 and O7 need both sides.

## Is the "generation number" of #24 right?

**Yes for Campus and Twin.** One number per account and group, raised by the server together with the deletion, doesn't depend on a phone's clock. In these histories Campus no
longer returned with two phones, and the twin's returns (37 of 2,000) went as well. Build it once for both, and retire the twin's dated marker when old versions are gone.
Rule 8 of that proposal (no second key) is D1 here and already done.

**No for games, settings and workouts.** There nobody deletes the whole group; one thing goes while others stay. A number would throw away the other phone's unsent games.

| Data | What fits |
|---|---|
| Campus, Twin | generation number (#24) |
| Games, sports, settings, pain | joining three copies on the phone (P2) |
| Workouts | a list of deleted ids and a time per edit on the server (P4) |

## Proposals

| | Proposal | Options | Recommendation | Who decides |
|---|---|---|---|---|
| P1 | **Sign-in that doesn't end silently** (O1) | (a) the server renews the sign-in while the app is used; (b) the app says "signed out" and lets the same account sign in without emptying the phone; (c) both | **(c), (a) first.** With (b) the app must check that it is the same account. Tested in the model: after signing in again on the full phone everything arrives | Jacob; Dominik for where and how it is said |
| P2 | **Join two phones' changes** (O2) | (a) keep the last synced copy on the phone and join item by item; (b) a time per item on the server; (c) leave it | **(a).** No stored format changes, old apps keep working. Pain and results are lists inside one value, so each needs its own rule, as `GuestMerge` has. The same item changed twice: the last sync still wins; pain: both | Jacob |
| P3 | **#24 for Campus and Twin** (O3) | as proposed there | build it, server first | Jacob |
| P4 | **Deleted and edited workouts on all phones** (O6, O7) | (a) the server keeps deleted ids and a changed-at time; (b) leave it | (a), after P2. Needs a migration | Jacob |
| P5 | **After a server restore** (O5) | (a) the restore notes the time of the backup, the server sends it along, phones send again what they sent after it; (b) phones compare everything | **(a).** Until then every restore loses what was logged since the backup on any later new phone | Jacob |
| P7 | New fields in games, sports, profile | keep unknown fields when writing | do it before the first new field (bug 5 in #44 plans one) | Jacob |
| P8 | Limits in the edit page (O8) | the server's limits | small, in Dominik's page | Dominik |
| P9 | Told workouts in the backup | open since December | decide it; today they are the one thing an athlete types in that a new phone never has | Jacob |

## Limits

- No iPhone, no Xcode, no SwiftData, no iCloud Keychain. D1's worst case (the second key replacing the first on all phones) needs two real devices.
- The phone half of the simulation is a port by hand. The corrected rules were also run in the real Swift; the scenarios marked only N were not.
- The model treats a group as a list of things. In the app some values hold a whole list, so P2's numbers show what is possible when each list has its rule.
- Cleaning up D6 for deletions made before this build works only for workouts the phone still fetches: two weeks before its last fetch, or everything on a full restore.
- The deletion queue keeps the last 200. "Log out anyway" forgets it, so such a workout returns at the next sign-in.
- Left for other branches: `SessionRemoval`, `HealthWorkoutInbox`, `LocalWipe` and the Watch transfer.

## Run it

```
tools/data-lifecycle/run.sh                              # live server code (origin/master), about a minute
HISTORIES=2000 tools/data-lifecycle/run.sh               # the table above
tools/data-lifecycle/run.sh task/backend-reliability     # any other server code
tools/data-lifecycle/swift/run.sh <empty dir>            # the app's real sync code, needs Docker
```

The first three need `npm ci` in `backend/` (or `NODE_MODULES=<dir>`).
