# Campus learning history: where we stand before Phase 3.2B

Written 2026-12-21 for the product discussion with Dominik's strategist. It describes and recommends; it decides nothing and
changes no app behaviour. Base: master `a17ef04` plus the 3.2A candidate. [Task #13](https://github.com/jado-op/athle/issues/13),
[approved 3.2B scope](https://github.com/jado-op/athle/issues/13#issuecomment-7783480033),
[design](https://github.com/jado-op/athle/issues/13#issuecomment-7781866589), [3.2 proposal](CAMPUS-PHASE-3.2-PROPOSAL.md),
[learning science](CAMPUS-LEARNING-SCIENCE-3.1B.md).

**Evidence labels.** *Tested*: `CampusSyncBaselineTests` shows it on iOS ([run 50924396927](https://github.com/jado-op/athle/actions/runs/50924396927),
994 tests, 0 failures, 3 skipped). The two-phone tests simulate the server, and the simulator has no Keychain, so they ran on an unencrypted settings
group that takes the same sync path; Campus itself, encrypted on two real phones, is still to be checked. *Read*: follows from
the code, no test yet.

## In one page

- Campus remembers **which lessons were finished** and **when each lesson is due for review**. It does not remember a single
  answer. It can't say which idea an athlete found hard.
- 3.2A supplies the missing vocabulary: stable names for 245 learning objectives and 236 questions, with versions. Nothing
  in the app uses it yet.
- The backup is private (sealed on the phone) but **not safe for a learning history**: a reset is undone by the athlete's
  second phone, and two phones used offline lose one phone's progress. This is why 3.2B comes before personalization.
- The questions are thin. Only 14 objectives have two scored questions, so today we could rarely tell "remembered the idea"
  from "remembered the question". More software can't fix that; more questions can.
- The largest open decisions are about the product: what is worth remembering, what the athlete sees, and what we refuse to claim.

## 1. What Campus remembers about each athlete

| Stored on the phone (`campus.`) | Meaning |
|---|---|
| `learned` | IDs of lessons read to the end. No date per lesson |
| `review`, `reviewVersion` | Per lesson: which review step (1, 3, 7, 14, 30, 60 days) and the due day |
| `lastLesson` | The lesson finished last |
| `newLessonDates` | The last ten finish times, for the free daily allowance |
| `weekLessons` | Lessons finished per week, last 12 weeks |
| `revisionSeen` | Which updated lessons were opened again |
| `guidesPassed` | Sport guides whose quiz was passed |

Not remembered: any answer, which option was picked, a lesson opened but not finished, "I don't know", or an unfinished
review. Written reflections are unsaved on purpose and stay so. Campus's interview answers and the long reads belong to the
twin (`academyTwin.`), not to Campus.

One number leaves in readable form: lessons finished this week, for the parent page (`CloudSync.weekSummary`).

## 2. How learning objectives are represented

328 are written, 245 belong to ideas athletes can see; the rest are held for expert review. Each has a stable ID, a concept,
a type (explain, compare, apply …), the lessons that teach it and the questions that check it, each with a written reason.
3.2A ships only the ID, concept and version, plus each question's link to one **primary** objective. Meaning changes need a
new ID, so an old answer can never silently count for a new idea.

Two limits:

- 25 older lessons are still visible. Their quizzes have position-based IDs and no objectives.
- The objective list works only with the **built-in** content. After an over-the-air content update the phone has no list
  until the next app build (deliberate, [#19](https://github.com/jado-op/athle/issues/19)–[#21](https://github.com/jado-op/athle/issues/21)).
  A history must survive that, and personalization would pause.

## 3. How review answers are stored

They aren't. A review asks up to two questions for each of three lessons. At the end each **lesson** moves one step out, or back
to tomorrow if any answer was wrong. The answers are then dropped. 42 of the 91 modern lessons have one scored question, so
their review repeats that question every time.

## 4. How misconceptions are represented

As ideas, never as labels on people. 128 are written, 96 on visible concepts. 53 of those match a wrong option in a question we
deliver and score, so a pick could one day trigger a specific explanation. The list isn't in the app, and answer options have
**no stable ID**, only a position. Recording "which option" needs option IDs first; adding them is a content-contract change.

## 5. How changed questions are handled

Well, on the content side. Lesson, question, mapping and scoring each have their own version. A build test fails when a
question changes without a matching entry in the reviewed ledger. Withdrawn questions keep their reserved place; retired ones
can never be reused. No athlete record refers to these versions yet. The approved rule: an old answer stays attached to the
version it was given to, and is never rescored.

## 6. How encrypted synchronization works

Everything under `campus.` is one document. The phone encrypts it (AES-GCM) with a key kept in the athlete's iCloud Keychain;
our server stores an unreadable block and refuses plain text. The document with the newest **phone** time wins as a whole.

| Finding | Evidence | Consequence |
|---|---|---|
| Whole document replaced ([#25](https://github.com/jado-op/athle/issues/25)) | Tested | Two phones used offline: one phone's lessons disappear |
| The winner is decided by the phone's clock | Read | A phone with a wrong clock can win for a long time |
| `revisionSeen` has a format the backup can't carry, and taking a backup deletes it | Tested | "Updated" marks return on lessons already reopened |
| Without the key (iCloud Keychain off, phone lost) a new phone leaves the old block alone | Read | Safe, but silent: private groups are never backed up again and the athlete isn't told |
| Two new phones can each create a key before the Keychain syncs | Read | One phone's block may stay unreadable |
| The encrypted block isn't tied to account or purpose | Read | Needs a server fault or attack to matter; the approved 3.2B design closes it |

## 7. How offline history could work

The approved design fits: each answer is a small unchangeable record with its own random ID, saved on the phone first and
sent later. Merging two phones means keeping both sets; sending twice does nothing. 52 synthetic checks of this model passed in
[#13](https://github.com/jado-op/athle/issues/13#issuecomment-7792344594). They model the server and don't test the real one.

It can't live in today's document store, which allows 200 documents per account and 512 KB per document. It needs its own small
server table. Reading, review and safety help must work fully offline, whatever the sync state.

## 8. Account changes and several devices

- Log out backs up, then clears the phone. If the athlete logs out **without** a finished backup, queued deletions are cleared
  too, so a Campus reset made offline can come back at the next sign-in (*read*).
- Guests and athletes waiting for a parent's OK keep everything on the phone. That must also hold for a history.
- The encryption key belongs to the Apple ID, not the ATHLE account. Two accounts on one Apple ID share it.
- Account deletion removes all server rows. Encrypted database backups keep them up to 14 days on the server and, where the
  offsite copy is set up, 30 days there. The privacy text should say so for learning records.

## 9. Deletion and reset

"Delete twin" leaves a marker, so other phones delete their copy too. **"Reset Campus" has no marker** ([#24](https://github.com/jado-op/athle/issues/24)):
the second phone, even online and unused, uploads its old copy at its next sync and the reset is undone (*tested*). The earlier audit
described this for offline phones only; it is wider. Me also shows "Done" when the server deletion is still pending (*read*).

The approved fix is a numbered "generation" kept by the server: a reset raises it, and anything written before is refused.
Old app versions don't know the number, so the server must refuse their Campus writes after the first reset. A smaller step
is possible sooner: give Campus the marker the twin already has. It would fix the visible bug, not the merge problem.

## 10–12. What exists, what is missing, what to keep

| Keep as it is | Why |
|---|---|
| Signed content with withdrawal protection (#22) | A withdrawn lesson can't return |
| Objective, question and version contract (#12) | The basis for honest records |
| Encryption on the phone; server refuses plain text | The privacy promise |
| `campus.learned` as reading history | Never turned into proof of learning |
| Review without points, reminders or guilt | Product rule |
| Concept graph with written reasons (143 links shipped) | "Read next" can say why |
| Twin and Campus deleted separately | Two promises, two buttons |

Missing for genuinely personal education, in order of effect:

1. **More independent questions.** 124 of 245 visible objectives have a scored question of their own; 110 of them have one, 14 two.
2. **A record of answers** (3.2B stores and syncs it, 3.2C defines it).
3. **Review by idea instead of by lesson** (3.2D).
4. **Stable option IDs and the misconception list in the app**, for feedback that fits the actual mistake.
5. **Transfer questions.** 156 are written; none is delivered ([#30](https://github.com/jado-op/athle/issues/30)).
6. **Objectives in downloaded content**, so an over-the-air update doesn't pause everything above.
7. **A place where the athlete sees and deletes the record.**

## 13. Decisions still open

| # | Question | Recommendation |
|---|---|---|
| 1 | Record only review answers, or also choices tried inside a lesson? | Review answers first. Lesson scenarios are for exploring; recording them changes how safe they feel |
| 2 | Record which wrong option was picked? | Yes, once options have stable IDs. On the phone and sealed; used only to explain, then to choose the next question |
| 3 | Does the athlete see the record? | Yes, in plain sentences, with delete per idea and for all |
| 4 | How long do we keep answers? | Set a limit before launch. Proposal: 24 months, or fewer if review needs less |
| 5 | Does "Delete twin" also delete it? | No. Keep two clear buttons. It was asked in the 3.2 proposal; the approved 3.2B design keeps them apart |
| 6 | What if the encryption key is lost? | Tell the athlete, and offer to start a new backup from this phone. Never replace the old one silently |
| 7 | Fix the reset bug now, or with 3.2B? | With 3.2B, unless 3.2B is more than a few weeks away; then the small marker first |
| 8 | Should the parent page keep the weekly lesson count? | Keep the count, never add answers or objectives. The strategist should confirm |
| 9 | When may objectives ship over the air? | After the version checks in #19–21 |

Decisions 1–5 and 8 are product and privacy choices. By the project's rules product and privacy scope is Jacob's to confirm.

## 14. Opportunities beyond the roadmap

- **Review at the useful moment.** The graph already says where an idea applies (before a game, after a hard day). A classroom
  study found review just before use worked best (R3); whether that holds in an app is a hypothesis.
- **"I'm not sure" as an answer.** It is honest, avoids lucky guesses, and is a better reason to review than a wrong tap.
- **Explain it to a teammate.** Two athletes, one phone, nothing stored. Practises recall without scoring it.
- **Season memory.** At the season's end: "Ideas you came back to", in counts, with no grade.
- **Question quality.** A question many athletes miss may be a bad question. That needs shared data, so it is a separate consent
  decision. Until then, test questions with a few athletes in person.

## 15. Telling five kinds of evidence apart

Never one number, never "mastered". Keep five separate facts, each with the sentence we could defend:

| Kind | What would count | Possible today | Honest sentence | What it does not show |
|---|---|---|---|---|
| Exposure | Finished the lesson | Yes, without a date | "You read this" | That it was understood |
| Recognition | Picked the best option in review | Asked today, not stored | "You picked the best answer on 3 March" | That they could say it unaided; guessing is possible |
| Recall | Answered from memory, then compared | Shown in 91 questions; the self-check isn't recorded | "You checked yourself" | Correctness: even with the right answer in front of them, pupils in one study gave credit to 44 % of their wrong answers (M2) |
| Application | Best choice in a **new** situation | Partly: most scored questions describe a situation, but are repeated | "You used it in a new situation" | That they do it in training or a game |
| Retention | Right again after a real gap, on a **different** question | Only for the 14 objectives with two scored questions | "Right again after 30 days" | That it lasts, or carries over |

Rules that keep this honest: a repeated question is the same evidence again; one answer counts for one objective; "not sure"
and a missing answer are neither right nor wrong; a new version starts fresh; no combined score; nothing here changes a workout.

## If 3.2B is confirmed: a sensible cut

1. Local answer record with IDs and versions, no sync, with "see and delete".
2. Server generation, durable reset, refusal of old writers. Fixes #24.
3. Encrypted merge between phones and a careful move from today's document. Fixes #25.

Each step ships something testable and can stop there. The three tests in `CampusSyncBaselineTests` are the first acceptance
checks: they turn from "known gap" to "passes" as steps 2 and 3 land.
