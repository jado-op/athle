# Infrastructure: what it carries, what to fix when

**Measured** on 2 January 2027 in throwaway containers, never in production: API held to 1 core, Postgres to 2 cores and 2 GB,
500 test accounts with 29 documents, 40 workouts and 480 sets each, 32 requests at a time. **Everything else here is an estimate.**

No request failed in any of the tests. The estimates below build on these measurements.

## Estimates

Assumptions, none of them observed in real use: an active athlete opens and leaves the app 4 times a day, which makes about 30 requests and
90 ms of API time; 200 workouts a year; the busiest hour runs at 6 times the average; the server stays half idle at that hour.

| Active athletes a day | Requests/s at peak | API cores | New data a year | Traffic a month | What it takes |
|---|---|---|---|---|---|
| 100 | under 1 | 0.01 | 0.14 GB | 2 GB | today's setup |
| 1,000 | 2 | 0.02 | 1.4 GB | 17 GB | today's setup |
| 10,000 | 21 | 0.15 | 14 GB | 170 GB | today's setup, a second machine ready |
| 100,000 | 210 | 1.5 | 140 GB | 1.7 TB | 2–4 API processes, own database machine with a standby, continuous backup |
| 1,000,000 | 2,100 | 13 | 1.4 TB | 17 TB | several API machines, a large database with read copies, data split by time, someone on call |

**Cost.** Up to about 10,000 a day no more computing power is needed than today; the money goes into safety (backup drills, a spare machine).
From 100,000 on, several machines: hundreds of euros a month, and thousands at a million. These are orders of magnitude, not offers. Cloud prices
rose sharply in 2026 and the sources we found disagree, so get a current quote before deciding. Mail, Apple's fees and people aren't included.

What would be off first: whether athletes open the app more often, and how large the documents grow. Both are easy to measure once
there are users.

## Needs fixing now (done on `task/backend-reliability`, not deployed)

| Found | Proof | Fix |
|---|---|---|
| Two phones saving at once: the **older** copy could win | 19 of 25 rounds; 25 of 25 when the document was new | the comparison is part of the write |
| A workout was saved in up to 800 steps: another phone could restore half of one, and a refused one left its first sets | seen with 1, 2, 4, 5… of 60 sets | one transaction |
| The same Watch workout under a second account failed for ever with a server error | reproduced | linked once per account (small additive migration) |
| The same check-in sent twice at once could fail with a server error | reproduced | second try updates it |
| Account deleted during a sync: server error | reproduced | `account_gone` |
| On every update the server was killed after 10 seconds in the middle of its requests | 12 s without the signal, 1–3 s with it | it gets the stop signal and finishes |
| A whole team signing in on one Wi-Fi was blocked | tested | room for a team |
| Team notifications only in English (#44, 33) | – | the phone's language, seven languages |
| Nobody noticed when the list of deleted accounts stood still | – | one email after an hour |

## Later

| From about | What | Why |
|---|---|---|
| before public launch | Backup and restore drill on another machine | Needed before there are real users |
| 1,000 | "Only what changed" when reading documents | Each opening reads all of them; most of the traffic. The app and server both change, older apps keep the old way |
| 10,000 | Continuous database backup instead of one dump a night | The nightly dump grows with everything ever stored |
| 2nd API process | Limits and notifications out of the process's memory | Each process would count for itself |
| 100,000 | Jobs (mail, deletion list) away from the web server | They would compete with the athletes |

Not worth doing now: splitting the server into services, a cache, Kubernetes. Nothing measured asks for it.

## Older apps

- The app builds of today work with the new server: no field removed, no answer changed except errors that turned into successes.
- **Rollback tried:** the version running now works on the new database layout (sign-in list, push, workouts, documents).
- **Together with the product branch tried** in a private copy: two small conflicts (`auth.js`, `parent.js`), then 208 server tests and 23
  database tests pass. Its older-dated migration (`20261223100000_consent_language`) applies after the newer ones, and the result matches the
  schema. How to solve the conflicts is in section 9 of the [report](https://github.com/jado-op/athle/blob/task/technical-excellence-app/docs/technical-excellence/README.md).
