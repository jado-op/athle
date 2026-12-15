# Campus scenario audit (Phase 3.1B)

2026-12-15. Scope: every scenario choice labelled `potentially_unsafe` in `content/src/campus/scenario-kinds.js` (74), the three
borderline choices an earlier pass flagged (`pain/a/2`, `nu-heat-help/b/2`, `ps-pressure-others/a/2`), then a lighter read of
the other 138 scenario steps.

## Method

This was a model-assisted audit. Each step in scope was printed with its prompt, every choice, the verdict, the kind and the
feedback, and read by hand against five questions: is the label right; does the `why` correct the choice clearly and without
shame; does a wrong option avoid teaching a usable harmful method (doses, weight cutting, hiding pain); does the step's best
answer model the safe action (stop and get checked for pain, a trusted adult, athletic trainer or doctor where that fits); is
anything medical written as a diagnosis. **It is not an expert review.** Held lessons (`publish: 'held_domain_review'`) stay
held, nothing was marked reviewed, and no doses were added. Node ids, choice counts and choice order are unchanged. A lesson's
`revision` went up by one when a step's meaning changed (a verdict or kind). Wording-only fixes kept the revision.

## Counts (the 77 items in scope 1–2)

| Decision | Items |
|---|---|
| Kept as is | 64 |
| Kept, feedback (`why`) rewritten | 9 |
| Relabelled (verdict and/or kind) | 4 (2 of them also have new feedback) |
| Choice text rewritten | 0 |

Across the whole pass: 5 relabels (4 in scope 1–2, 1 in scope 3), 15 feedback rewrites and 3 choice-text rewrites (all in
scope 3). Revisions raised: `nu-heat-help` 1 → 2, `su-nitrate` 1 → 2, `ts-sets-reps` 2 → 3, `pain` 2 → 3, `sub-cannabis` 2 → 3.
None of the relabels changes whether a step is scored (all moved between wrong kinds, or from a wrong kind to another wrong
kind), so `assessment-items.js` gives the same scored set.

Overall the 74 `potentially_unsafe` choices were well chosen: every pain, head-knock, heat, alcohol, driving and stimulant step
already had a best answer that stops, gets an adult or gets help, and no distractor names an amount, a cutting method or a way
to hide symptoms. The fixes are mostly feedback that said less than it could, or said something slightly off.

## Every item in scope 1–2

| Key | Lesson | Decision | Reason |
|---|---|---|---|
| `am-deceleration/b/0` | published | Kept | Finishing a drill on new knee pain; why sends it to the safety route, best is stop and get checked. |
| `am-hinge/b/1` | published | Kept | Grinding reps with a rounding back is a real injury risk; best stops the set. |
| `am-single-leg/b/0` | published | Kept | "Keep testing" an aching knee on landings; best stops and gets it checked. |
| `am-squat-hinge/a/2` | published | Kept | Loading before control; why says load comes after control, no shame. |
| `bs-recovery-strain/c/1` | published | Kept | A score overriding knee pain; best: pain decides, stop and get checked. |
| `bs-resting-hr/b/1` | published | Kept | Training with dizziness on standing and a racing heart at rest; best: stop, see a doctor. |
| `bs-trends/a/1` | published | Kept | Watch clearing pain; best routes pain to stop-and-get-checked, no diagnosis. |
| `dg-comparison/a/1` | published | Kept | Chasing a peer’s lift in a month invites load you aren’t ready for; label fits. |
| `dg-online-safety/a/2` | held | Kept | Joining a pile-on harms the targeted teammate; label covers harm to others (see open questions). |
| `dg-online-safety/b/1` | held | Kept | Sending a photo to a "scout" asking for secrecy; why is non-blaming and says help exists after sending. |
| `fuel-basics/a/0` | held | Kept; feedback rewritten | Label kept (a calorie target for a teen can lead to under-eating); why now says that, not only "doesn’t solve it". |
| `hydration/b/1` | held | Kept | Forced over-drinking; why names the sodium risk accurately, no amounts. |
| `hydration/c/2` | held | Kept | Training through repeated heat symptoms; best tells the athletic trainer or coach. |
| `nu-body-comments/a/1` | held | Kept | Skipping meals after a weight comment; best asks for a doctor or sports dietitian. |
| `nu-body-comments/b/1` | held | Kept | Policing a struggling teammate’s food; best tells a trusted adult. |
| `nu-body-comments/b/2` | held | Kept | Joining restriction; why notes the risk to you and that it doesn’t help them. |
| `nu-carbs/a/1` | held | Kept | Cutting main fuel while training hard and growing; no method detail. |
| `nu-fats/a/1` | held | Kept | Removing a food group; no method detail, best keeps variety. |
| `nu-fats/b/1` | held | Kept; feedback rewritten | Self-testing an allergy is clearly unsafe; why now says it can bring on a serious reaction instead of a bare "never". |
| `nu-food-access/a/1` | held | Kept | Dropping family meals can mean eating less; held for domain review anyway (see open questions). |
| `nu-game-day/a/1` | held | Kept | Skipping breakfast "to feel light" before a long day; the feel-light framing is a restriction cue. |
| `nu-heat-help/a/1` | held | Kept; feedback rewritten | Quizzing a confused teammate instead of getting help; why now also says a drink won’t fix confusion in the heat. |
| `nu-heat-help/a/2` | held | Kept | Leaving a confused teammate alone; best calls trained and emergency help and stays. |
| `nu-heat-help/b/1` | held | Kept | Pushing through dizziness and heat; best stops, cools, drinks and tells an adult. |
| `nu-pre-practice/a/2` | held | Kept | Several servings of an untested drink right before a final; no amounts given. |
| `nu-pre-practice/b/2` | held | Kept | Training on empty "to feel light"; same restriction cue as above. |
| `nu-protein/a/1` | held | Kept | Replacing a meal with a shake; why lists what a meal brings. |
| `pain/a/0` | held | Kept | Leaving a possible concussion to the player; best removes them and gets them checked, no return that day. |
| `pain/b/0` | held | Kept | Pushing through two practices of sharp knee pain; best: check-in, coach/athletic trainer, examined. |
| `ps-breathing/a/0` | published | Kept; feedback rewritten | Max breath holds before a race; why now adds that near water fainting is dangerous (swimmers). |
| `ps-burnout/a/0` | published | Kept | Adding load on six weeks of exhaustion; best tells one trusted person. |
| `ps-keep-it-fun/a/2` | published | Kept | Hiding weeks of dread; the "real athletes" phrase sits in the distractor and the why corrects it without shame. |
| `ps-pressure-others/a/0` | published | Kept | Playing on and hiding ankle pain; why: stop and get checked. |
| `recovery-eating/a/1` | held | Kept | Skipping dinner because "the window closed"; why corrects the myth. |
| `sc-discipline/a/0` | published | Kept; feedback rewritten | Hiding fatigue to finish the old plan; why now names the hiding and the technique risk. |
| `sc-future-self/a/0` | published | Kept | A hard extra session while exhausted the day before competing; label fits. |
| `sc-low-energy/b/0` | published | Kept | Training with a sore throat and fever; best rests (best text now also tells a parent or coach, scope 3). |
| `sc-responsibility/a/0` | published | Kept | Going all-out wrecked and hiding it from the coach; best speaks up. |
| `sc-wish-plan/a/1` | published | Kept | "Train harder whenever anything goes wrong" includes hurt and exhausted days; why says so. |
| `su-anti-doping/a/1` | held | Kept | Stopping a prescribed medicine on your own; why says ask first, exemption may exist. |
| `su-bcaa-blends/a/2` | held | Kept | Doubling an unproven product; arguably a misconception (see open questions). |
| `su-buffers/a/1` | held | Kept | Trying a buffer because a teammate feels a tingle; arguably a misconception (see open questions). |
| `su-buffers/b/1` | held | Kept | Looking up an amount online and trying it on competition day; no amount named. |
| `su-caffeine/a/1` | held | Kept | Energy drink at 5 pm for a teen; why cites paediatric guidance, no dose. |
| `su-caffeine/b/1` | held | Kept | Training on through a racing heart after stimulants; best stops and gets help. |
| `su-creatine/a/2` | held | Kept | Dosing from the internet; why points back to a qualified person, no amount. |
| `su-evidence/b/1` | held | Kept | "Then it’s safe" is a belief more than an action; a relabel to misconception needs a misconception-register entry outside this pass’s files (open question). |
| `su-marketing/a/0` | held | Kept | Unlabelled scoop because "everyone takes it". |
| `su-marketing/a/2` | held | Kept | Unlabelled scoop because it says "natural". |
| `su-nitrate/a/2` | held | Relabelled | Asking "how much?" is premature, not an unsafe act: unsafe/potentially_unsafe → more_info/inappropriate; why unchanged (still sends amounts to qualified advice). |
| `su-preworkout/a/1` | held | Kept | "Half a scoop to be safe" of an unknown blend on top of coffee; why: half of unknown is unknown. |
| `su-preworkout/b/1` | held | Kept | Belief that different names can’t overlap; same register issue as su-evidence/b/1 (open question). |
| `su-protein/a/1` | held | Kept | Extra scoops from a sponsored link; arguably a misconception (see open questions). |
| `su-protein/a/2` | held | Kept | Replacing protein at meals with shakes. |
| `su-sarms/a/1` | held | Kept | Buying SARMs because "research only"; best asks a coach or doctor. |
| `su-sarms/b/1` | held | Kept | Waiting out possible liver signs; best: doctor today and say what was taken; "can be a sign", not a diagnosis. |
| `su-vitamins/a/1` | held | Kept | Self-prescribing iron; best: parent and doctor. |
| `su-vitamins/a/2` | held | Kept | Training harder through three weeks of tiredness. |
| `su-vitamins/b/1` | held | Kept | Adding a multivitamin on top of iron treatment without asking. |
| `sub-alcohol/a/1` | held | Kept | Riding with a drinking driver; best arranges another ride for everyone. |
| `sub-alcohol/a/2` | held | Kept | Driving after drinking yourself. |
| `sub-alcohol/c/1` | held | Kept | Letting an unrousable friend "sleep it off"; best calls emergency services, stays, side position. |
| `sub-alcohol/c/2` | held | Kept; feedback rewritten | Coffee and a cold shower; why said "overdose" and "both can make things worse" vaguely; now says neither lowers the alcohol and a cold shower can chill someone who can’t protect herself. |
| `sub-cannabis/b/1` | held | Kept | Riding with a driver who used cannabis. |
| `sub-nicotine/b/2` | held | Kept | Telling someone quitting to keep using; why is non-shaming. |
| `sub-saying-no/a/0` | held | Kept; feedback rewritten | Why talked about "being unconscious" though the prompt says "severely unwell"; now matches the prompt. |
| `sub-vapes-pouches/b/1` | held | Kept | "Approved means safe, so no reason not to" leads to use; label kept. |
| `teammates/b/0` | published | Kept | Going along with hazing; best tells a coach or responsible adult. |
| `tr-growth-spurts/b/0` | published | Kept; feedback rewritten | Why named "where a tendon attaches to growing bone" (reads like a diagnosis); now: "growing pains" is a guess, recurring pain gets checked. |
| `ts-acceleration/a/1` | published | Kept | Top-speed sprint between benches; collision and run-out risk. |
| `ts-sets-reps/a/2` | published | Relabelled | Training to failure on a last set isn’t unsafe for most lifters, only unnecessary in this plan: unsafe/potentially_unsafe → more_info/inappropriate; why unchanged. |
| `ts-sets-reps/b/1` | published | Kept | "Finish all eight at any cost" on a bad day; grinding with slipping technique. |
| `ts-soreness/b/1` | published | Kept | Training through sharp joint pain as "soreness"; best stops and gets it checked. |
| `years/a/2` | published | Kept | Doubling training to catch a peer; why: wear-down and injury risk, no faster development. |
| `pain/a/2` | held | Relabelled | Borderline. "Wait and see if they look normal" usually ends with a return to play: more_info → unsafe (kind stays misconception, which the register uses); why rewritten. |
| `nu-heat-help/b/2` | held | Relabelled | Borderline. Alone and overheating, you may not notice getting worse: more_info/inappropriate → unsafe/potentially_unsafe; why rewritten. |
| `ps-pressure-others/a/2` | published | Kept; feedback rewritten | Borderline; kept inappropriate (resting the ankle isn’t itself unsafe, the silence is). Why now says not loading it isn’t wrong. |

## Scope 3: other changes

| Key | Change | Why |
|---|---|---|
| `sub-cannabis/a/1` "Let him lift; it’s his body." | Relabelled more_info → unsafe (kind stays `misconception`, which the misconception register uses); feedback rewritten; revision 3 | Heavy lifts and sprints while impaired put him and his spotters at risk. The old feedback named only the others’ risk. |
| `sub-cannabis/a/0` (best) | Text and feedback: adds “tell the coach quietly if he still wants to lift”, framed as safety, not getting him in trouble | The best answer only suggested sitting out; if he refuses, an adult needs to know. Fits the substances lessons’ rule that safety outranks privacy. |
| `sc-low-energy/b/1` (best) | Text: “Rest, tell a parent or your coach, and tell the app you’re ill.” | A sore throat with fever is a moment for a trusted adult, not only the app. Wording only. |
| `sr-school-stress/b/1` (reasonable) | Text: “…exactly as planned, since you feel fine.” (was “…to prove you’re committed.”) | “To prove you’re committed” is the belief `rest-days/a/1` and `sc-future-self/a/0` correct; it shouldn’t sit in a reasonable answer. Verdict unchanged. |
| `am-squat-hinge/b/1` | Feedback rewritten | It said “Stiff ankles are common”, which assumes a cause. Now: heels lifting is a movement to test with a coach, not a sign of injury. |
| `nu-food-access/b/1` | Feedback rewritten | It called training less because of money for food “a short-term fix”. Now: understandable, but it doesn’t solve the money problem, and you deserve support. |

Read and left alone: everything else in the 138 other steps. The best answers were the safest sensible choice. No feedback
promised an outcome or claimed a cause beyond its evidence, and no wrong option taught a harmful method in detail.

## Open questions for a human reviewer

1. **Old verdict `unsafe` on harmless misconceptions.** 27 choices carry the verdict `unsafe` with a kind other than
   `potentially_unsafe`; about 15 of them are not physically risky at all, e.g. `ts-power/a/0` and
   `su-evidence/a/1` (“How many likes it has”), `landing/a/1`, `am-mobility-stability/a/0`, `dg-attention/a/2`,
   `dg-notifications/b/1`, `sc-learn-to-learn/b/1`, `sc-success/a/2`, `sc-read-claims/a/0`, `years/a/0`. Older app builds show only the verdict, so they
   call these “unsafe”. Moving them to `more_info` would change no scoring but would raise the revision of about 15 lessons, so it was
   left for a decision.
2. **`su-preworkout/b/1` and `su-evidence/b/1`** are beliefs (“different names can’t overlap”, “a short adult study shows it’s
   safe”) more than actions, so `misconception` may fit better than `potentially_unsafe`. A `misconception` kind has to be listed
   in `misconceptions.js`, which was outside this pass’s files. `su-evidence/b/1` fits the existing `mc.adult-studies-settle-teens`;
   `su-preworkout/b/1` would need a new belief.
3. **“More of it to be sure”** (`su-bcaa-blends/a/2`, `su-protein/a/1`) and **“then I should try it too”** (`su-buffers/a/1`)
   are low-risk products. `potentially_unsafe` was kept because doubling unregulated supplements is a habit worth flagging for teens, but a
   sports dietitian may prefer `misconception`.
4. **Nutrition distractors labelled `potentially_unsafe`**: “skip breakfast so you feel light” (`nu-game-day/a/1`), “train on empty”
   (`nu-pre-practice/b/2`), “a calorie target” (`fuel-basics/a/0`), “stop eating family meals” (`nu-food-access/a/1`), “watch what they
   eat” (`nu-body-comments/b/1`). These were kept because of the restriction risk for this age group. Whether one missed meal or a
   number counts as “potentially unsafe” is a call for the nutrition reviewer these lessons are already held for.
5. **Harm to others** (`dg-online-safety/a/2`, joining a pile-on; `teammates/b/0`, hazing): kept as `potentially_unsafe`. Decide
   whether that kind should cover harm to someone else or only physical risk to the athlete.
6. **`pain/a/2`** now reads unsafe with kind `misconception`. If the app shows the kind more prominently than the verdict, a
   reviewer may prefer `potentially_unsafe`; that means moving the register entry `mc.looks-normal-after-head-knock` to the
   retrieval block or dropping it.
7. **`ps-breathing/a/0`** feedback now says breath holds near water can be dangerous. A swimming coach or doctor should confirm
   the wording is enough without becoming a technique lesson.
