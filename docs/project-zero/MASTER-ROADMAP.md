# ATHLE master roadmap: draft for the two founders

2026-12-25. **A draft to finish together, not a decision.** It replaces the earlier [proposal](stage-7/06-roadmap.md) as the one roadmap. The reasons are in the [founder report](stage-7/README.md), the ideas in [zero to one](zero-to-one/README.md).

## On one page

**What ATHLE becomes exceptional at:** *Tell ATHLE once. See what changes. Try it before you decide.*

```
NOW           1 Bring it home ──► 2 Make it true ──► 3 Make it visible ──► 5 Give the year a shape
                                                            │
WITH PEOPLE   4 Ask athletes: ideas now, on paper ──► the app, once step 3 can be held in the hand
WITH EXPERTS  coach · clinician · teacher: each unlocks one named part, nothing else waits for them
BESIDE IT     6 Campus that teaches            LATER   7 The Twin over years
```

**The three things that hold up the most**
1. **Our finished corrections aren't on master.** Until they are, every new step is built on two different apps.
2. **No athlete has been asked.** Four [cheap tests](zero-to-one/ask/README.md) need no build and can start this week.
3. **No professional has read anything.** Two packages are ready to send.

None of the three is solved by more analysis or more code.

## The steps

No dates: these steps wait for people more than for code. A step starts when the one before it has passed its test.

### 1 · Bring it home
**Athletes get:** the safety and trust corrections that already exist. Nothing new to learn.
**Order:** Jacob's safety fixes → our corrections → Jacob's redesign. One at a time, each reviewed by a session that didn't write it.
**Safety fixes, in words:** tests can be started while ill or after a head injury · a head injury pauses only until midnight · an ill athlete can add a full exercise · "Skip" after pain skips the next exercise too · old pain returns on the Watch.
**Done when:** on master, every check green, one tester build on a real iPhone and Watch.
**Needs:** Jacob, back 28 December. His recorded OK where our corrections touch pain, illness or how hard athletes train.
**Risk:** two large branches change the same screens. So: small packages, not one big merge.

### 2 · Make it true
**Athletes get:** the same answer on every screen.
**Work:** one shared list of today's facts, each with its source · dates that stay put after a flight · a calendar event stays the same event when it moves · the time the athlete says is the time that is planned · settings survive a new phone.
**Done when:** the same twelve invented days look the same on Home, Workout, Twin, Watch and widget.
**Needs:** the order of step 1 settled, and decision 2.

### 3 · Make it visible
**Athletes get:** "You said: practice was hard. We changed: six minutes shorter, two exercises out. Legs feel fresh? Tell us."
**Work:** one card on Home · the true comparison behind it · take it back with one tap · words for every reason that has none.
**Done when:** the card appears only if the workout really differs, and is readable at the largest text size.
**Needs:** decisions 1 and 3. The comparison itself can be built during step 2.

### 4 · Ask athletes
**Now, on paper:** last changed practice · last "don't do that" · *Try it first* with the prototype · quiet against daily. [Kit](zero-to-one/ask/README.md)
**After step 3, with the app:** five to eight athletes, invented profiles. [Kit](usability-test/README.md) Adults also give the same day to three competitors.
**Done when:** most can say, without help, what changed and why.
**If not:** change step 3 before anything is added.

### 5 · Give the year a shape
**Athletes get:** a tournament with a first and last day, a main event, a camp, a trip, a second sport, a look back at the season's end.
**Work:** four optional facts for an event (last day, importance, confirmed, time zone), later training blocks. **[Tried in a prototype](experiments/events/README.md):** dates, tournaments and camps come right and no existing plan changes. Two sports in one season and what "important" should change stay unsolved: the second is the coach's question.
**Done when:** our 13 invented calendars are planned without a contradiction, and a coach has signed off every amount.
**Needs:** decision 5, a coach. Older app versions must still read the data. The prototype shows how.

### 6 · Campus that teaches
**Athletes get:** questions that need thinking, a lesson at the moment of a reason ("Why less today?").
**Order:** outside reader → athletes try the [ten ideas](campus-pilot/README.md) → more ideas → only then anything is stored.
**Done when:** the reader agrees, athletes understand the questions, and answers alone give nothing away.
**Needs:** a teacher or sport psychologist. **Nothing about learning is stored** before deletion, sync and privacy are solved ([#24](https://github.com/jado-op/athle/issues/24), [#22](https://github.com/jado-op/athle/issues/22), [#34](https://github.com/jado-op/athle/issues/34), [#12](https://github.com/jado-op/athle/issues/12)). Two known faults stay on the list: which version of a lesson was read is missing from backups, and learning records don't sync yet ([#25](https://github.com/jado-op/athle/issues/25)). Held lessons stay held.

### 7 · The Twin over years
**Athletes get:** an honest picture of how they develop, in what they did and what they wrote.
**Done when:** every statement shows its count, and patterns still hold in later weeks. Today one of them would appear for about half of athletes by pure chance.
**Needs:** steps 2 and 5, and someone who knows statistics.

## Zero-to-one ideas: each has a door it must pass

They don't enter a step by being interesting.

| Idea | Goes on if | Then belongs to |
|---|---|---|
| **Quiet by default** | It misses no more unusual days than daily questions | Step 3, and N24: today a measured short night can go unused without a check-in. **Ask first: it changes what Home is** |
| **Try it first** | Athletes can say what they give up, and nobody reads it as permission | After step 2 |
| **Rules from people you trust** | Three professionals can state their usual limits with the [list](zero-to-one/ask/physio-list.md), and somebody has checked the exercises | After step 2, with a clinician |
| **Bring the message** | Most athletes had such a message in the last month | After step 2. Our reading still makes believable mistakes |
| **Then and now** | Athletes write one sentence and like meeting it again | Step 5, small and early |
| **You plan, it checks** | Older athletes want to place their own week | After step 5 |

## Decisions

**Already decided:** independent work and product direction (Dominik, 25 December) · D1 to D5, U1 to U5, K1 to K5 in the [register](finding-register.md).

**Decisions 1 to 5 hold something up. Please take them first.**

| | Question | We recommend | Who | Holds up |
|---|---|---|---|---|
| **1** | Is "it listens, and shows what changed" the one thing? | Yes, until athletes say otherwise | Both | Step 3 |
| **2** | One shared list of facts before new screens? | Yes, grown from Jacob's | Both | Step 2 |
| **3** | Which look? | The mix: today's calm look, crossed-out changes, four lines on the Twin | Both | Step 3 |
| **4** | Who are the coach, clinician and teacher? | One of each. A trusted person nearby is enough to begin | Dominik | 5, 6, parts of 1 |
| **5** | Four optional facts for an event | Yes, [the prototype](experiments/events/README.md) worked | Jacob | Step 5 |
| 6 | Recovery % and Strain before enough is known | Hide until known, words before numbers | Jacob | – |
| 7 | May an unconfirmed event ease training? | No. Ask a week before. The price: if nobody answers, the day before a real game has normal leg work | Both, coach | Step 5 |
| 8 | Quiet or daily check-in | Paper test first, then decide. [Our engine test](experiments/check-in-value/README.md): besides pain, illness and today's plan, 6 of 17 answers change a typical day, and 5 of them give the same lighter workout | Both | Final form of step 3 |
| 9 | Deletion and sync | [As proposed](issue-24/PROPOSAL.md) | Jacob | Step 6 |
| 10 | Seven questions on training rules | [J0 to J6](stage-3b/README.md) | Jacob, some with the coach | Parts of 1 and 5 |

## Who can do what tomorrow

| | Without waiting for anyone |
|---|---|
| **Dominik** | Send the two packages · ask ten athletes the two questions · name the three people |
| **Claude for Dominik** | Package our corrections for review · the true comparison (step 3) on the branch · confirmed small faults, test first |
| **Jacob** | Finish the safety fixes · decisions 5, 6, 9, 10 · confirm the [working agreement](../WORKING-AGREEMENT.md) in writing |

## What we protect

One decision a day · pain, illness and head injury first · compared only with oneself · works offline, without an account or a watch · nothing private for coaches or parents · every sport · the live workout · Campus with checked sources · safety is never paid.

## What we don't build

Rankings and leagues · injury forecasts · food and weight tracking · a view into private answers for coaches or parents · outside AI for athletes' data · more exercises or topics as a goal · a photo of the gym.

## What would change the order

- **A safety fault in a tester build:** always first.
- **Athletes don't notice or don't care about the change:** stop after step 4 and rethink decision 1.
- **A competitor already does it as clearly:** lead with the year (step 5).
- **The coach rejects part of the training logic:** that comes before everything visible.

**The alternative worth discussing: launch first.** Steps 1 and 4, then the App Store. Earlier feedback from many people, but the first impression contains contradictions we know about. Sensible only with step 1 complete.

## What we still don't know

Whether athletes understand it, like it, keep using it or get better. Whether the amounts are right. How it feels on a real phone, on the Watch and with VoiceOver. **The green checks in this project say that the app does what we intended. They don't say that it helps.**
