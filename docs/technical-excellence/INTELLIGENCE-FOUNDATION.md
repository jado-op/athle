# What ATHLE Intelligence would need underneath

Recommendations only. Nothing here is built, and what the intelligence says or does is Dominik's. Sealing, retention and sync are technical; anything that
changes what is stored about a person needs Jacob and the privacy policy first.

## What is there

- **Facts with an origin exist once:** `AthleteContextEvent` has an id, when it was told, from/until, kind, source, the athlete's own words, checks and a
  status. It keeps 120 events, then drops the oldest. This is the shape to grow from, not a second system.
- **Everything else is state, not history.** The day status, goals and most settings overwrite the last value.
- **What the twin concludes is worked out fresh** from the data and can be hidden per line (`knowledgeHidden`). That is right: a stored conclusion outlives its reason.
- **Private groups are sealed** with a key only the athlete's iCloud has. The server can't search, join or learn from them.
- **The backup works on whole documents**, 512 KB each. At about 400 bytes per event, sealed, one document ends near 1,000 events (estimate).

## Recommendations

| Need | Recommendation | Why |
|---|---|---|
| Long-term history | An append-only list of facts on the phone (SwiftData), one row per fact. Day and week summaries worked out from it | Overwriting loses history; summaries can always be rebuilt |
| Temporary and lasting | `validFrom`, `validUntil` and a kind with its own lifetime ("tired legs" days, "left-footed" no end). Expired facts stop counting, they aren't deleted silently | Today each store has its own rule |
| Origin and time | On every fact: who said it (athlete, watch, coach, worked out), when it was told, which day it is about, time zone, app version | Two dates are needed: telling on Monday about Saturday is normal. Worked-out facts must never look like said ones |
| Correcting | A correction is a new fact pointing at the old one; the old one stops counting at once | Undo, and two phones can join it without guessing |
| Forgetting | Deleting removes the words and leaves only an id "deleted on", which beats every older copy | Without that mark an old phone brings it back (#24) |
| Conclusions | Don't store them. Store the rule's id and the ids of the facts behind it, if anything | Deleting a fact then removes everything drawn from it |
| Personalisation | On the phone, from the athlete's own data. No health text to the server, no comparison with other athletes | The product rules, and the server can't read it anyway |
| Sync | Facts by id in sealed monthly packs instead of one document. Joining = all ids, minus the deleted ones | Small uploads, no 512 KB wall, two phones never overwrite each other |
| Separation | Three sealed groups with their own delete: **health** (pain, illness, sleep, heart), **learning** (Campus), **preferences**. A rule names the groups it reads | "Delete my health notes" must not take Campus along, and learning must not quietly read health |
| Apple Health and Google | Stay out of the store and out of the backup; a fact may say "from the watch", without the value | Existing rule |
| Measuring use | Counts on the phone only, as now | – |

## Order

1. **Reset numbers (#24) and joining two phones.** Without them a long history makes every sync fault permanent. In work on branches.
2. **Recovering the key.** If iCloud Keychain is lost, so is the whole sealed history. Decide first whether the athlete gets a recovery code.
3. Facts table on the phone, filled from `AthleteContextEvent`, read by nothing new.
4. Monthly sealed packs.
5. Only then anything that reads across months.

Not recommended now: a vector database, a server-side profile, an event server, or a second copy of the training log. Nothing planned needs them.

## Decisions before step 3

- **Jacob:** how long facts are kept, and whether there is a recovery code. Both change the privacy policy.
- **Dominik:** what an athlete sees and can correct, and which kinds of fact the product really uses. A kind nobody reads shouldn't be stored.
- **Lawyer:** whether a long health history of 13 to 15 year olds needs its own consent and an impact assessment.
