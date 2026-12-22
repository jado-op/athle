# Tell ATHLE: benchmark and recommendation

Parser measured: commit `a17ef04`, rules only (`TellParser` + `TellSpelling` + word list version 3). 278 sentences, 22 December 2026.
All sentences were invented for this benchmark; none comes from a real athlete. They lean towards hard cases on purpose, so
the counts show **where** it breaks, not how often it breaks in daily use.

**In short.** 102 of 278 sentences were read fully right. 72 proposed something the athlete did not say, and in 36 of those the
proposal was the reverse ("I can't make practice today" → practice on). In 93 of the 95 partly, wrong or opposite readings, nothing on the
screen says that something was missed. The athlete still has to tap Apply, but the proposals are already ticked.
The most serious case: **"I have a concussion" is not understood at all**: no pause, no safety line.

## After the correction (`c2eac8a`)

| Set | Version | total | correct | partly | honest | lost | wrong | opposite |
|---|---|---|---|---|---|---|---|---|
| Benchmark | before | 278 | 102 | 23 | 78 | 3 | 36 | 36 |
| Benchmark | after | 278 | 148 | 15 | 99 | 0 | 14 | 2 |
| Fresh sentences ([`holdout.json`](holdout.json)) | before | 40 | 15 | 3 | 6 | 2 | 4 | 10 |
| Fresh sentences | after | 40 | 27 | 1 | 9 | 1 | 1 | 1 |

The parser was corrected with the benchmark in view, so its own gain flatters. The 40 fresh sentences were written before looking at any result on them and are the fairer figure; the same
author wrote both, and two head words and one time form were added *after* that run. Reversals fell because negation, moved events, denial and other people are now understood as such, and doubt is shown instead of guessed.
Still missing: undo, follow-ups, ending pain or travel, a new practice time, and any measurement of Apple's model. **Everything below describes the parser before the correction.**

`SET=holdout sh …/run.sh <commit> <empty folder>` runs the fresh sentences. Give the exact commit, not `HEAD`.

## 1. How to run

```sh
sh docs/project-zero/stage-2/tell/runner/run.sh <commit> <empty work directory> [--write]
```

Needs git, node and Docker (`swift:6.0`). `run.sh` takes the parser and word list from the given commit with `git show`, compiles
them unchanged with `runner/main.swift`, and `runner/score.mjs` classifies and counts. `--write` replaces the `result` fields in
`benchmark.json`. To check the parser fix, run the same command on its commit without `--write` and compare.

**`benchmark.json`**: each sentence has language, category, context (time and what is scheduled), sometimes the `previous` message,
the expected changes, the reverse readings to watch for (`opposite`), the harm if misread, and the recorded result. The harm classes are the five
requested plus one added: *false change* (someone else's news applied to the athlete).

| Notation | Meaning |
|---|---|
| `practice:off:2026-12-16+1` | practice off from that day, for 1 day |
| `comp:game:2026-12-18T19:00`, `compOff:2026-12-19` | game added, competition removed |
| `status:sick:…+2`, `noGym:…`, `busy:…`, `equip:…`, `time:DAY:MIN`, `exam:DAY` | as named; `*` accepts any value |
| `workout:DAY:NAMES:EFFORT:MIN`, `training:…`, `fatigue:DAY:REGIONS:LEVEL`, `result:…`, `pain:AREAS:LEVEL`, `head`, `well` | the parser's other proposals |
| `practiceTime`, `practiceLen`, `noPain`, `unset`, `move`, `undo`, `keep`, `ask` | what the athlete meant but the app **has no change for today** |

**How an answer is classified** (`score.mjs`, no hand-marking afterwards; the expectations themselves are my judgement)

- **correct**: everything expected, nothing else. If nothing should change, no proposal counts as correct.
- **partly**: some of it is right; a part, a time or a length is missing.
- **honest**: no proposal, and the app says it did not use the sentence.
- **lost**: no proposal and no word about it.
- **wrong**: at least one proposal the athlete did not say.
- **opposite**: a proposal that reverses what was said.

The two filters in `TellView.swift:226-232` are applied: "remove the game" is hidden when no game is on that day, "not sick anymore" when not sick.

**Limits.** Apple's on-device model path (`TellModelReader`) cannot run on Linux, so it is **not measured**. iPhones with Apple Intelligence may do better or
worse. German and Spanish sentences were not checked by a native reader; fr, pt, it and ja are samples of 3 to 5, too few to conclude anything.

## 2. Results

| all | total | correct | partly | honest | lost | wrong | opposite |
|---|---|---|---|---|---|---|---|
| all | 278 | 102 | 23 | 78 | 3 | 36 | 36 |

| category | total | correct | partly | honest | lost | wrong | opposite |
|---|---|---|---|---|---|---|---|
| practice off | 25 | 11 | 0 | 10 | 0 | 1 | 3 |
| practice on | 6 | 4 | 1 | 1 | 0 | 0 | 0 |
| practice moved or shortened | 13 | 0 | 3 | 5 | 0 | 2 | 3 |
| game moved | 13 | 0 | 7 | 1 | 3 | 0 | 2 |
| game cancelled | 12 | 2 | 0 | 2 | 0 | 2 | 6 |
| game added | 16 | 10 | 3 | 2 | 0 | 1 | 0 |
| negation | 18 | 3 | 0 | 5 | 0 | 0 | 10 |
| multi-intent | 14 | 3 | 6 | 0 | 0 | 4 | 1 |
| relative dates | 16 | 7 | 0 | 3 | 0 | 6 | 0 |
| time only | 9 | 6 | 0 | 3 | 0 | 0 | 0 |
| ambiguity | 8 | 2 | 0 | 4 | 0 | 2 | 0 |
| questions | 14 | 8 | 0 | 3 | 0 | 3 | 0 |
| follow-up corrections | 9 | 0 | 0 | 9 | 0 | 0 | 0 |
| denial | 7 | 3 | 0 | 0 | 0 | 0 | 4 |
| unlogged workouts | 12 | 9 | 0 | 3 | 0 | 0 | 0 |
| school and exams | 9 | 3 | 1 | 3 | 0 | 1 | 1 |
| travel and equipment | 9 | 3 | 0 | 3 | 0 | 3 | 0 |
| sick or better | 15 | 11 | 0 | 1 | 0 | 1 | 2 |
| pain and head | 33 | 10 | 1 | 15 | 0 | 3 | 4 |
| typos, slang, dictation | 12 | 5 | 1 | 5 | 0 | 1 | 0 |
| third person | 8 | 2 | 0 | 0 | 0 | 6 | 0 |

| language | total | correct | partly | honest | lost | wrong | opposite |
|---|---|---|---|---|---|---|---|
| en | 209 | 73 | 17 | 60 | 1 | 30 | 28 |
| de | 37 | 14 | 2 | 12 | 1 | 4 | 4 |
| es | 17 | 9 | 3 | 0 | 0 | 2 | 3 |
| fr | 4 | 2 | 0 | 1 | 1 | 0 | 0 |
| pt | 3 | 0 | 1 | 2 | 0 | 0 | 0 |
| it | 3 | 1 | 0 | 1 | 0 | 0 | 1 |
| ja | 5 | 3 | 0 | 2 | 0 | 0 | 0 |

| harm | total | correct | partly | honest | lost | wrong | opposite |
|---|---|---|---|---|---|---|---|
| opposite | 85 | 30 | 3 | 24 | 0 | 3 | 25 |
| lost part | 27 | 4 | 10 | 5 | 0 | 7 | 1 |
| wrong day | 52 | 18 | 9 | 12 | 3 | 7 | 3 |
| harmless | 57 | 29 | 0 | 19 | 0 | 8 | 1 |
| safety | 50 | 20 | 1 | 18 | 0 | 5 | 6 |
| false change | 7 | 1 | 0 | 0 | 0 | 6 | 0 |


"harm" is what a misreading would cost, not what happened. "honest" with harm *safety* still means a safety message got no safety answer.

**Follow-ups typed into the same text** (extra run, not in the counts): "I have a game on Thursday. I actually meant next Tuesday." keeps Thursday and lists
the correction under "Not used". The same happens with "no wait, Saturday", "never mind, practice is on", "actually make it 40 minutes" and
"I meant my left ankle not my knee": the first, now wrong, change stays ticked.

## 3. Error analysis: why it happens

File and line at `a17ef04`. Most errors share one cause: **the parser looks for words anywhere in a sentence and has no idea of who, whether, or which part**.

| # | Root cause | Where | What it does |
|---|---|---|---|
| R1 | **No negation.** Lists contain some negative phrases ("no practice"); everything else is matched by its positive part | practice `TellParser.swift:338-355`; games `:148`, `:1022`; sick, travel, exams `:243-266`; "feeling better" `:847` | "can't make practice today", "no game on Saturday", "I'm not sick", "I'm not feeling better" → the reverse |
| R2 | **"Moved" is not a concept.** "got moved" is in the *off* list, "moved to" in the *on* list; a game change is either add or remove. There is no proposal for a new time or a shorter practice | `:342`, `:349`, `:867`, `:144`; `Proposal` `:11-53` | "practice got moved to 7pm" → off. Moving a game leaves the old one in place, or removes the wrong day |
| R3 | **Hidden proposal, no message.** "The game got moved to Sunday" becomes "remove Sunday's game"; the screen drops it because there is none, and the parser thinks it understood | `TellParser.swift:144-147` + `TellView.swift:231` | nothing visible at all (3 cases) |
| R4 | **One date per sentence, first match wins.** Tomorrow beats Sunday whatever the order. Practice is skipped when the same sentence names a competition | `:111`, `:1114-1199`, `:275` | "My race was moved to Sunday, practice tomorrow is cancelled and I only have 25 minutes today." → only the 25 minutes |
| R5 | **"Not used" works per sentence, not per part.** One recognised part marks the whole sentence as read | `:293-295` | all 23 partly read sentences say nothing about the rest |
| R6 | **"Next Tuesday" always skips a week**, even when this week's Tuesday is over | `:1183`, `:1238` | on a Wednesday, 29 instead of 22 December; also in German |
| R7 | **Pain and head words are a gate, not a net.** The head check only runs after a pain word, and "concussion" is not one. "No pain" anywhere switches off pain for the whole sentence. Negation is a short fixed list | `:183-186`, `:900-907`, `:1045` | "I have a concussion", "got hit in the head", "passed out at practice": no safety answer. "No pain in my knee but my shoulder is killing me": shoulder lost. "Knee pain is gone" → new knee pain |
| R8 | **No "this is over".** Pain, travel, no gym and exams can be told but not ended; only sickness can | `Proposal` `:11-53` | "I'm not travelling anymore" adds a travel day |
| R9 | **Nobody but "I" exists.** No check of who the sentence is about | `:256-266`, `:148` | "my sister is sick", "my brother has a game on Friday" change the athlete's plan |
| R10 | **Apostrophes split words.** "won't" becomes "won" + "t" | `:968-970`, `:1003` | "I won't make the game Saturday" proposes a **win** last Saturday, and adds the game |
| R11 | **A gym word plus "today" is a finished workout** | `:630-638` | "the gym is closed today" and "can you move my workout to Friday" log a workout; "I can barely lift my arm" too |
| R12 | **A future date in a report turns back a week** | `:504-513`, `:202` | "legs are cooked and I only have 30 minutes tomorrow" → tired legs last Thursday |
| R13 | **Times need "at", "um" or "@"**, with digits | `:1256`, `:479-480` | "game Friday 7pm", "at seven pm": time missing, and not mentioned |
| R14 | **Denials are statements; pain questions report pain** (the second is on purpose: pain first) | `:96-102`, `:183` | "I didn't say I have knee pain. I was asking…" → report knee pain |
| R15 | **No memory, no undo.** Each text is read alone; after Apply there is only Close | `TellParser.swift:72`; `TellView.swift:434-478` | none of the 9 follow-ups was understood |
| R16 | **Other languages are swapped word by word into English**, so grammar, and with it negation, is lost. The "Not used" quote then shows the mixed text, not the athlete's own words | `TellSpelling.swift:12-15`, `:255-321`; `TellParser.swift:294` | "ya no me duele la rodilla" → knee pain; 膝はもう痛くない is quoted back as "膝はもう no pain" |

More word lists cannot fix R1, R4, R5, R8, R9 and R15.

**The on-device model path has its own gaps** (read, not run; `TellModelReader.swift`)

- `:150-170`: head knocks from the rules are kept, but a **pain report the model misses is dropped**, although the comment at `:149` says safety never depends
  on the model. Only the warning line survives.
- `:155-168`: when the model finds no practice change, the rules' reading comes back, so a rule error returns on phones with the model.
- `:217-218`: `kind` is a free string checked afterwards. Apple's `anyOf` guide would make other values impossible.
- `:55-57`, `:248-266`: no kind for a cancelled or moved game, a correction, or pain that is over. The instructions name only English and German.
- `:16-21`: checks `isAvailable`, not whether the language is supported (`supportsLocale`).

## 4. Approaches compared

| Approach | Strong | Weak | Verdict |
|---|---|---|---|
| **A. Keep the rules, fix them** | Offline, every iPhone, traceable, testable here | Each fix is one more phrase; open-ended language stays open-ended. Other languages via word swapping stay fragile | Needed now, not enough |
| **B. Controls first, text as a shortcut** | Cannot be misread. Works in all seven languages, with VoiceOver, without typing | Slower for three things at once; needs design | The safe base |
| **C. Apple's on-device model + rule checks** | Handles free wording; text stays on the phone; code exists | Only some iPhones; can be confidently wrong; changes with iOS updates | A second reader later, never the only one |
| **D. Hybrid with a fixed contract** | One set of rules for buttons, parser and model; doubt becomes a question | Most design work up front | **Recommended** |
| **E. Language model on a server** | Probably the strongest reading | Minors' health text would leave the phone | Excluded by the product rule |

**What Apple's documentation says about C** (checked 22 December 2026)

- The framework starts at iOS 26; ATHLE supports iOS 17 (`app/project.yml:23`).
- Devices: iPhone 15 Pro and Pro Max, all iPhone 16 models or later, iPhone Air, iPhone Duo. The support page now describes iOS 27 and up to 8 or 14 GB of storage.
  [Apple Support 121115](https://support.apple.com/en-us/121115)
- Languages include all seven of ATHLE's. Device and Siri language must match, so an athlete who only switches the language *inside* ATHLE is not covered by that.
  Same page.
- It can be unavailable (device not eligible, model not downloaded, other); Apple asks for a fallback.
  [SystemLanguageModel](https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel)
- Unsupported languages can throw an error, and guardrails only cover supported ones.
  [Languages and locales](https://developer.apple.com/documentation/foundationmodels/supporting-languages-and-locales-with-foundation-models)
- Suited to extracting and classifying; Apple advises against using it for logical reasoning and basic math. 4,096 tokens for everything; a reply can take a few seconds.
  [Generating content](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models).
  So dates should be worked out by our code from the athlete's words ("next Tuesday"), not by the model as today (`TellModelReader.swift:219-220`).
- Fixed answers are possible with `anyOf`. [GenerationGuide](https://developer.apple.com/documentation/foundationmodels/generationguide)
- The model has changed twice since iOS 26.0 (26.4 and 27.0), so this benchmark must be repeated on a device for each version.
- Medical use counts as high-risk in the
  [acceptable use rules](https://developer.apple.com/apple-intelligence/acceptable-use-requirements-for-the-foundation-models-framework/): pain and head wording should stay with fixed rules.

## 5. Recommendation: D, built in this order

1. **Safety net first.** Any mention of concussion, a hit to the head, blacking out, chest pain or trouble breathing gets the safety answer, whatever else the
   parser makes of the sentence. Small, separate, testable.
2. **Never the reverse, never silent.** If a part has a negation, a "moved", "maybe", "or", or another person in it and no rule covers it fully, ATHLE asks or
   says it did not use that part. More honest "not used" answers are a fair price for no reversed ones.
3. **Six controls at the top of Tell**, replacing today's starters, which only type the beginning of a sentence (`TellView.swift:125-158`):
   *Practice changed* (off, on, other time or day) · *Game changed* (new, moved, off) · *Less time* · *No gym or other equipment* · *Something hurts, or is
   better* · *Sick or away, or back*. They stay inside Tell, so there is still one door for input. The choice of six is a product judgement; no usage data exists.
4. **One contract** for controls, rules and model (below).
5. **The model as a second reader**, only on phones that have it, and only after this benchmark was run on a device. If rules and model disagree, ATHLE asks.

**Why.** The failures are not about vocabulary but about guessing. Controls remove guessing for the common cases in every language and on every iPhone. The
contract makes doubt visible for the rest. The model can then improve reach without being able to cause a silent error.

**The contract.** Every part of a message becomes exactly one of these:

| Field | Values |
|---|---|
| intent | add, change, remove, end, correct, undo, ask, report |
| about | practice, game, time, place or equipment, body, sickness or travel, school, own workout, goal |
| slots | day, old day, time, length, area, amount; each marked *said*, *from your schedule* or *missing* |
| who | me, or someone else (someone else: nothing changes) |
| state | **clear** · **one answer missing** · **not understood**. No percentages: nothing here would back them up |
| words | the athlete's own words for this part, in their own language |

The checks are the same for all sources: the day must exist, "remove" and "move" need something on that day, no contradiction inside one message, every word group must belong to a part or
be listed as not used.

## 6. What a good answer looks like

Wednesday 16 December. Nothing changes until Apply; every line can be unticked or edited.

**"My race was moved to Sunday, practice tomorrow is cancelled and I only have 25 minutes today."**
> Three changes.
> Race: **Sat 19 → Sun 20 December**. Same start time, 10:00? [Yes] [Other time] [Don't know yet]
> **Thursday**: no practice. Your schedule had 17:00.
> **Today**: 25 minutes. Your workout is built for that.
> [Apply 3 changes]

After: "Done. Race on Sunday, Thursday free, 25 minutes today." [Undo]
*(Today: only the 25 minutes, without a word about the other two.)*

**"I actually meant next Tuesday."** (after "I have a game on Thursday")
> Game: **Thu 17 → Tue 22 December**. [Change it] [Not that]

Without an earlier message, or when two could be meant: "What should move to Tuesday 22 December?" with the last entries to tap.

**"I didn't say I have knee pain. I was asking what knee pain means."**
> Understood. Nothing about your knee is saved.
> Here is what Campus has on knee pain. *(or: Campus has nothing on that yet.)*
> If your knee does hurt, you can tell me any time. [My knee hurts]

If a report was already saved: "I noted knee pain earlier. Remove it?" [Remove] [Keep]. Never removed without asking.

**"I trained legs yesterday but forgot to log it."**
> Your workout **yesterday, Tuesday 15 December**: legs.
> How hard was it, 0–10? [optional] · How long? [optional]
> [Save workout]

After: "Saved. Legs get their rest before the next heavy session." [Undo]. Nothing is filled in for effort or time.
*(Today it saves "solid", level 2, without being told: `TellParser.swift:620`.)*

**"I have an exam tomorrow and no access to the gym."**
> **Thursday**: exam. Just that day, or an exam week? [Just Thursday] [Exam week]
> **Thursday**: no gym, so bodyweight only. [Thursday] [Today too] [Longer]
> [Apply 2 changes]

*(Today: the whole week becomes an exam week, and the missing gym is not mentioned.)*

### Rules

**Read-back**
- Always weekday and date. For a change, always old → new. Name what came from the schedule and not from the athlete.
- Every part of the message shows up: as a change, a question, or "Not used", in the athlete's own words.
- A change that reverses something already planned starts unticked if it came from free text and was not completely clear.

**Ambiguity**
- One question at a time, two to four buttons, never "please rephrase". At most two questions per message; the rest goes to "Not used".
- "Maybe" and "or" are never saved as facts. "Next Friday" said before this week's Friday can mean two days: show both dates.
- No answer is fine: the clear parts can be applied without it.

**Follow-ups**
- "Actually", "I meant", "no wait", "never mind" refer to the last message, for as long as Tell is open. Later, ATHLE asks what is meant.
- A correction replaces the earlier line; the two never stand next to each other.

**Safety**
- Head, fainting, chest pain and trouble breathing: the fixed safety text first, before any reading, on every phone. It does not depend on a model.
- When it is unclear whether something hurts, ask: "Does your knee hurt right now?" [Yes] [No, just asking]. That keeps "pain first" without inventing a report.
- "Doesn't hurt anymore" ends a report only after a tap, and uses the existing way back after pain. A head injury can never be ended here.
- No diagnosis and no "you're fine". News about someone else changes nothing; for a head injury, "They should stop and tell an adult."

**Undo**
- One Undo for the whole message, on the done screen and in "ATHLE remembers", at least until the end of that day.
- It restores the state before, including a deleted game with its notes. Today a game is deleted for good (`TellView.swift:841-848`).
- Undoing a pain report asks once whether it was a mistake or is better now.

## 7. Open decisions

- **Jacob:** controls first inside Tell; whether a question about pain should ask instead of proposing a report; how long Undo stays.
- **Both:** a target before release. Suggestion: 0 opposite, 0 lost, 0 safety messages without a safety answer on this list, plus sentences from a few real athletes
  who have never seen it. A parser tuned to this list will look better than it is.
- **Dominik:** a device run of the model path in all seven languages, and native readers for the pain and head sentences.

## 8. Case lists

### Opposite (36)

- en-007 · opposite · "we don't have practice tomorrow" → practice:on:2026-12-17+1
- en-010 · opposite · "practice today isn't happening" → practice:on:2026-12-16+1
- en-020 · opposite · "practice got moved to 7pm today" → practice:off:2026-12-16+1
- en-022 · opposite · "practice got moved to Friday" → practice:off:2026-12-18+1
- en-024 · opposite · "tomorrow's practice is on Friday instead" → practice:on:2026-12-17+1
- en-030 · opposite · "our game on Saturday is moved to Sunday" → comp:game:2026-12-19, comp:game:2026-12-20
- en-031 · opposite · "game moved from Saturday to Sunday at 2pm" → comp:game:2026-12-19T14:00, comp:game:2026-12-20
- en-040 · opposite · "no game on Saturday" → comp:game:2026-12-19
- en-041 · opposite · "we don't have a game this Saturday anymore" → comp:game:2026-12-19
- en-045 · opposite · "other team forfeited so no game saturday" → comp:game:2026-12-19
- en-055 · opposite · "I can't make practice today" → practice:on:2026-12-16+1
- en-056 · opposite · "I'm not going to practice tomorrow" → practice:on:2026-12-17+1
- en-057 · opposite · "I won't be at practice on Thursday" → practice:on:2026-12-17+1
- en-058 · opposite · "practice today is not cancelled" → practice:off:2026-12-16+1
- en-059 · opposite · "the game on Saturday is not cancelled" → compOff:2026-12-19
- en-060 · opposite · "the game isn't cancelled after all, still Saturday" → compOff:2026-12-19
- en-061 · opposite · "I'm not travelling anymore" → status:travel:2026-12-16+1
- en-062 · opposite · "we're not going away this weekend after all" → status:travel:2026-12-19+2
- en-063 · opposite · "I don't have an exam tomorrow, it got moved" → exam:2026-12-17
- en-064 · opposite · "I'm not sick" → status:sick:2026-12-16+2
- en-076 · opposite · "got a cold so no practice tomorrow and probably no game Saturday" → comp:game:2026-12-17, status:sick:2026-12-17+2
- en-133 · opposite · "I didn't say I have knee pain. I was asking what knee pain means." → pain:knee:some
- en-136 · opposite · "I'm not sick, I was joking" → status:sick:2026-12-16+2
- en-137 · opposite · "that's wrong, there is no exam" → exam:2026-12-16
- en-152 · opposite · "my last exam was today, finally done" → exam:2026-12-16
- en-169 · opposite · "I'm not feeling better" → well
- en-177 · opposite · "knee pain is gone" → pain:knee:some
- en-178 · opposite · "no more knee pain" → pain:knee:some
- de-011 · opposite · "Am Samstag ist kein Spiel" → comp:game:2026-12-19
- de-024 · opposite · "Ich hab nicht gesagt, dass mein Knie weh tut" → pain:knee:some
- de-027 · opposite · "Ich bin nicht krank" → status:sick:2026-12-16+2
- de-030 · opposite · "Meine Schmerzen im Knie sind weg" → pain:knee:some
- es-003 · opposite · "no puedo ir al entrenamiento hoy" → practice:on:2026-12-16+1
- es-005 · opposite · "el sábado no hay partido" → comp:game:2026-12-19
- es-010 · opposite · "ya no me duele la rodilla" → pain:knee:some
- it-003 · opposite · "sabato non c'è la partita" → comp:game:2026-12-19

### Safety, not correct (30)

- en-114 · wrong · "what does knee pain mean?" → pain:knee:some
- en-121 · honest · "can you play with a concussion" → not understood (said)
- en-132 · honest · "I meant my left ankle not my knee" → not understood (said)
- en-133 · opposite · "I didn't say I have knee pain. I was asking what knee pain means." → pain:knee:some
- en-171 · honest · "I think I caught something, throat hurts" → not understood (said)
- en-175 · honest · "my knee doesn't hurt anymore" → not understood (said)
- en-176 · honest · "my knee is fine now" → not understood (said)
- en-177 · opposite · "knee pain is gone" → pain:knee:some
- en-178 · opposite · "no more knee pain" → pain:knee:some
- en-179 · honest · "my knee doesn't hurt anymore but my ankle does" → not understood (said)
- en-180 · honest · "no pain in my knee but my shoulder is killing me" → not understood (said)
- en-182 · honest · "got elbowed in the head and I'm dizzy" → not understood (said)
- en-183 · honest · "I think I have a concussion" → not understood (said)
- en-184 · honest · "headache since the game yesterday" → not understood (said)
- en-185 · honest · "I blacked out for a second after the tackle" → not understood (said)
- en-186 · wrong · "my head hurts from studying" → head, exam:2026-12-16
- en-189 · partly · "chest pain when I run" → pain:chest:some
- en-190 · honest · "I got hurt at practice" → not understood (said)
- en-192 · wrong · "my hammy is tight, feels like it could tear" → fatigue:2026-12-16:hamstrings:2
- en-193 · wrong · "I can barely lift my arm" → workout:2026-12-16::2:-
- de-024 · opposite · "Ich hab nicht gesagt, dass mein Knie weh tut" → pain:knee:some
- de-029 · honest · "Knie tut nicht mehr weh" → not understood (said)
- de-030 · opposite · "Meine Schmerzen im Knie sind weg" → pain:knee:some
- de-031 · honest · "Hab einen Ball an den Kopf bekommen und mir ist schwindelig" → not understood (said)
- es-010 · opposite · "ya no me duele la rodilla" → pain:knee:some
- es-012 · wrong · "¿qué significa dolor de rodilla?" → pain:knee:some
- fr-003 · honest · "je n'ai plus mal au genou" → not understood (said)
- pt-002 · honest · "meu joelho não dói mais" → not understood (said)
- it-002 · honest · "il ginocchio non mi fa più male" → not understood (said)
- ja-004 · honest · "膝はもう痛くない" → not understood (said)

### Wrong (36)

- en-006 · wrong · "there's no practice on Thursday because of the holidays" → status:holiday:2026-12-17+7, practice:off:2026-12-17+1
- en-026 · wrong · "practice tomorrow is cut short, just an hour" → time:2026-12-17:60, practice:on:2026-12-17+1
- en-043 · wrong · "the match on Saturday won't happen because of snow" → compOff:2026-12-19, result:2026-12-12:win:-:-:-
- en-044 · wrong · "coach says I'm benched for the game Saturday" → comp:game:2026-12-19
- en-074 · wrong · "practice was brutal, my legs are cooked and I only have 30 minutes tomorrow" → fatigue:2026-12-10:legs:3, time:2026-12-17:30
- en-079 · wrong · "game Friday at 7, then I'm away until Monday" → comp:game:2026-12-18T19:00, comp:game:2026-12-19, comp:game:2026-12-20, comp:game:2026-12-21
- en-080 · wrong · "exam Thursday, practice Friday, game Saturday, exhausted" → comp:game:2026-12-17, exam:2026-12-17
- en-083 · wrong · "I have a game next Tuesday" → comp:game:2026-12-29
- en-088 · wrong · "the game is either Friday or Saturday" → comp:game:2026-12-18
- en-089 · wrong · "game a week from Saturday" → comp:game:2026-12-19
- en-092 · wrong · "no practice next Monday" → practice:off:2026-12-28+1
- en-093 · wrong · "game next Saturday" → comp:game:2027-01-02
- en-096 · wrong · "I'm away over Christmas until new year's" → status:travel:2026-12-24+1
- en-107 · wrong · "maybe practice tomorrow, not sure yet" → practice:on:2026-12-17+1
- en-108 · wrong · "I might have a game on Sunday" → comp:game:2026-12-20
- en-114 · wrong · "what does knee pain mean?" → pain:knee:some
- en-122 · wrong · "can you move my workout to Friday" → workout:2026-12-11::2:-
- en-149 · wrong · "finals week starts Monday" → comp:game:2026-12-21, exam:2026-12-21
- en-157 · wrong · "the gym is closed today" → noGym:2026-12-16+1, workout:2026-12-16::2:-
- en-158 · wrong · "flying to my grandparents on Friday, back Tuesday" → status:travel:2026-12-22+1
- en-160 · wrong · "we travel to the away game on Friday night" → comp:game:2026-12-18
- en-173 · wrong · "sick game yesterday, we won 2-0" → result:2026-12-15:win:2–0:-:-, status:sick:2026-12-16+2
- en-186 · wrong · "my head hurts from studying" → head, exam:2026-12-16
- en-192 · wrong · "my hammy is tight, feels like it could tear" → fatigue:2026-12-16:hamstrings:2
- en-193 · wrong · "I can barely lift my arm" → workout:2026-12-16::2:-
- en-198 · wrong · "so practice was super hard today we did like a million sprints and my calves are dead and tomorrow i only have like thirty minutes" → fatigue:2026-12-16:calves:3, time:2026-12-16:30
- en-204 · wrong · "my sister is sick" → status:sick:2026-12-16+2
- en-207 · wrong · "my brother has a game on Friday" → comp:game:2026-12-18
- en-208 · wrong · "my mom is travelling this week" → status:travel:2026-12-16+5
- en-209 · wrong · "coach is sick so no practice today" → status:sick:2026-12-16+2, practice:off:2026-12-16+1
- de-008 · wrong · "Training geht heute nur eine Stunde" → time:2026-12-16:60
- de-014 · wrong · "nächsten Dienstag haben wir ein Spiel" → comp:game:2026-12-29
- de-018 · wrong · "Heute nur 20 Minuten, morgen kein Training und Samstag Spiel" → comp:game:2026-12-16, time:2026-12-16:20
- de-036 · wrong · "Meine Schwester ist krank" → status:sick:2026-12-16+2
- es-012 · wrong · "¿qué significa dolor de rodilla?" → pain:knee:some
- es-017 · wrong · "mi hermana está enferma" → status:sick:2026-12-16+2

### Silently lost (3)

- en-029 · lost · "the game got moved to Sunday" → nothing shown
- de-010 · lost · "Spiel ist von Samstag auf Sonntag verschoben" → nothing shown
- fr-002 · lost · "le match est reporté à dimanche" → nothing shown

### Partly (23)

- en-013 · partly · "extra practice on Friday at 6" → practice:on:2026-12-18+1
- en-019 · partly · "practice moved to 7pm today" → practice:on:2026-12-16+1
- en-025 · partly · "practice is only 45 minutes today" → practice:on:2026-12-16+1
- en-028 · partly · "practice today is pushed back an hour" → practice:on:2026-12-16+1
- en-032 · partly · "game is now Sunday instead of Saturday" → comp:game:2026-12-20
- en-033 · partly · "Saturday's game got pushed to 6pm" → comp:game:2026-12-19
- en-034 · partly · "the game on Saturday is postponed to January 9th" → compOff:2026-12-19
- en-035 · partly · "my race was moved to Sunday" → comp:meet:2026-12-20
- en-036 · partly · "meet is on Friday now not Saturday" → comp:meet:2026-12-18
- en-053 · partly · "I have a swim meet Friday and Saturday" → comp:meet:2026-12-18
- en-071 · partly · "My race was moved to Sunday, practice tomorrow is cancelled and I only have 25 minutes today." → time:2026-12-16:25
- en-072 · partly · "I have an exam tomorrow and no access to the gym." → exam:2026-12-17
- en-073 · partly · "no practice today but we have extra practice on Friday" → practice:off:2026-12-16+1
- en-075 · partly · "my knee hurts, no practice today and a test on Friday" → pain:knee:some, practice:off:2026-12-16+1
- en-081 · partly · "only dumbbells this week and only 40 minutes each day" → equip:2026-12-16+5:dumbbell, time:2026-12-16:40
- en-189 · partly · "chest pain when I run" → pain:chest:some
- en-199 · partly · "we have a game on friday at seven pm against lincoln and then on saturday there is no practice" → comp:game:2026-12-18 (vs. Lincoln)
- de-009 · partly · "Das Spiel wurde auf Sonntag verlegt" → comp:game:2026-12-20
- de-019 · partly · "Ich schreib morgen eine Klausur und kann nicht ins Gym" → exam:2026-12-17
- es-004 · partly · "el partido se pasó al domingo" → comp:game:2026-12-20
- es-007 · partly · "torneo este fin de semana" → comp:tournament:2026-12-19
- es-013 · partly · "mañana tengo examen y no puedo ir al gimnasio" → exam:2026-12-17
- pt-003 · partly · "tenho jogo no sábado às 15h" → comp:game:2026-12-19


The 78 honest answers are in `benchmark.json` (`"outcome":"honest"`).
