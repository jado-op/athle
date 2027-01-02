# Technical excellence: report and handover

2 January 2027, for Dominik and Jacob. Tracking: [issue #46](https://github.com/jado-op/athle/issues/46).
Nothing of this is live. `master`, Dominik's branch, TestFlight and the server are unchanged.

## Phase 2 (2 January 2027, evening)

The rest of this page describes phase 1. Since then, on branches, nothing live:

| Was open | Now | Where |
|---|---|---|
| A backup that stops silently | the app knows why and can sign the same athlete in again without losing anything. **The screen is Dominik's:** [SIGN-IN.md](SIGN-IN.md) | `task/signin-and-backup` |
| Two phones overwrite each other (#25) | both changes are kept: three copies are compared on the phone | `task/signin-and-backup` (includes `task/two-phones-merge`) |
| A reset comes back from another phone (#24) | a number per reset, kept by the server. Works once server **and** app are out | `task/reset-generation`, app half in `task/signin-and-backup` |
| The kind of day wasn't part of the sealed private notes | now it is | `task/signin-and-backup`, policy sentence in `task/day-status-policy` |
| A second phone could end a head-injury pause by saving something else | no longer, with two updated phones | `task/signin-and-backup` |
| Entries made on a new phone before its first sync got through were replaced | both are kept | `task/signin-and-backup` |
| Parent page against the mail, deletion coverage, bugs 1 and 2 prepared | tables, tests, sentences to approve | `task/parent-and-safety-check` |
| What ATHLE Intelligence needs underneath | [INTELLIGENCE-FOUNDATION.md](INTELLIGENCE-FOUNDATION.md) | recommendations only |

**Second reading (2 January 2027):** an independent reading reproduced six faults in this work with the app's own sync code, one of them critical (a phone
that isn't updated could end a head-injury pause on an updated one). All are corrected and have a test in `tools/data-lifecycle/swift/RealSyncTests.swift`.

**Order of release:** server with reset numbers, then the app build, then the policy sentence. Each step is Jacob's decision.

**Still open:** two phones that upload in the same seconds can still lose an entry; that needs the server to refuse an upload based on an old
copy. A reset made by an updated app before its
first sync has no number yet and can come back from another phone, as today. Told workouts aren't backed up (B170). After a server restore, workouts already sent don't go up again (O5).

## In short

- **The base is sound, but saving had real faults.** With two phones at the same moment the older copy could win, a half-saved workout could reach
  another phone, and an offline deletion came back. Those are corrected on branches.
- **All 33 bugs in #44 are real.** Five are corrected (3, 4, 9, 19, 33). Seven more have a test that fails today and passes once they are fixed.
- **Two are safety gaps and come first: 1 and 2.** They need Jacob's recorded OK on the words.
- **The most urgent open fault:** a sign-in ends after 90 days, or when the phone is logged out from another device. Backup then stops and nobody is told.
- **Two phones still overwrite each other's lists** (games, schedule, pain notes). That needs a decision, not only code.
- **Nothing here ran on a real iPhone or Watch.**

## 1. Health by area

| Area | State | Most important open point |
|---|---|---|
| Saving and sync | good with one phone, weak with two | joining two phones' changes ([P2](DATA-INTEGRITY.md)) |
| Sign-in and devices | server live and tested, app part ready without a screen | the app doesn't react to `signed_out` |
| Private data | sealed groups stay sealed; a second key can't appear any more | needs two real devices to prove |
| Server | carries about 10,000 active athletes a day (estimate) | backup and restore drill on another machine |
| Regression safety | 25 of the 40 old corrections are held by a Linux test | 11 are only read in the code, B170 isn't really fixed |
| Watch | five of the 33 bugs | no test runs its screens |

## 2–7. The reports

| | |
|---|---|
| Bugs, one by one | [BUGS.md](BUGS.md), tests in `regression-tests/` |
| The 40 corrected bugs as a suite | [REGRESSION.md](REGRESSION.md), `tools/regression-suite.sh` |
| The 87 ideas by value, risk and overlap | [IDEAS.md](IDEAS.md): 44 look done already |
| How data travels and where it gets lost | [DATA-INTEGRITY.md](DATA-INTEGRITY.md), `tools/data-lifecycle/` |
| Signed-in devices, contract for the screen | [DEVICES.md](https://github.com/jado-op/athle/blob/task/backend-reliability/docs/technical-excellence/DEVICES.md) |
| Capacity, cost, what to fix when | [INFRASTRUCTURE.md](https://github.com/jado-op/athle/blob/task/backend-reliability/docs/technical-excellence/INFRASTRUCTURE.md) |
| Release checklist | [RELEASE-CHECKLIST.md](https://github.com/jado-op/athle/blob/task/backend-reliability/docs/technical-excellence/RELEASE-CHECKLIST.md) |

## 8. Decisions

**Dominik**

| | Question |
|---|---|
| Devices screen | Where it lives and how "signed out" is said. The functions are ready (`DeviceSessions`) |
| Bug 6 | What "this week" means on a Sunday in the US |
| Bug 8 | What the first evening may say about tomorrow, if anything |
| Bug 23 | One name for deleting the Twin. Proposal: **"Delete my Twin"** in the app, in Me and in the policy. Today the button says "Delete my answers and added records" |
| Parent mail | The new confirmation page "Weekly summary" is English only and lists less than the email names today. It needs the corrected list in seven languages (`parentWords.js`) |
| Edit page | Limits like the server's (86,400 s, 1,000 kg) |

**Jacob**

| | Question | Recommendation |
|---|---|---|
| Bugs 1, 2 | OK on the safety wording | first of all |
| Sign-in | Renew it while the app is used, and sign in again without emptying the phone | both, server first. The privacy policy says "90 days at most" and would change |
| #24 | A number per reset, kept by the server | yes for Campus and Twin; not for games, settings or workouts |
| Two phones | Join changes on the phone, against the last synced copy | yes; no stored format changes |
| Bug 5 | An optional `day` field for games without a time | yes; first keep unknown fields when saving |
| B170 | Back up workouts told to ATHLE | decide; today a new phone never has them |
| Under 16 | "Log out all others" works without the parent's yes | yes; it only removes access |
| Server branch | Migration and deployment | after this review, before the next app build |
| Bug 23 | The policy sentence, once the name is settled | – |

## 9. Handover

| Branch | From | Holds |
|---|---|---|
| `task/technical-excellence-app` | `376c191c` | everything for the app, this folder, all tests. **Merge this one** |
| `task/backend-reliability` | `942e0248` | everything for the server, with its migration |
| `task/backend-on-product` | `376c191c` | trial: the product branch's server with both of the above solved. A model for the merge, not for release |

**App corrections.** #44: 3 (Watch workouts reach the iPhone), 4 (push-ups on the Watch), 9 (Watch no longer says "Ready" when the iPhone holds back),
19 (removing a workout while its page is open). Backup: nine causes, see [DATA-INTEGRITY](DATA-INTEGRITY.md). Export: the complete file, protected, removed at log out.
Devices: `DevicesAPI.swift`, no screen.

**Merging the server into the product branch** meets two conflicts:
- `auth.js`: keep `hasLinkedConsent` from the product branch and the options object of `needsParentConsent` from `master`.
- `parent.js`: keep `master`'s two steps (the link shows a button, the button confirms) with the product branch's `langOf` and `parentWords`.

`tools/engine-harness.sh` is one long line of test names: when it conflicts, keep both sides' names.

**Tests**

| What | Result |
|---|---|
| Server | 200, and 208 together with the product branch |
| Server on a real database | 23 on both |
| Engine and regression suite | 1,350 tests, 0 failed; of the 40 old corrections 38 checks passed, 5 run on a Mac only, 12 have no test, 1 is not fixed |
| The app's real sync code on Linux | 17 |
| Data lifecycle simulation | 70 |
| Content | 1,978 |
| Xcode, Watch, UI tests | see issue #46 |
| Live revision `2ced55e3` | all four jobs green on the repeat. The first run was cancelled because GitHub had no free Mac, no test had failed |

**Independent review:** two rounds by sessions that hadn't written the code. The second round found a fault in a correction of the first (an old note could overwrite another
phone's newer copy). All findings are corrected and tested; the corrections of the second round weren't read a third time.

**Also seen:** on `376c191c` the UI test `testAQuestionAboutThePlanIsAnsweredFromThePlan` fails (line 162). It belongs to the Tell ATHLE work and wasn't touched.

## What nobody has checked

- iPhone, Watch, iCloud Keychain, real push messages, VoiceOver. See rows 15 to 24 of the checklist.
- The machine translations by native readers.
- The capacity figures with real athletes.
