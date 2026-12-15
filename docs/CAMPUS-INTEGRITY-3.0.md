# Campus Phase 3.0 — integrity

Project 3 (`docs/CAMPUS-PROJECT-3.md`) starts with this phase: before Campus gets smarter, everything it shows, recommends,
scores and stores has to be correct. Written 2026-12-15. Status words: **done** means the code changed and a test covers it;
**CI pending** means it compiles only in CI and hasn't run there at the time of writing; **not done** means what it says.

## 1. Baseline (before this phase)

From the Campus audit (2026-12-14):

| | Before 3.0 |
|---|---|
| Concepts | 156, all with a full lesson written (122 full lessons: 91 published, 31 held for outside review) |
| Old short Swift lessons | 125, every one shown, searchable, recommended and reviewable — including the old versions of the 31 held lessons |
| Pain | a Campus lesson (`pain`) that the recommender put first whenever pain was open |
| Eligibility | none: "held for review" hid the new lesson, while its old version stayed visible |
| Review | questions stored by array index; an unknown or wrong answer could still advance |
| Scenario feedback | four verdict words (`best`, `ok`, `more_info`, `unsafe`); "ok" mixed a reasonable alternative with a misconception |
| Campus data | `campus.*` backed up to our server as plain text |
| Reset | none for Campus; Delete twin was hidden while only an interview draft existed |
| Language | lesson texts swapped one by one: a half-translated lesson mixed languages |
| Tell | a question ("should I skip legs?") was parsed like an instruction and could change the plan |
| Pack | no minimum build or feature list; a broken download had no last-known-good fallback |

All existing content, backend and harness tests passed at the audit; section 15 has today's counts.

## 2. One eligibility mechanism (§6) — done

- The content build classifies every old lesson (`content/src/campus/legacy.js`, `classifyLegacy`) and writes an
  `eligibility` block into the signed pack: `restricted` (old lessons that may not be shown), `revoked` (any lesson withdrawn
  after release; empty today) and `heldConcepts` (concepts whose full lesson waits for an outside review).
- The app has **one** door: `CampusCatalog.visibleTopics(allCampusTopics, eligibility:)` (Foundation, harness). The global
  `campusTopics` is that filtered list, so every reader goes through it: library, search, `LessonPicker`, `CampusRecommend`,
  `CampusLinks` ("Read next"), `CampusLibrary.lessons(tagged:)`, review, the Watch's Campus page and Tell's
  question answers. `allCampusTopics` is used only by tests and the status check.
- **Fail closed**: a pack without an eligibility block (an older server, a broken download) hides every old lesson in
  nutrition, supplements and substances, plus `pain`.
- A lesson that disappears while open (revoked, or the pack changes) shows "This lesson is being reviewed" instead of opening.
- A topic with nothing left to show reads "Being checked by an outside expert. The lessons open once that review is done."

## 3. The 125 old lessons (§7) — done

| Class | Count | Shown | Rule |
|---|---|---|---|
| superseded | 56 | the full lesson instead | a published full lesson has the same id, or `replaces` it |
| duplicate | 12 | yes | its concept has a published full lesson under another id; kept until Phase 3.1 merges them |
| unmapped | 21 | yes | not mapped to any of the 156 concepts; Phase 3.1 maps or retires them |
| held-concept | 31 | **no** | its concept's full lesson is held for outside review |
| needs-review | 5 | **no** | topic nutrition, supplements or substances, no full lesson yet |

- **superseded (56):** adaptation, am-deceleration, am-mobility-stability, am-muscles, am-patterns, am-push-pull,
  am-squat-hinge, balance, bs-hrv, bs-recovery-strain, bs-resting-hr, bs-trends, coach, confidence, dg-attention,
  dg-before-games, dg-comparison, dg-notifications, dg-sleep, feedback, game-plan, healthy-data, landing, leadership,
  positioning, ps-bad-games, ps-focus, ps-goals, ps-identity, ps-imagery, ps-keep-it-fun, ps-perfectionism, ps-reset,
  ps-routines, ps-self-talk, rc-cold-water, reading, rest-days, sr-consistency, sr-downshift, sr-how-much, sr-naps,
  sr-school-stress, sr-travel, teammates, tr-growth-spurts, tr-prevention-programs, ts-acceleration, ts-conditioning,
  ts-in-season, ts-more-less, ts-power, ts-sets-reps, ts-soreness, ts-specificity, years
- **duplicate (12):** am-coordination, check-ins, dg-intentional, mistakes, overtraining, pressure, ps-mental-health,
  ps-motivation, ps-nerves-excitement, qualities, technique-load, what-matters
- **unmapped (21):** am-locomotion, dg-recovery-time, force, ps-emotions, rc-sick-return, rc-sleep-bank, sc-adjusting,
  sc-own-session, sc-reading-body, sc-season-plan, sleep-power, specialise, sr-after-games, sr-routine,
  tr-how-fitness-fades, tr-more-than-one-sport, ts-fatigue, ts-frequency, ts-off-season, ts-relative-strength, warm-up
- **held-concept (31, hidden):** am-joints, body-basics, fuel-basics, hydration, nu-carbs, nu-energy-availability, nu-fats,
  nu-food-worries, nu-game-day, nu-growth, nu-hydration-check, nu-iron, nu-pre-practice, nu-protein, pain,
  rc-caffeine-sleep, recovery-eating, su-caffeine, su-checklist, su-creatine, su-evidence, su-marketing, su-preworkout,
  su-protein, su-risks, su-vitamins, su-what, sub-alcohol, sub-cannabis, sub-nicotine, sub-saying-no
- **needs-review (5, hidden):** nu-electrolytes, nu-timing, su-food-first, su-sports-drinks, sub-alcohol-recovery

Visible today in a build that reads eligibility: **91 full lessons + 33 old short lessons**. 36 old lessons are hidden.
`docs/CAMPUS-STATUS.md` (generated) carries the same numbers per concept.

**Consequence the owner must see:** the whole Nutrition area of "Keep growing" (nutrition, supplements, alcohol/nicotine) is
empty until an outside review happens, because every lesson in it is held. Before 3.0 the old unreviewed versions filled it.

## 4. Bypasses closed (deliverable 6)

| Path | Before | Now |
|---|---|---|
| Search | listed every old lesson | visible lessons only |
| "Read recommended" / `LessonPicker` | could pick a held lesson's old version | visible only; test: no recommender returns a restricted id |
| "Read next" (`CampusLinks`) | hand-picked links to held lessons | visible only |
| Tag lookups (`lessons(tagged:)`) | all lessons | visible only (creatine tag returns nothing) |
| Fact cards | — | shown only inside a lesson that can be opened |
| Review | old questions of held lessons | `CampusCatalog.isReviewable`: visible lessons only |
| Watch Campus page | read the recommender | same door |
| Deep link / pending lesson id | opened anything | opens only a visible lesson, else "being reviewed" |
| Learned count | counted hidden lessons | `countedLearned`: visible lessons only |

## 5. Safety access (§8) — done

- Pain is **not** a lesson. `LessonPicker`, `CampusRecommend` and the growth recommender return no lesson for open pain; the
  app's pain path ("stop and get checked", the area picker, the head pause) is the only answer. The old `pain` lesson is
  restricted.
- "Need to talk to someone?" and the emergency card stay free and outside the 3-a-day allowance (`isHelpLesson`).
- Help lines by country (§15): see section 11.

## 6. Review scoring (§10) — done

- Review items have stable ids (`<lesson>/<question id>`, `CampusReviewItem`); the old index-based records are migrated once
  (`CampusReview`), unknown ids are dropped, never guessed.
- `CampusCatalog.reviewOutcome(items:wrong:)`: a wrong **or unknown** answer never advances the schedule; only a correct
  answer does. Hidden lessons are never asked.

## 7. Scenario semantics (§11) — done

Every scenario choice now carries one of six kinds beside its verdict (`content/src/campus/scenario-kinds.js`, 543 choices):

| Kind | Count | Label in the app | Verdicts it may sit on |
|---|---|---|---|
| appropriate | 204 | Best choice | best |
| reasonable_alternative | 49 | Reasonable too | ok |
| needs_more_information | 9 | Find out more first | more_info |
| inappropriate | 117 | Not the best move | ok, more_info |
| misconception | 90 | A common misconception | ok, more_info |
| potentially_unsafe | 74 | Could be unsafe | unsafe |

- `validateKinds` fails the content build on a missing kind, an orphan kind or one that doesn't fit its verdict.
- Older builds ignore `kind` and keep the four verdicts, so nothing breaks there.
- **Needs review:** the kinds were assigned by an AI from each choice's own feedback text. Three were borderline and are listed
  for the reviewer: `pain/a/2`, `nu-heat-help/b/2`, `ps-pressure-others/a/2`.

## 8. Data protection (§12) — done, server enforcement needs a redeploy

- `campus` joins the sealed groups (`CloudSeal.sealedGroups`: mindset, safety, academyTwin, campus). Campus progress, review
  items and interview-adjacent state are sealed with AES-GCM on the phone; the key lives in the athlete's iCloud Keychain.
- **Plaintext migration:** `CloudSync` already re-uploads a plain server copy of a sealed group as a sealed one on the next
  sync, then the plain copy is gone (overwritten by the envelope). A phone without the Keychain key keeps Campus local only.
- **Blocking old clients:** the backend (`routes/state.js`, `SEALED_KEYS`) now refuses a plain value for any sealed key
  (`settings.mindset`, `settings.safety`, `settings.academyTwin`, `settings.campus`). The rest of the batch is saved; the
  reply carries the stored sealed copy, so an old build never overwrites a sealed backup with plain text.
- **Migration status:** the server change is in the repo and tested (backend 131/131) but **not live** until the backend is
  redeployed on the owner's server. Until then, builds up to 276 keep uploading Campus progress in plain text.

## 9. Deletion (§13) — done

- Me → Your data → **Reset Campus progress** (confirm dialog): removes every `campus.*` value on the phone and deletes the
  server backup (`CloudSync.resetCampus` → `DELETE /sync/state/settings.campus`). Training, check-ins and the twin stay;
  Campus's interview answers belong to the twin and go with Delete twin.
- Delete twin now shows whenever the twin holds anything, an unfinished interview draft included (`AcademyState.hasData`).

## 10. Language (§14) — done

- A Campus lesson is translated **whole or not at all**: `ContentL10n.wholeLessons` checks every shown text of a lesson; if
  one is missing in the athlete's language the lesson stays English and is marked, and the reader says "Shown in English:
  this lesson isn't fully translated yet." Before, a lesson could mix languages sentence by sentence.
- Coverage today (rich lessons, fully translated): German 91/91, Spanish 7/91, French, Portuguese and Italian 0/91, Japanese
  0/91. Most lessons miss only 2–11 strings (new lesson texts since the last translation run). Until they're translated,
  those lessons show in English with the label. UI text: all six languages complete.

## 11. Help resources (§15) — done

Checked 2026-12-15 against the service's own or a government page: FR 3114, ES 024, IT Telefono Azzurro 19696,
BR CVV 188, CA Kids Help Phone 1-800-668-6868 (and 988), AU Kids Helpline 1800 55 1800, JP Childline 0120-99-7777 (to 18,
16–21 h). Already there: DE, AT, CH, US, GB. Anywhere else: "Someone you trust". Hours change: check again before each
public release.

## 12. Tell intent (§16) — done

- A question changes nothing: "should I skip legs?", "why is my plan short?", "warum ist heute Ruhetag?" make no proposal.
  Tell says "That's a question — nothing in your plan changes" and lists up to three visible lessons that answer it
  (`CampusCatalog.lessons(answering:)`), or says Campus has none yet.
- Requests stay requests: "can you move my workout", "please add a game", "kannst du…".
- A mixed message is split per sentence: "My knee hurts. Should I train?" saves the pain (safety first), answers the question.
- Pain and a head knock inside a question are still taken (safety is never dropped).
- The on-device model only reads the statements, never the questions.

## 13. Pack compatibility and revocation (§17–18) — done

- The pack carries `requires` (features it needs) and the server manifest `minimumAppBuild`. An app refuses a pack that needs a
  feature it doesn't know and keeps its last good pack (cache fallback to the previous one, then the built-in pack).
- `eligibility` becomes required only when something is revoked: an older build that drops a revoked lesson from the pack
  would fall back to the old Swift lesson of the same id, so such a pack must not reach it.
- `FEATURE_FIRST_BUILD` (`content/src/campus/index.js`) must hold the first TestFlight build that ships this code. It is
  280 (the next build App Store Connect will number; `docs/RELEASES.md` records the check after upload).
- Revocation = add the id to `REVOKED_LESSON_IDS`, build, push, redeploy. The signed pack carries it; every visible list drops it
  at once.

## 14. Older builds (deliverable 20)

Builds up to 276 don't read the eligibility block, kinds, `requires` or the whole-lesson rule. On those builds:
- the 36 restricted old lessons and the pain lesson stay visible;
- review keeps index-based scoring;
- Campus progress is backed up in plain text — refused by the server once redeployed (the build keeps working locally);
- questions in Tell can still change the plan.
Nothing can fix these from the server except the plaintext refusal. The fix is the new build.

### Scope of older-build protection (Phase 3.1 closure)

| Older-build risk | Protected from the server? | How / why not |
|---|---|---|
| Plain Campus backup overwrites a sealed one | Yes, once redeployed | `SEALED_KEYS` refuses it; the stored envelope is handed back (backend test "plaintext → sealed migration") |
| Plain backup comes back after a reset | Yes, once redeployed | DELETE removes the row; a later plain push is refused, nothing is stored |
| Old build receives an envelope it can't read | Partly | The server copy stays safe. The old build reads `{sealed}` as settings and drops its own local `campus.*` keys (CloudSync applies the incoming group whole). Progress is not lost: the sealed copy holds it and comes back with the new build on a phone with the Keychain key |
| Restricted lessons, index-based review, Tell questions changing the plan | No | Code in the old build; only the new build fixes them |
| Held Academy nutrition briefing (`fuel-on-game-day`) and the food interview question | No | Academy content is compiled into the build (Phase 3.1 holds it from build 280 on). Older builds show it until they update |
| A Campus pack the old build can't read | Yes | `minimumAppBuild` / `requires` in the signed manifest; builds before 280 also ignore unknown fields and keep the built-in pack |
| An exercise or animations pack the build can't read | From build 280 on | `PackDownloader.problem` (decodes, core has items, `minimumAppBuild`) and the animations `release` guard keep the old file. Builds before 280 have no such check (Phase 2.7 R4/R5) |
| Historical backups | No | Nightly DB dumps keep plain rows that existed before the refusal went live: 14 days on the server, 30 days on the remote. They age out; a restore inside that window could bring a plain row back, and the next sync of a new build re-seals it |

App-side cases with no server part:
- **No Keychain key** (iCloud Keychain off): sealed groups stay on the phone only; nothing is uploaded, nothing plain.
- **Offline device during a reset:** it keeps its local progress; its next push is a sealed envelope (new build) and is
  stored again — a reset only clears what other devices still hold once they sync. A plain push (old build) is refused.
- **Account deletion:** every `SyncedState` row goes with the athlete (`onDelete: Cascade`, backend schema test).

## 15. Tests (deliverable 18)

New: `content/test/campus-integrity.test.js` (classification complete, eligibility, kinds validation, requires/minimum build),
`backend/test/state.test.js` (sealed groups), `app/ATHLETests/Sources/CampusIntegrityTests.swift` (one door, fail closed,
revocation, pain → safety path, recommenders, semantics, stable review ids, outcome rule, learned count, question → lessons,
whole-lesson language, help lines) and `TellQuestionTests` (questions, requests, mixed sentences, pain first, head knock).
Existing Campus tests updated for hidden held lessons.

Local results 2026-12-15: content 1,901/1,901, backend 131/131, Swift harness 646 tests with 0 failures (Foundation files
only). The app UI (Me, Tell, Campus reader and library) compiles only in CI.

CI (check.yml), as it really went:
- 41555ff: failed. The scenario choice row in `CampusReader` was too big for the type checker. Split into `choiceRow`.
- 76b8331: failed. The new row passed a `String` to `tr()`, which takes a literal. Now `AppLanguage.t`.
- 76a4000: built; two of the new behaviours failed old tests. `CampusPackTests` reused one folder, so the new fallback to
  the last good pack picked up an earlier case. `CampusExtrasTests` took the first lesson, which now has one review
  question, because scenario options without a clear right or wrong are left out. Tests now use one folder per case and
  assert the fallback; the review test picks lessons with two or more questions. No assertion was weakened.
- b662846: **green**. All four jobs passed: Xcode build and evidence (unit tests), UI tests, Watch app build, Linux checks.
  TestFlight was dispatched from that commit.

## 16. Review register (deliverable 21)

| # | Item | Who | Blocks |
|---|---|---|---|
| R1 | 31 held full lessons (nutrition, supplements, substances, pain, joints, caffeine/sleep, recovery eating) | registered dietitian / sports physician | the Nutrition area; nothing in it is shown |
| R2 | 5 needs-review old lessons | same | stay hidden; may be retired instead |
| R3 | 543 scenario kinds, three borderline | sport psychologist / educator | labels only |
| R4 | machine translations of Campus (accepted by the owner without native review) | — | nothing |
| R5 | help-line hours | owner, before each public release | nothing |

No lesson has had an outside expert review. None is marked reviewed.
