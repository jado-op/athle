# Campus scientific literacy audit (Phase 3.1b)

Checks the Campus (modern lessons in `content/src/campus/`, concepts in `curriculum.js`) against the 15 skills an athlete
needs to read a claim about training, sleep, food or a product. Audit only: nothing was added to the content. Proposals
below name the kind of source a lesson would need; no source is invented. Written 2026-12-15.

Status: **covered** = a published lesson teaches it with an example or retrieval; **partly** = mentioned in a sentence,
only inside an evidence block, or only in a held lesson; **missing** = not taught anywhere published.

## Checklist

| # | Skill | Status | Where (lesson · concept) | What's there / what's missing |
|---|---|---|---|---|
| 1 | What a study can and can't show | covered | `sc-read-claims` · long-term.reading-a-study, confidence-in-a-claim | Five questions (who, compared with what, measured what, how sure, does it fit me); "not proven" ≠ "proven not to work"; a lab marker ≠ performance. |
| 2 | Anecdote vs evidence | partly | `sc-change-mind` · long-term.changing-your-mind; `sc-influencers` | "Hold a view as strongly as its evidence", popularity ≠ accuracy. No lesson where one person's story is set against a trial and the athlete has to weigh them. |
| 3 | Correlation vs causation | partly | `sc-read-claims` · long-term.correlation-and-causation (status `partial`) | One sentence (an influencer's improvement could have other causes). Cross-sectional notes sit inside `sr-consistency` / `dg-sleep` evidence blocks. No confounder, reverse causation or "goes with" vs "causes" taught — though the twin itself says "goes with, never causes" (T-rules). |
| 4 | Relative vs absolute | covered | `sc-read-claims` · long-term.relative-and-absolute-effects; `tr-prevention-programs` | Made-up 2/100 vs 1/100; "half of a small number" for rare injuries. |
| 5 | Sample / population / who (teen vs adult, elite vs recreational) | partly | `sc-read-claims`, `su-evidence` (held) | Adult ≠ teen is taught. Elite vs recreational, men vs women, trained vs untrained only appear as caveats in evidence blocks. |
| 6 | Measurement noise and smallest meaningful change | partly | `ts-testing-noise` · training-science.testing-and-measurement-noise (noise: covered); `bs-resting-hr`, `bs-hrv`, `bs-trends` | Noise, repeats and typical error (jump 2.4–4.6 %) are covered. "Smallest change that matters" is one phrase in `bs-resting-hr`'s evidence; no lesson asks "is this change bigger than the noise *and* big enough to matter?". |
| 7 | Regression to the mean | **missing** | – | No lesson, concept or sentence. High value here: the app reads athletes against their own usual, and "after my worst game I changed X and played better" is the classic trap. |
| 8 | Placebo and expectation | partly (effectively missing) | `su-evidence` (held_domain_review) · supplements.reading-a-supplement-study | Blinding, placebo and expectation are taught well — but only in a held supplement lesson, so no published lesson teaches them. Nothing on expectation in recovery tools, gear or warm-up rituals. |
| 9 | Statistical vs practical significance | **missing** | – | Only "no significant effect is not proof of no effect" inside supplement claim limitations. Nothing on "significant" ≠ "big", effect size in the athlete's own units, or small studies. |
| 10 | Single study vs body of evidence / replication | partly | `sc-change-mind` (publication bias, McKay 2022: g 0.44 → 0.107); `feedback` (publication bias in cue research) | The shrinking-effect example is good. Missing: what a review / meta-analysis is and why one new study rarely overturns many. |
| 11 | Conflicts of interest and marketing | covered | `sc-influencers` · long-term.influencers-and-incentives; `su-evidence` (held: sponsorship bias, Cochrane RR 1.27) | Expertise / money / evidence, disclosure rules, popularity ≠ accuracy. |
| 12 | Reading a chart (axes, scale) | **missing** | – | No lesson. The app shows the athlete many charts (twin readings against their own band, push-up chart, trends), and marketing charts with cut axes are common. |
| 13 | Base rates | partly | `tr-prevention-programs` · training-science.injury-prevention-evidence | "If injury is rare, half of it is a small number." No general lesson (e.g. how many athletes who "use X" would have improved anyway; how often a rare thing happens at all). |
| 14 | Uncertainty and confidence words | partly | `sc-read-claims` (confidence interval ≠ an individual's range); evidence blocks ("certainty generally very low") | Interval explained; no lesson maps the words the Campus itself uses ("may", "likely", "low certainty", "goes with") to how sure they are. |
| 15 | Who gains from the claim (adolescent safety framing) | covered | `sc-influencers`, `sc-ask-why` · long-term.respectful-disagreement | Asking a coach or source why, respectfully. |

Summary: covered 4 (1, 4, 11, 15), partly 8 (2, 3, 5, 6, 8, 10, 13, 14), missing 3 (7, 9, 12). Placebo (8) counts as missing in what athletes can actually read today.

## Gaps, in order of value

1. **Regression to the mean** — missing; fits the app's "own usual" reading and the twin's "pattern must hold before the
   last 3 cases" rule.
2. **Correlation vs causation** — concept is `partial`; the twin's own language ("goes with") deserves a lesson that explains it.
3. **Statistical vs practical significance + smallest meaningful change** — missing / partly; pairs naturally.
4. **Reading a chart** — missing; the app is full of charts.
5. **Placebo and expectation** — only in a held lesson.
6. Smaller extensions of existing lessons: base rates and uncertainty words (into `sc-read-claims` or a sequel),
   single study vs body of evidence (into `sc-change-mind`), anecdote vs evidence and elite vs recreational (a scenario
   node in `sc-read-claims`).

## Proposals

Concept keys follow `curriculum.js`. Choice labels follow the Campus scenario format (best / reasonable / more_info /
unsafe). All examples are made up and say so in the lesson; where a number from research is wanted, the source kind is
named and must be found and checked before use.

### P1 · Regression to the mean

- **Concept**: `long-term.regression-to-the-mean` — "Regression to the mean"
- **Objective**: Explain why an unusually bad (or good) result is usually followed by a more ordinary one, whatever you
  changed in between, and check for it before crediting a fix.
- **Transfer question**: "After your worst game of the season you switched to new boots and played better the next week.
  What else could explain it, and how would you find out?"
- **Builds on**: `training-science.testing-and-measurement-noise`
- **Outline**
  - *Opening*: You try a new pre-game routine only after a terrible game — and it seems to work every time.
  - *Explanation*: Every result = your real level + the day's luck (sleep, opponent, noise). An extreme result usually had
    extreme luck, so the next one drifts back toward your usual. Anything you change right after an extreme looks like it
    worked. Check: compare against your usual, not against the bad day; try it on ordinary days too; wait for several cases.
    This is why the twin only says a pattern once it held before the last few cases.
  - *Example (made up)*: A sprinter's 30 m times hover around 4.30 s; one wet day she runs 4.52 s, buys a new spike plate,
    runs 4.33 s. The plate may help — but 4.33 is just her usual.
  - *Scenario*: Node 1 — "Your coach benches the three worst players after a bad game; all three play better next game.
    The coach says benching works." Choices: *best* "Players often bounce back after a bad game anyway — compare with
    players who weren't benched"; *reasonable* "It might have motivated them, but one game isn't enough to know";
    *more_info* "Ask what happened after other bad games without benching"; *unsafe* "Benching clearly works, ask for it
    whenever you have a bad game". Node 2 — "A teammate's jump test dropped 8 % on one morning; she starts a supplement
    and it's back up two days later." Choices: *best* "One low test usually comes back on its own — check her usual and
    the test's noise first"; *reasonable* "Maybe, but she'd need many tests before and after"; *more_info* "Ask how she
    slept before the low test"; *unsafe* "The supplement fixed it, start taking it too".
  - *Retrieval*: (1) Why does an extreme result tend to be followed by a more ordinary one? (2) True/false: if you change
    something after your worst game and play better, the change caused it. (false) (3) Name one way to test a fix fairly.
- **Source needed**: none for the made-up examples. If a research number is wanted, a methods paper or textbook chapter
  on regression to the mean in sport or medicine (e.g. a peer-reviewed explainer in a statistics-in-medicine or sports
  science methods journal) — to be found and checked.

### P2 · Correlation and causation (full lesson for the `partial` concept)

- **Concept**: existing `long-term.correlation-and-causation` (raise from partial to a dedicated lesson, e.g. `sc-goes-with`)
- **Objective**: Tell "goes with" from "causes", name a hidden third factor and reverse direction, and say what kind of
  study could show cause.
- **Transfer question**: "Athletes who sleep more get injured less. Write down two reasons that could be true without
  extra sleep preventing injuries."
- **Builds on**: `long-term.reading-a-study`
- **Outline**
  - *Opening*: "Players who drink the team's recovery shake win more" — the shake is only given after the starting lineup plays.
  - *Explanation*: Three reasons two things move together without one causing the other: a third factor (training age,
    season phase, stress), reverse direction (feeling bad → sleeping worse, not only the other way), and chance in small
    groups. Observational studies show "goes with"; a randomised trial is how cause is tested. The twin says "goes with"
    on purpose.
  - *Example (made up)*: In one team, players who stretch daily have fewer strains — they're also the older, more
    experienced players who train smarter in general.
  - *Scenario*: Node 1 — "An article: teens who use phones in bed sleep less, so phones cause short sleep." Choices:
    *best* "Could be either way or a third factor like stress; I'd look for a trial that changed phone use";
    *reasonable* "It's plausible, but this study alone can't show it"; *more_info* "Check whether it compared the same
    teens over time"; *unsafe* "The study proves it, so anything that goes with poor sleep must cause it". Node 2 — "Your
    twin says your best games go with 8+ hours of sleep." Choices: *best* "Good to know; it goes with — and sleeping well
    is a safe thing to try"; *reasonable* "Maybe my best games were also easier opponents"; *more_info* "Open the evidence
    to see how many games it's from"; *unsafe* "So sleep doesn't matter on other days".
  - *Retrieval*: name the three alternatives; true/false "a strong correlation proves cause" (false); which study design tests cause.
- **Source needed**: none for the method. If a real example is used, the published cross-sectional study it comes from
  (already in `sources.js` for sleep–injury if present; otherwise a checked one).

### P3 · Significant vs meaningful (with smallest meaningful change)

- **Concept**: `long-term.significant-or-meaningful` — "Significant or meaningful"
- **Objective**: Separate "statistically significant" from "big enough to matter to me", and judge one's own change
  against noise and a smallest meaningful change.
- **Transfer question**: "A study says a drill improves sprint time significantly — by 0.01 s over 30 m. Would you
  change your training for it? What would you want to know?"
- **Builds on**: `training-science.testing-and-measurement-noise`, `long-term.reading-a-study`
- **Outline**
  - *Opening*: "Significantly faster!" on a gear ad — by how much?
  - *Explanation*: "Significant" means unlikely to be pure chance in that study, not big. Big studies make tiny effects
    significant; small studies miss real ones ("no significant effect" ≠ "no effect"). Ask: how big, in units I care
    about (seconds, cm, kg)? Is it bigger than my test's noise? Bigger than the smallest change that would matter in my
    sport?
  - *Example (made up)*: A 2,000-person survey finds a sleep app "significantly" adds 3 minutes of sleep a night.
  - *Scenario*: Node 1 — the 0.01 s drill. Choices: *best* "Smaller than the noise of timing gates — not worth giving up
    other work for"; *reasonable* "Maybe worth it if it costs nothing and I like it"; *more_info* "Look up how big the
    effect was and in whom"; *unsafe* "Significant means it works — replace my sprint work with it". Node 2 — "Your
    countermovement jump went from 40 to 41 cm." Choices: *best* "Within my test's normal swing — repeat it before
    concluding"; *reasonable* "Could be real, check the trend over weeks"; *more_info* "Check how the twin's band looks";
    *unsafe* "Add more weight now, I've clearly got stronger".
  - *Retrieval*: what "significant" does and doesn't mean; true/false "no significant effect proves no effect" (false);
    the two checks for your own change (noise, smallest meaningful change).
- **Source needed**: none for the made-up examples; reuse `ts-testing-noise`'s typical-error claim. A sport-science
  methods source on the smallest worthwhile change would be needed only if a specific threshold is quoted.

### P4 · Reading a chart

- **Concept**: `long-term.reading-a-chart` — "Reading a chart"
- **Objective**: Read axes, scale, start point and time window before the shape, and spot charts that exaggerate.
- **Transfer question**: "A brand's chart shows its drink's line rising steeply above water. What three things do you
  check before believing the gap is big?"
- **Builds on**: `long-term.relative-and-absolute-effects`
- **Outline**
  - *Opening*: Two charts of the same numbers — one looks like a cliff, one like a flat line.
  - *Explanation*: Read in order: what's measured and in what unit (y-axis), over what time (x-axis), where the axis
    starts (a cut axis turns 1 % into a wall), the window (a cherry-picked week), how many points, and whether there's a
    band of normal. In the app: the twin's charts show your own usual band so a dip can be read against it.
  - *Example (made up)*: Resting heart 52 → 54 on a y-axis from 51 to 55 looks dramatic; on 40–80 it's a ripple.
  - *Scenario*: Node 1 — the drink chart with the axis starting at 95 %. Choices: *best* "The axis starts at 95 % — the
    gap is about 1 %"; *reasonable* "Looks big, but I'd want the numbers"; *more_info* "Ask how many athletes and how
    long"; *unsafe* "Switch to the drink, the line is way higher". Node 2 — "Your sleep chart for 7 days dips on one night."
    Choices: *best* "One night under the band; look at 4 weeks before reading anything into it"; *reasonable* "Maybe the
    late game — normal"; *more_info* "Switch the range to 4 weeks"; *unsafe* "Something's wrong, cut training this week".
  - *Retrieval*: name three things to read before the shape; spot the cut axis in a pictured chart; why a time window matters.
- **Source needed**: none (made-up charts).

### P5 · Placebo and expectation (outside supplements)

- **Concept**: `long-term.placebo-and-expectation` — "Placebo and expectation"
- **Objective**: Explain why believing in something can change how you feel and perform, and why a fair test needs a
  comparison that can't be told apart.
- **Transfer question**: "Your teammate swears compression socks make her legs feel fresh. How could you find out whether
  it's the socks or the belief?"
- **Builds on**: `long-term.reading-a-study`
- **Outline**
  - *Opening*: Two athletes get the same pill; the one told it's caffeine rides harder.
  - *Explanation*: Expectation changes effort and how fatigue feels; it's real, not "fake". So a fair test compares with
    something that looks the same (placebo, sham) and, ideally, nobody knows who got what (blinding). Feelings like
    soreness and freshness are most open to it; measured outcomes less, but not immune. A ritual you believe in can still
    help you — just don't pay a lot or skip what's proven for it.
  - *Example (made up)*: A recovery gadget "works" in a study where users knew they used it and the comparison group sat still.
  - *Scenario*: Node 1 — compression socks. Choices: *best* "Fine if she likes them; the fair test would compare with
    look-alike socks"; *reasonable* "Could be the socks or the belief — hard to tell"; *more_info* "Check whether studies
    used sham garments"; *unsafe* "If it feels better it's proven, so everyone should buy them". Node 2 — "A €300 recovery
    device study compared users with people who did nothing." Choices: *best* "Without a sham, expectation could explain
    it"; *reasonable* "Maybe it helps a bit; I'd want a better comparison"; *more_info* "Look for a blinded trial"; *unsafe*
    "Skip sleep work and buy the device".
  - *Retrieval*: what a placebo group is for; true/false "a placebo effect means the athlete imagined it" (false); which
    outcomes are most open to expectation.
- **Source needed**: one or two checked studies of expectation effects in sport (e.g. a placebo/deceived-caffeine trial or
  a review of placebo effects in sport performance) — to be found and verified, and kept free of doses (the opening must
  not prescribe caffeine). Domain note: if it names a supplement, it falls under `held_domain_review` like `su-evidence`;
  keeping the examples to gear and gadgets avoids that.

### Smaller extensions (no new concept)

- **Base rates and uncertainty words** → a sequel node in `sc-read-claims`: "If 1 in 1,000 athletes gets X, a 'doubled
  risk' is 2 in 1,000"; a word ladder for the Campus's own words (may / likely / low certainty / goes with). No source needed.
- **Single study vs body of evidence** → add to `sc-change-mind`: what a review / meta-analysis pools and why a new single
  study rarely overturns it (reuse the McKay 2022 claim already there).
- **Anecdote and elite vs recreational** → a scenario node in `sc-read-claims` or `sc-influencers`: a pro's routine vs a
  trial in teens. No source needed.
