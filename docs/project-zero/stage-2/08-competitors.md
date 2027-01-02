# Stage 2 · 08 — How other products explain, adapt and admit doubt

Date of research: 2026-12-22. Desk research only: no app was installed, so nothing here describes how a screen feels in use.

**How to read the labels**

- **[O]** official help, manual, developer or legal page, opened and read through an automated page reader.
- **[O-x]** official page, but only the search-engine extract was read (page blocked, empty, or not opened). Weaker: check the live page before relying on exact wording.
- **[S]** App Store listing. **[3]** third party (review, forum). **[I]** our inference.
- "Not documented" means we did not find it in the pages read, not that the product lacks it.

**Pages that could not be read directly.** whoop.com (HTTP 403), support.whoop.com (empty shell or 401), help.fitbod.me (403), help.hevyapp.com (403), support.trainheroic.com (403), support.garmin.com (403), and Garmin's technology pages (navigation only). For these we used search extracts. developer.whoop.com, Garmin web manuals, Apple, Oura, Bevel, Athlytic, Runna and Google pages were read directly.

---

## 1. Findings that matter most for ATHLE

1. **Apple now has a daily 0–10 Readiness score for ages 13 and older** (Series 12 and Ultra 4). It names the factors driving the score. A generic "how ready am I" number is becoming a platform feature, so it is a poor place for ATHLE to be special. [O] [S1, S2] The conclusion is [I].
2. **Several adaptive products exclude teens.** Runna is 18+ and says its plans are "not tailored to individuals who are still growing and developing". Fitbod's terms, Oura and Google's coach are also 18+. [O / O-x] [S20, S14, S9, S31] This is an opening for ATHLE and also a warning: ATHLE has to justify what these makers chose not to attempt. [I]
3. **Team sport is the blind spot.** Runna says logged football does not affect the plan. Fitbod says basketball and similar sports are not read by its recovery model. Garmin's Training Status wants outdoor running or cycling with a fitness estimate. [O / O-x] [S21, S13, S11]
4. **No product read documents a complete public "before → now → because" for a changed plan, tied to a team schedule.** Runna's holiday tool (a summary before you confirm) and Oura/Apple's named factors are the closest pieces. [I]
5. **Correction is usually limited to inputs.** Fitbod is the clear exception: the athlete can overwrite a muscle's recovery level. WHOOP lets members edit what its coach remembers. [O-x] [S12, S6]
6. **Even Oura has just stopped counting yesterday's activity directly in Readiness**, giving the reason that a hard workout doesn't automatically mean you're less recovered. [O; reason O-x] [S7, S10]

---

## 2. Product by product

### WHOOP

- **Shows:** Recovery 0–100 % in three colours, calculated on waking; day Strain 0–21, updated through the day. [O] [S3]
- **Computed (maker):** new members are first compared with default values by age, gender and fitness level, later with their own baseline; HRV is compared with a 30-day baseline. [O-x] [S4]
- **Muscular load:** volume (including the body mass moved) × intensity (closeness to a maximum, and movement speed). If nothing is logged, muscular strain is *estimated* from activity type and duration, based on other members' sessions. The exact formula is not published. WHOOP says Strain does not directly measure muscle damage or soreness. [O-x] [S5]
- **Time before it speaks:** first scores greyed for about 4 days or 4 recoveries; about 30 days for a full baseline. [O-x] [S4]
- **Missing data:** the developer interface separates *scored*, *pending* and *unscorable* ("not enough user metric data"). [O] [S3b] Support says no Recovery is given below 85 % of the night's data. [O-x] [S4b]
- **Journal links:** a behaviour needs at least 5 "yes" and 5 "no" entries within 90 days; described as associated with Recovery, not proven cause. An older support page gives a different threshold (10 entries in 30 days). Only days with a Recovery count. [O-x] [S6b]
- **Can be corrected:** sleep times, activities, weekly targets, and the coach's memory (view, add, edit, delete, switch off). A past illness is kept as context but not used for later coaching. [O-x] [S4b, S6] We found no way to say "this Recovery is wrong". [I]
- **Changes the plan?** It informs targets; members can edit weekly targets. [O-x] [S6]
- **Age:** 13+, with parental consent where the person is a minor. Healthspan (an "age" of the body) and Advanced Labs are 18+. [O-x] [S6c]
- **Questionable for a 15-year-old team athlete:** an adult-feeling body number each morning, a starting comparison with population values, and a red state that says little about whether today's practice is optional. A 5 + 5 rule is also a low bar: with many behaviours tracked, some links will look real by chance. [I]

### Oura

- **Shows:** Readiness 0–100 (Optimal, Good, Fair, Pay Attention). Since the December 2026 update the contributors sit in three groups: recovery, sleep, body balance. Previous Day Activity, Activity Balance and Sleep Balance were removed. [O] [S7, S7b]
- **Computed (maker):** mostly against the wearer's own average ("long-term" = two months), but restorative sleep is compared with typical amounts for age. Weights are not published on the pages read. [O] [S7]
- **Time / missing data:** up to two weeks to learn averages; some contributors need 14 nights in 90 days. A score still appears on day one from whatever is available. [O] [S7, S7b]
- **Symptom Radar:** no, minor or major signs. Needs 7 of the last 14 nights including last night. Named states for *Calibrating*, *Missing* and *Insufficient* data, with what to do. Says it may warn when you feel fine or stay silent when you feel unwell, that it can disagree with Readiness, and that it does not diagnose. Can be switched off. [O] [S8]
- **Correct / plan:** profile and features can be edited; nothing found for contesting a score; there is no training plan to change on the pages read. [I]
- **Age:** 18+. [O-x] [S9]
- **Questionable:** a full-looking score on day one from partial inputs. A 15-year-old will not know that today's 82 and next month's 82 rest on different evidence. [I]

### Garmin

- **Shows:** Training Readiness 1–100 with a short message; Training Status (productive, strained, unproductive, detraining…); Body Battery; HRV status. [O / O-x] [S11, S11b, S11c, S11d]
- **Computed (maker):** Readiness uses last night's sleep, recovery time, HRV status, acute load, three nights of sleep history and three days of stress history. [O] [S11b] Body Battery uses heart rate, HRV and movement. [O-x] [S11d]
- **Time:** HRV status about three weeks; Body Battery about 5–7 days, during which it can sit near 5 [O-x] [S11d, S11e]; Training Status about one to two weeks, with a weekly outdoor run or ride. [O] [S11]
- **Missing data:** HRV has an explicit "No status … insufficient data". [O] [S11c] Training Status can be paused by the user. [O-x] [S11f]
- **HRV "Poor"** compares the wearer with a normal range for age, not with themselves. [O] [S11c]
- **Plan:** most adaptive coach plans cannot be rescheduled by the user; a missed workout makes the plan adjust itself. An overview page says you can see why a workout was suggested. [O-x] [S11g]
- **Several events:** one primary and supporting events; only these shape suggestions. [O-x] [S11h]
- **Age:** child accounts exist with a parent as administrator [O-x] [S11i]; forum posts give 13 (US) or 16 (elsewhere) for a normal account. [3] We could not open Garmin's own age article.
- **Questionable:** "Unproductive" or "Detraining" is judged through running or cycling fitness. A volleyball or basketball player in mid-season may be labelled by a measure of a sport they don't do. A placeholder of 5 that looks like a real low value is the clearest calibration mistake we found. [I]

### Apple

- **Readiness (new, watchOS 27):** 0–10, four words, updates through the day. Uses activity (including effort ratings and training load), vitals and sleep. Needs 7 nights; the baseline needs 7 of the last 49. **Ages 13+**, Series 12 and Ultra 4 only. States that it "should not be solely relied on" to decide whether exercise is safe. [O] [S1] Shows which factors drive it. [O] [S2]
- **Vitals:** a personal typical range after 7 nights; a notice only when *several* measures are outside it, with possible reasons (medication, elevation, alcohol, illness). [O] [S1b]
- **Training Load:** last 7 days against the previous 28, in words from "well below" to "well above". [O] [S1c]
- **Effort:** estimated for cardio workouts, editable later on watch or phone. [O] [S1d] An Apple engineer listed walking, running, hiking and cycling as the types estimated (2024; may have changed). [O-x] [S1e]
- **Missing effort:** *Apple's pages do not say what happens to an unrated workout.* Reviewers report that strength needs a manual rating and conclude that an unrated session adds nothing to the load. [3] [S1f] That would mean missing looks the same as rest. [I]
- **Sleep score:** 0–100: duration 50, bedtime consistency 30 (last 13 nights), interruptions 20. [O] [S1g] No age adjustment is mentioned there.
- **Correct / plan:** effort and logged workouts can be edited; no plan changes documented. [O / I]
- **Questionable:** gym work and contact practice are the sessions least likely to have a rating, so the load picture is weakest for this athlete. Bedtime consistency also penalises late away games. [I]

### Bevel

- **Shows:** Recovery 1–100 %, Strain, Target Strain, and Muscle Freshness 1–100 % for each muscle. [O] [S15, S16]
- **Computed (maker):** Recovery from resting heart rate, HRV, breathing, blood oxygen and wrist temperature; baselines are 60-day averages. [O / O-x] [S15]
- **Time / missing:** a status literally called *Calibrating*. A muscle leaves it after being worked on three separate days and **returns to it after six weeks without training**. [O] [S16] Cardio without heart rate gives no Strain; logged strength may still count. [O] [S17]
- **Uncertainty wording:** freshness is an estimate, does not measure soreness, and should not alone be a reason to train more while calibrating. [O-x] [S16]
- **Correct / plan:** the calculation method can be chosen. [O-x] [S17b] Direct correction of freshness was not documented. The listing says plans can be edited with its assistant. [S] [S18]
- **Age:** listing 13+ [S]; terms allow 13–17, but "sensitive health metrics", including cardiovascular data, and purchases are 18+. The terms also say blocking is not guaranteed. [O] [S19]
- **Questionable:** the scores are built mostly from the kind of data its own terms restrict for 13–17-year-olds. "Calibrated" after three days says enough data, not correct. [I]

### Athlytic

- **Shows:** Recovery 0–100 % and a Target Exertion range from Recovery and the chosen goal. [O] [S22, S23]
- **Computed:** HRV and resting heart rate against a rolling 60-day average, HRV slightly heavier. Fixed at the start of the day by default. [O] [S22]
- **Time / missing:** uses past watch data at once; with under 60 days it "keeps refining". No missing-data behaviour documented. [O] [S23]
- **Uncertainty:** says plainly that the score may not match how you feel, and that around 50 % is normal in regular training. [O] [S22]
- **Correct:** settings for which readings count. **Age:** rated 13+. [O-x / S] [S22b, S24]
- **Questionable:** two heart measures set a target for the whole day; soreness, a knock, exams and a compulsory practice are not part of that score. [I]

### Fitbod

- **Shows:** each muscle 0–100 % recovered; tapping one opens its workout and recovery history. [O-x] [S12]
- **Computed (maker):** from logged sets, reps and weight and time since. The formula is not published, and help pages give both "six" and "up to seven" days to full recovery. [O-x] [S12, S13]
- **Missing data:** activities outside the supported list (basketball, yoga, HIIT and others are named) are not read. Fitbod advises adjusting recovery by hand before generating the next workout. [O-x] [S13]
- **Correct:** **yes**, the recovery level of a muscle can be edited; exercises can be swapped and reps-in-reserve reported. It calls the number a model, not a measurement. [O-x] [S12, S13]
- **Changes the plan?** Yes, recovery steers muscle choice. [O-x] [S12b]
- **Age:** terms 18+; the privacy policy uses 13 as its children's threshold. [O-x] [S14]
- **Questionable:** unlogged means recovered. After a tournament weekend the legs may look fresh unless the athlete remembers to correct them. The correction is good, but it puts the work on the person least likely to know it is needed. [I]

### Hevy and Strong

- **Hevy:** a body map of what was trained in the last 7 days and sets per muscle per calendar week, not recovery. History on the free plan is limited to three months. [O-x] [S25]
- **Hevy Trainer** asks experience, goal, equipment, schedule and session length. It says it uses an algorithm, not AI. Weight goes up only after the top of the rep range is reached on all prescribed sets, a rule an athlete can check. A swapped exercise prompts "permanent or not?". Some setting changes start a new program and remove progress in the current one. [O-x] [S26]
- **Strong:** logging, records, volume and estimated maximums; no readiness or muscle map on the listing; 4+ rating. [S] [S27] Its terms page has no age rule that we could find. [O] [S28]
- **Uncertainty / missing data / age (Hevy):** not documented in what we read.
- **Questionable:** the log is assumed to be the whole athlete, though practice and games may be most of the week. In return, showing only what was logged is honest: no claim beyond the data. [I]

### TrainHeroic and TeamBuildr

- **TrainHeroic:** five answers (sleep, mood, energy, stress, soreness) averaged to 1–5; the first complete survey of the day counts; questions are fixed; coaches see each element and trends. [O-x] [S29]
- **TeamBuildr:** coaches build their own questionnaire. A 2018 company blog example uses ten 0–5 questions, with a talk to the coach at 25 of 50 or below, or at any 0 or 1. The coach, not the software, changes the session. The cut-off is one author's choice. [O] [S30]
- **Missing data:** not documented.
- **Age:** TeamBuildr 13+ in the US, 16+ in the EU, parental permission for 13–17. TrainHeroic's documents conflict (13 or 16, with parent consent). [O-x] [S30b, S29b]
- **Questionable:** a teen may answer strategically when the person who picks the team reads the answer. An average can also hide one very bad item; TeamBuildr's "any 0 or 1" rule avoids this. ATHLE's private check-in is a real advantage. [I]

### Runna

- **Onboarding:** ability level sets starting mileage; recent results set paces; the runner can then change mileage and longest run. Beginners are asked how long since they last ran and how often they exercise. [O] [S32] More experienced runners get higher targets, not faster build-up. [O-x] [S33]
- **Missed sessions:** more than three missed workouts, or a full week, brings an offer: skip, rearrange, extend, rebuild to the same end date, or continue unchanged with a warning. It cannot be undone. Tone is kind: "Skipping a run isn't a failure of discipline." [O] [S34, S35]
- **Skipping hides the signal:** the user must *not* mark runs as skipped for the offer to appear. [O] [S34]
- **Race moved:** the whole plan rebuilds; some dates are blocked if the taper or plan length fails or a B-race is too close. [O] [S36]
- **Holiday:** 3–21 days, how much to train, a summary of changes before confirming. Deleting it does not necessarily restore the old plan. [O] [S37]
- **Pace changes** are suggested and the runner accepts or not. [O] [S32]
- **Other sports:** football does not affect the plan; the runner is told to swap by effort by hand. [O-x] [S21]
- **Age:** 18+, with the growing-body reason given. [O] [S20]
- **Questionable:** one goal race with a taper. A team athlete has a season of fixtures, and no single race to rebuild towards. [I]

### Others worth learning from

- **TrainerRoad:** fatigue days with the reason in plain terms (recent load or how you rated it); missed work is not stacked onto the next day; the next four weeks are "a live view" of what it currently expects to give you; the athlete can choose an alternative or move a workout. [O] [S38] Fatigue changes can be declined. [O-x] [S39] A/B/C events: full taper for A, taper in the week for B, none for C, and stage races as one multi-day event. [O-x] [S40] *Limit:* A events must be weeks apart; unsuited to a season of weekly games. [I]
- **Volt:** sold to high schools; compares the effort you report with the effort it expected and adjusts the next set; asks nothing about cause. [O-x] [S41] Strength claims on its site are its own figures. *Limit:* one tired answer may move the estimated maximum, though the reason may be last night's game. [I]
- **Google Health Coach:** starts with a conversation that can be skipped; plan changes by talking or by buttons; "Your coach is AI and can make mistakes"; logs can be corrected in a sentence. 18+; children also do not see estimated calories by default. [O] [S31, S31b]
- **JEFIT:** muscle recovery from logs, "There's nothing to enter", no soreness input mentioned. [O] [S42] The opposite of Fitbod's choice, and the wrong one for a team athlete. [I]
- **Humango:** claims automatic adaptation to schedule changes. [S] We found no documentation of chat rescheduling with an explanation, so we draw nothing from it.

---

## 3. Comparison by the athlete's question

| Product | How am I doing? | What changed? | Why this plan? | What is uncertain? | Can I correct it? | What if my schedule changes? |
|---|---|---|---|---|---|---|
| WHOOP | Daily % and strain | Trends; habit links | Targets, not a full plan | Greyed calibration; "unscorable" | Sleep, activities, targets, coach memory; not the score | Targets editable; team calendar not documented |
| Oura | Daily score | Contributors, trends | No plan | Best wording on limits (Symptom Radar) | Profile, switch-off | Not applicable |
| Garmin | Score, status, battery | Status word | Some reasons for suggestions | "No status"; but a placeholder low battery | Pause status | Most adaptive plans re-plan alone; primary and supporting events |
| Apple | 0–10, typical ranges | Driving factors; several-signs notice | No plan documented | Safety caveat; unrated effort not explained | Effort | Not documented |
| Bevel | %, per muscle | Trends | Daily target | "Calibrating", and returning to it | Calculation settings | Plan editing by assistant (listing) |
| Athlytic | % and target | Trend | Range from Recovery | Score may not match feeling | Which readings count | Not documented |
| Fitbod | % per muscle | History per muscle | Recovery and goals | "A model, not a measurement" | **Yes, directly** | Generated per session; sport must be told by hand |
| Hevy / Strong | What you logged | Records, sets | Hevy: a checkable rule | Little claimed | Edit the log | Hevy: settings, sometimes a new program |
| TrainHeroic / TeamBuildr | Coach reads answers | Trends | The coach explains | Left to the coach | Answer again / talk | The coach decides |
| Runna | Progress to a race | Summary for a holiday | General articles | Injury warning if you carry on | Start values, pace offers | **Strongest documented set**, one-goal logic, partly irreversible |
| TrainerRoad | Fatigue colour | Live calendar | Load or your rating | "Currently expects" | Alternatives, decline | A/B/C and multi-day events |

Cells summarise section 2 and carry its labels; "not documented" cells are limits of our reading.

---

## 4. Patterns worth learning (principles only)

ATHLE must not copy names, colours, scales, screens or wording from these products.

1. **Give missing data its own state.** Never let "unknown" look like a low value, a zero or "recovered". Separate *still learning*, *nothing recorded today* and *recorded but not good enough*, each with the one action that helps. (From Oura, WHOOP's interface; the counter-example is Garmin's battery.)
2. **Let knowledge expire.** A muscle or habit not seen for weeks goes back to "still learning". (Bevel.) Applies to ATHLE's leg recovery, usual sleep and "best games" lines after an injury or off-season.
3. **Let the athlete overrule the model, and remember why.** A one-tap "legs feel worse than this" should win today. For safety, ATHLE can follow its own rule: corrections towards rest apply at once; corrections towards more training never lift a pain, illness or head-injury limit. (Extends Fitbod; the asymmetry is our judgement.)
4. **Ask for the missing session rather than assuming rest.** If a game or practice was scheduled and nothing was logged, say "Saturday's game isn't counted yet" beside the number it affects.
5. **Show the consequence before confirming a schedule change, and keep undo.** Runna previews but cannot always reverse. ATHLE's Edit week already has undo; keep it for spoken or typed changes too.
6. **Distinguish suggestion from fact in the future.** Days further ahead are "current plan", not promises. (TrainerRoad.)
7. **Don't stack missed work.** Say so in the moment, without guilt.
8. **Name the driver in one line**, and say when two readings disagree and why.
9. **Require contrast for habit links.** Both "with" and "without" days, a time window, and "goes with". ATHLE's extra checks (holds in both halves, minimum gap) are stricter than WHOOP's published threshold; keep them.
10. **Ask experience in facts, not labels.** "How long since you last lifted?", "How often in the last month?", then let the athlete correct the starting point. A self-chosen "intermediate" says little. More experience should raise the starting dose, not the speed of increase. (Runna.)
11. **One very bad answer outranks a good average.** (TeamBuildr's example.)
12. **Rank events and allow multi-day ones**, adapted for teams: *a normal game*, *a big game*, *a tournament*. Not one peak race.

## 5. Patterns to avoid

The patterns are documented in section 2; the reasons are our judgement [I].

| Pattern | Why it is wrong for this athlete |
|---|---|
| A complete-looking score on day one | Hides that it rests on partial or population data. |
| A placeholder that looks like a real low reading | Teaches false worry, or distrust of everything after it. |
| Treating unrated or unlogged work as no work | Under-counts practice, games and gym, which are most of this athlete's load. |
| Comparing a teen with adult or age norms and calling the result "poor" | The label invites worry without an action, and the athlete cannot see who they are being compared with. |
| Moral status words ("unproductive") | Judges a season through one kind of fitness. |
| "Body age", longevity or lab-type features | WHOOP keeps these 18+; no use for a school athlete. |
| A daily target that ignores the timetable | A 15-year-old often can't move practice. Advice must say what *is* in their hands: gym dose, bedtime, telling the coach about pain. |
| Silent re-planning with no reason, or irreversible re-planning | Removes trust and control. |
| Making the athlete avoid "skip" so the software notices | Punishes the honest answer. |
| Percentages to one point for muscle recovery | Suggests measurement. Competitors themselves call it an estimate or a model. |
| Letting a coach see wellbeing answers by default | Encourages performed answers, not true ones. |
| Restricting teen features only in legal text | Bevel's terms admit blocking may fail. ATHLE's age rules need to be real behaviour. |

ATHLE's own Recovery % and 1–4 muscle readiness face the same tests. The research does not show that a finer number helps a teen decide better, and none of the pages read offers evidence for athletes under 18. [I]

## 6. Gaps that suit school, team sport and gym

Each is [I]: we did not find it documented in the products studied. Absence from help pages is not proof that no app does it.

1. **One week for all three loads.** Practice, fixtures and exams as fixed things; the gym as the part that bends. Others mostly make their own plan the centre.
2. **An honest change receipt.** "Thursday was legs, now upper body. Because: match added Friday. Your answer that you were tired did not change this." Include what was *not* used. Tie it to undo and "that's wrong".
3. **Tournament logic.** Several games in two days, uncertain later rounds ("if we win we play Sunday"), then a light restart. Event tools we found assume a known date and a taper.
4. **Correct the source, not only the number.** "That was practice, not a workout." "I played 10 minutes, not 60." Show what the correction changed. Minutes actually played may be the most useful missing fact in team sport.
5. **Say what is known, by source.** *You told me · your watch measured · I estimated · I don't know.* No product read shows these side by side.
6. **A past body map with gaps visible.** Any earlier week, showing logged gym, practice and games separately, with "nothing recorded" distinct from "rested". Fitbod documents history per muscle and Hevy calendar weeks; neither documents team sport or gaps.
7. **Schedule changes in a sentence, applied as a preview.** "Tournament moved to next weekend and I've got finals" → shown as separate facts, each confirmable, with the new week. Google's coach accepts plan changes in words but is 18+. ATHLE's Tell already goes this way.
8. **Teen-first, not adult-minus-features.** Private from coach and parents by default, no calories or body age, real pain path, and permission to disagree with the app or bring a question to a coach, trainer or parent.

## 7. What this suggests testing in ATHLE

- Can five athletes explain, after a changed day, *what* changed, *why*, and how to undo it, without help?
- Log a tournament with no effort answers. Does any screen imply "rested" or "ready"?
- Remove watch data for a week. Does every number say so, or does one quietly keep its old value?
- Let testers correct a wrong reading. Do they find it, and does the plan visibly respond?
- Show Recovery as a word with reasons versus a percentage. Compare understanding and worry, not preference alone.

## 8. Limits of this research

- WHOOP, Fitbod, Hevy, TrainHeroic, Garmin support: extracts only. Threshold numbers from these need a human check in the live page or app.
- Help pages lag behind apps; some extracts are years old. Oura's changed this month.
- Makers describe their own products. No accuracy or benefit claim was verified, and none is repeated as fact.
- Not established: Garmin's official minimum age, Hevy's, Volt's, TrainerRoad's; what Apple does with unrated effort; how any score is weighted; whether any product handles tournaments well in practice.

---

## 9. Sources

Read 2026-12-22. **(read)** = page opened. **(extract)** = search extract only.

**Apple**
- S1 Readiness app — https://support.apple.com/en-euro/guide/watch/flx4gnzby346/watchos (read)
- S2 September 2026 announcement — https://www.apple.com/newsroom/2026/09/apple-advances-health-and-fitness-capabilities-using-apple-intelligence/ (read)
- S1b Vitals — https://support.apple.com/en-us/120142 (read)
- S1c Training load — https://support.apple.com/guide/watch/track-your-training-load-apde4c07a6cf/watchos (read)
- S1d Rate your effort — https://support.apple.com/guide/watch/start-a-workout-apdd16e8761a/watchos (read)
- S1e Developer forum, Apple engineer reply — https://developer.apple.com/forums/thread/772319, https://developer.apple.com/forums/thread/764884 (extract; which thread holds the list was not confirmed)
- S1f Third party — https://dcrainmaker.com/2024/07/apples-training-load-vitals-watchos11.html (read; says load = effort × duration, does not state the unrated case), https://techradar.com/health-fitness/this-new-apple-watch-feature-has-transformed-my-workouts-but-not-in-the-way-i-thought-it-would and https://imore.com/health-fitness/apple-watch/what-is-training-load-on-watchos-11-the-new-feature-coming-to-apple-watch-that-will-change-your-workouts-forever (extract)
- S1g Sleep score — https://support.apple.com/guide/watch/view-your-sleep-score-apded441a669/watchos (read)

**WHOOP**
- S3 Developer overview — https://developer.whoop.com/docs/whoop-101/ (read)
- S3b Recovery data states — https://developer.whoop.com/docs/developing/user-data/recovery/ (read)
- S4 Recovery; first 30 days — https://support.whoop.com/s/article/WHOOP-Recovery?language=en_US, https://support.whoop.com/hc/en-us/articles/360057137353-What-to-Expect-in-Your-First-30-Days (extract; blocked)
- S4b Sleep detection; athlete FAQ — https://support.whoop.com/s/article/Automatic-and-Manual-Activity-Detection, https://support.whoop.com/hc/en-us/articles/4401940624795-WHOOP-For-Athletes-FAQs (extract)
- S5 Strain; Strength Trainer research — https://support.whoop.com/s/article/WHOOP-Strain, https://www.whoop.com/us/en/thelocker/the-research-and-development-behind-strength-trainer/ (extract)
- S6 Coach memory; Coach — https://www.whoop.com/us/en/thelocker/my-memory-whoop/, https://support.whoop.com/s/article/How-to-Use-the-AI-Powered-WHOOP-Coach (extract)
- S6b Journal — https://www.whoop.com/us/en/thelocker/2026-whats-new/, https://support.whoop.com/s/article/Recovery-Insights?language=en_US, https://support.whoop.com/s/article/WHOOP-Journal-Overview?language=en_US (extract; blocked)
- S6c Age — https://www.whoop.com/us/en/family-membership/, https://www.whoop.com/termsofuse/en-eu/, https://support.whoop.com/s/article/Healthspan-WHOOP-Age-Pace-of-Aging-Guide?language=en_US, https://www.whoop.com/us/en/membership/ (extract; blocked)

**Oura**
- S7 Readiness contributors (updated 2026-12-15) — https://support.ouraring.com/hc/en-us/articles/360057791533-Readiness-Contributors (read)
- S7b Readiness score (updated 2026-12-07) — https://support.ouraring.com/hc/en-us/articles/360025589793-Readiness-Score (read)
- S8 Symptom Radar — https://support.ouraring.com/hc/en-us/articles/35593651188115-Symptom-Radar (read)
- S9 Age — https://ouraring.com/terms-and-conditions, https://support.ouraring.com/hc/en-us/articles/4408961184147-General-FAQs, https://support.ouraring.com/hc/en-us/articles/360025428394 (extract)
- S10 Why activity left Readiness — https://ouraring.com/blog/readiness-score/ (extract)

**Garmin**
- S11 Training Status levels, fēnix 8 manual — https://www8.garmin.com/manuals/webhelp/GUID-EECCAC99-90D6-4AB1-9A3A-EC433D3365E2/EN-US/GUID-6F81BF5B-B49A-4506-95E2-0F4A04D8B319.html (read)
- S11b Training Readiness, Venu 4 manual — https://www8.garmin.com/manuals/webhelp/GUID-2CF5620C-E585-4E0A-9CC3-9565533EEE4D/EN-US/GUID-C21BE0C8-A08E-4DA1-B6C6-2E0E2DDDB372.html (read)
- S11c HRV status, Forerunner 955 manual — https://www8.garmin.com/manuals/webhelp/GUID-9D99A9D4-467A-4F1A-A0EA-023184FEA3DD/EN-US/GUID-9282196F-D969-404D-B678-F48A13D8D0CB.html (read)
- S11d Body Battery FAQ — https://support.garmin.com/en-US/?faq=VOFJAsiXut9K19k1qEn5W5 (extract)
- S11e HRV status FAQ — https://support.garmin.com/en-US/?faq=HnFAR4oFRF4kHeqYme3bU6 (extract; blocked)
- S11f Training Status pause — https://support.garmin.com/en-US/?faq=VxKazDQ2mkAmDoQbJriEBA (extract)
- S11g Coach plans — https://support.garmin.com/en-US/?faq=o21H5a4cSU52FwFAy0R6Z5 (extract; blocked), https://www.garmin.com/en-US/garmin-coach/overview/ (extract)
- S11h Race events — https://support.garmin.com/en-US/?faq=N4Nl94Re0o0uCegvkrFZUA (extract)
- S11i Child accounts — https://support.garmin.com/en-US/?faq=ByQRsAv1jaAbWaZUGZPzL7 (extract); forum: https://forums.garmin.com/apps-software/mobile-apps-web/f/garmin-connect-web/144248/question-on-new-privacy-policy (third party, extract)

**Fitbod**
- S12 Muscle Recovery — https://help.fitbod.me/hc/en-us/articles/360006269014-Muscle-Recovery (extract; blocked)
- S12b How workouts are created — https://help.fitbod.me/hc/en-us/articles/360004429814-How-Fitbod-Creates-Your-Workout, https://fitbod.me/blog/muscle-recovery/ (extract; first one blocked)
- S13 Still recovering — https://help.fitbod.me/hc/en-us/articles/43492170863895-How-does-Fitbod-know-my-muscles-are-still-recovering (extract; blocked)
- S14 Terms and privacy — https://fitbod.me/terms-conditions/, https://fitbod.me/privacy-policy/ (extract)

**Bevel and Athlytic**
- S15 Bevel terms explained — https://help.bevel.health/en/articles/11251073 (read)
- S16 Bevel strength section — https://help.bevel.health/en/articles/14206849 (read; soreness and caution wording from the extract)
- S17 Bevel strain troubleshooting — https://help.bevel.health/en/articles/11257921 (read)
- S17b Bevel calculation settings — https://help.bevel.health/en/articles/10431233 (extract)
- S18 Bevel listing — https://apps.apple.com/us/app/bevel-all-in-one-health-app/id6456176249 (read)
- S19 Bevel terms of service — https://www.bevel.health/terms-of-service (read)
- S22 Athlytic Recovery — https://athlyticapp.helpscoutdocs.com/article/20-understanding-recovery (read)
- S22b Athlytic preferences — https://athlyticapp.helpscoutdocs.com/article/21-recovery-preferences (extract)
- S23 Athlytic getting started — https://athlyticapp.helpscoutdocs.com/article/13-getting-started (read)
- S24 Athlytic listing — https://apps.apple.com/us/app/athlytic-ai-fitness-coach/id1543571755 (read)

**Hevy, Strong, JEFIT**
- S25 Hevy statistics — https://help.hevyapp.com/hc/en-us/articles/35702030346903-Hevy-Statistics-Explained-Track-Your-Training-Progress-and-Muscle-Growth, https://www.hevyapp.com/features/muscle-group-workout-chart/ (extract; first one blocked)
- S26 Hevy Trainer — https://help.hevyapp.com/hc/en-us/articles/38385724273047-Hevy-Trainer-Explained-How-It-Builds-Your-Workout-Program, https://help.hevyapp.com/hc/en-us/articles/43572343844247-How-Hevy-Trainer-Settings-Work (extract)
- S27 Strong listing — https://apps.apple.com/us/app/strong-workout-tracker-gym-log/id464254577 (read)
- S28 Strong terms — https://help.strongapp.io/article/179-strong-terms-of-service (read)
- S42 JEFIT — https://www.jefit.com/features/muscle-recovery (read)

**Team platforms**
- S29 TrainHeroic survey — https://support.trainheroic.com/hc/en-us/articles/18156541150221 (blocked), https://support.trainheroic.com/hc/en-us/articles/18156653150733-Can-I-create-my-own-readiness-survey-or-adjust-the-current-survey-questions, https://www.trainheroic.com/?p=3495 (extract)
- S29b TrainHeroic age — https://legal.trainheroic.com/terms-of-use.html, https://support.trainheroic.com/hc/en-us/articles/18156879564301-FAQs-Security-Privacy (extract)
- S30 TeamBuildr questionnaire (2018) — https://blog.teambuildr.com/posts/using-teambuildr-create-ready-work-assessment (read)
- S30b TeamBuildr terms (2025-10-08) — https://www.teambuildr.com/terms-of-use (extract)
- S41 Volt — https://help.voltathletics.com/how-do-smart-sets-work, https://voltathletics.com/high-school (extract)

**Runna, TrainerRoad, Google**
- S20 Runna age — https://support.runna.com/en/articles/14102837-age-requirements-for-using-runna (read)
- S21 Runna cross-training — https://support.runna.com/en/articles/15899152-how-can-i-incorporate-cross-training-in-runna (extract)
- S32 Runna starting fitness — https://support.runna.com/en/articles/15231838-how-does-runna-build-your-training-plan-around-your-current-fitness (read)
- S33 Runna experience and build rate — surfaced in a search of support.runna.com alongside S32; exact page not confirmed (extract)
- S34 Runna realignment — https://support.runna.com/en/articles/10026375-how-to-use-the-plan-realignment-feature (read)
- S35 Runna skipping — https://support.runna.com/en/articles/15012850-how-and-when-to-skip-a-run-managing-missed-sessions-in-your-training-plan (read)
- S36 Runna race date — https://support.runna.com/en/articles/14666402-how-to-change-your-race-date-or-plan-end-date (read)
- S37 Runna holidays — https://support.runna.com/en/articles/10225691-how-to-adjust-your-plan-around-holidays (read)
- S38 TrainerRoad adjustments (2026-11-02) — https://www.trainerroad.com/blog/how-does-trainerroad-adjust-your-training-plan-automatically/ (read)
- S39 TrainerRoad fatigue — https://support.trainerroad.com/hc/en-us/articles/20753792083995-Red-Light-Green-Light (extract)
- S40 TrainerRoad events — https://support.trainerroad.com/hc/en-us/articles/115005927303-Prioritizing-Races-Events-A-B-C, https://support.trainerroad.com/hc/en-us/articles/36188321223835-How-to-Add-Multi-Day-Events-to-Your-Calendar (extract)
- S31 Google Health Coach — https://support.google.com/googlehealth/answer/16961408?hl=en (read)
- S31b Google child accounts — https://support.google.com/googlehealth/answer/14236703?hl=en (read)
- Humango listing — https://apps.apple.com/app/id1554430755 (extract)
