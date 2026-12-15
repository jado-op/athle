/**
 * Decisions for the 33 old Swift lessons that `classifyLegacy` puts in `duplicate` (12) or `unmapped` (21)
 * (Project 3, Phase 3.1b legacy audit, 2026-12-15). Data only: legacy.js doesn't read this file yet.
 *
 *   map      attach to an existing concept as it is; still shown
 *   merge    its unique knowledge belongs in the named modern lesson (`target`); then retire the old one
 *   migrate  becomes a modern lesson later; kept shown meanwhile
 *   rewrite  needs rewriting before it can stay
 *   hold     touches pain, injury, medical, nutrition, supplement or substance content → hidden until outside review
 *   retire   fully covered; nothing unique
 *
 * `unique` lists what the old lesson says that the modern lesson(s) don't, so a merge can carry it and nothing is
 * lost. A number in `unique` that has no claim in the content yet needs a checked source before it is merged.
 * `needsOwner: true` = ambiguous; the decision written is a suggestion for the owner, not a decision.
 * The old lessons' full text is archived word for word in docs/CAMPUS-LEGACY-ARCHIVE.md.
 */
export const LEGACY_DECISIONS = {
  'am-coordination': {
    decision: 'merge',
    concept: 'injury-anatomy.balance-and-coordination',
    target: 'am-single-leg',
    unique: [
      'Coordination is your brain timing your muscles: the right ones, in the right order, with the right amount of force; it is learned through lots of quality repetitions.',
      'Young athletes who play several sports or practise many different movements often develop better coordination and transfer it to their main sport.',
    ],
    reason: 'am-single-leg teaches balance as task-specific but never defines coordination as a learned timing skill; "learn fresh, then add speed and load" is already in feedback. The variety sentence has no source in the content; carry it only as a hedged explanation or with a checked source.',
    needsOwner: false,
  },
  'am-locomotion': {
    decision: 'merge',
    concept: 'training-science.maximum-velocity',
    target: 'ts-acceleration',
    unique: [
      'Arms drive from the shoulders, with a relaxed face and hands.',
      'Sprint drills such as A-skips and B-skips, plus short sprints with good form, are ways to practise running technique.',
      'Running is a series of jumps: each stride is a push into the ground.',
    ],
    reason: 'ts-acceleration already teaches force into the ground, the forward lean when accelerating and running tall with stiff contacts at top speed. Drop the unsourced claim that drills and strength "help prevent hamstring and calf injuries" (injury claim with no claim record).',
    needsOwner: false,
  },
  'check-ins': {
    decision: 'merge',
    concept: 'training-science.why-this-plan-today',
    target: 'tr-practice-counts',
    unique: [
      'Sleep, soreness, energy and stress mean most compared with your own normal; after a week or two of check-ins the app knows that normal and notices when you are off.',
      'When readiness is low the plan lightens the session; when you are fresh it keeps it as planned. You can always override it.',
    ],
    reason: 'tr-practice-counts explains the chain from what you told the app to the session, but not that check-in answers are read against your own usual, nor that you can override. "Check in every day, even on rest days" should not be carried as a duty (no streak guilt); the one-tap and per-item usual rules in the app also differ from "a week or two".',
    needsOwner: false,
  },
  'dg-intentional': {
    decision: 'merge',
    concept: 'digital.attention-has-a-direction',
    target: 'dg-attention',
    unique: [
      'Intentional use: you open the phone for a reason and close it when done (texting your coach, checking practice time, one technique video, music for the bus).',
      'Automatic use: you open it without deciding to, after a notification, a spare second or boredom, and one short video becomes forty minutes.',
      'A question to ask before opening it: "Why am I opening this?"',
    ],
    reason: 'dg-attention covers the idea that a phone has jobs and that use can push out what you value, but not the intentional/automatic distinction or the one-question habit. Both are framing, no numbers.',
    needsOwner: false,
  },
  'dg-recovery-time': {
    decision: 'merge',
    concept: 'sleep.recovery-and-relationships',
    target: 'sr-downshift',
    unique: [
      'Hours of fast, stimulating content keep your brain busy while your body is trying to recover; lying on the couch scrolling for two hours can leave you more tired than before.',
      'Scrolling pushes other things later: meals get rushed, homework moves late, which moves sleep late, and time with people shrinks.',
    ],
    reason: 'sr-downshift teaches that recovery includes calm and people and that downtime shouldn\'t be optimised. The old lesson\'s fixed "two-hour limit on rest days" is a rule that clashes with sr-downshift ("don\'t turn it into homework") and with digital lessons that use small experiments; don\'t carry the number. The meal sentence stays general (no nutrition advice).',
    needsOwner: false,
  },
  'force': {
    decision: 'merge',
    concept: 'injury-anatomy.trunk-roles',
    target: 'am-trunk',
    unique: [
      'Throws, swings and kicks are fastest when the hips turn before the shoulders and each body segment passes speed to the next (the kinetic chain).',
      'Sprinting fast is less about moving your legs quickly and more about hitting the ground hard, under your hips, in the right direction (for ts-acceleration).',
    ],
    reason: 'am-trunk teaches the trunk passing force from legs to arms and ts-acceleration the push into the ground; neither names the hips-before-shoulders sequence. The stiff-trunk section is fully covered by am-trunk.',
    needsOwner: false,
  },
  'mistakes': {
    decision: 'retire',
    concept: 'psychology.after-a-mistake',
    target: 'ps-reset',
    unique: [],
    reason: 'Fully covered: ps-reset teaches the reset (notice, orient, one action, a physical cue or tap) and ps-bad-games the calm debrief later with one thing that went well and one experiment. Nothing left.',
    needsOwner: false,
  },
  'overtraining': {
    decision: 'retire',
    concept: 'psychology.burnout-signals-and-support',
    target: 'ps-burnout',
    unique: [],
    reason: 'Warning signs (weeks of worse performance, tired, ill often, losing interest) are in rest-days\' safety block and ps-burnout; "life stress adds up" and "the check-in lets the plan ease off" are in ps-burnout, balance and rest-days. The short-vs-stacked fatigue idea lives in ts-fatigue, which merges into rest-days.',
    needsOwner: false,
  },
  'pressure': {
    decision: 'retire',
    concept: 'psychology.acting-with-nerves',
    target: 'confidence',
    unique: [],
    reason: 'Routine → ps-routines; one slow breath out → ps-breathing (which deliberately drops the "in four, out six" count); "say I\'m excited" reappraisal is carried by ps-nerves-excitement\'s merge into confidence. Nothing left that isn\'t carried elsewhere.',
    needsOwner: false,
  },
  'ps-emotions': {
    decision: 'merge',
    concept: 'psychology.acceptance-and-action',
    target: 'ps-acceptance',
    unique: [
      'Putting a name on a feeling ("I\'m frustrated") helps calm it and moves you from reacting to noticing.',
      'Anger can become energy for the next play or a foul that hurts your team; nerves can become sharpness or a frozen moment. A breath creates the gap where you choose.',
    ],
    reason: 'ps-acceptance teaches noticing a thought as a thought; feelings and naming them aren\'t there, and no concept in the 156 covers emotion regulation. The calming effect of naming needs a checked source (research on putting feelings into words) before it becomes an evidence block; otherwise keep it as explanation. Long exhale is covered by ps-breathing.',
    needsOwner: false,
  },
  'ps-mental-health': {
    decision: 'merge',
    concept: 'psychology.when-mental-skills-are-not-enough',
    target: 'ps-burnout',
    unique: [
      'Across studies of elite athletes, symptoms ranged from 19 % for alcohol misuse to 34 % for anxiety or depression.',
      'In a survey of more than 23,000 US college athletes, 35 % in women\'s sports and 16 % in men\'s felt mentally exhausted; only 40 % and 54 % said they\'d feel comfortable asking for help.',
      'Young elite athletes name stigma (looking weak, losing a spot) as the biggest barrier; encouragement from a trusted person, often a coach, made the difference.',
      'The IOC says that with the right support, many athletes with mental-health symptoms keep training and competing; asking usually means you keep playing.',
    ],
    reason: 'ps-burnout covers who helps, the IOC 2026 consensus, safety and helplines, but not how common symptoms are, the stigma barrier or "you can keep playing". Each number needs a claim from its own study (the old CampusFact cites Gouttebarge et al., BJSM 2019; the survey and stigma studies have no source record yet). Population figures teach, never describe the athlete.',
    needsOwner: false,
  },
  'ps-motivation': {
    decision: 'merge',
    concept: 'psychology.enjoyment-and-commitment',
    target: 'ps-keep-it-fun',
    unique: [
      'Motivation from enjoying the sport, getting better and belonging tends to last; motivation only from trophies, approval or fear of letting people down tends to burn out.',
    ],
    reason: 'sc-low-energy reuses the Lena example and teaches action before motivation and that weeks of low motivation are worth talking about; ps-keep-it-fun covers enjoyment. Only the two-kinds-of-motivation contrast is new, and it needs a source on motivation types (self-determination research) if stated as a finding.',
    needsOwner: false,
  },
  'ps-nerves-excitement': {
    decision: 'merge',
    concept: 'psychology.acting-with-nerves',
    target: 'confidence',
    unique: [
      'Nerves and excitement come with the same body signals; the label changes how the moment feels.',
      'Going from wired to calm is a big jump; going from nervous to excited keeps the energy. In experiments, people who said "I am excited" before singing, speaking or a maths test did better than people who tried to calm down (not athletes).',
      'When people were told their stress response helps them perform, their heart and blood vessels responded more efficiently.',
      'If worry ruins sleep, eating or school for weeks, or you dread the sport itself, that is more than nerves: tell a parent, athletic trainer, counsellor or doctor.',
    ],
    reason: 'confidence teaches "start the routine and let the feeling be there" and sr-night-before the night before; reappraisal is a different, complementary strategy that no modern lesson teaches. The two experiments have no source records in the content yet (reappraisal studies in adults; a stress-reappraisal cardiovascular study) and need checked claims before merging. "Worry that lasts" is already in confidence.',
    needsOwner: false,
  },
  'qualities': {
    decision: 'retire',
    concept: 'training-science.strength-and-skill',
    target: 'ts-specificity',
    unique: [],
    reason: 'Strength supports other qualities (ts-specificity), power fresh with full rest (ts-power), aerobic vs repeated hard bursts (ts-conditioning). "Supervised strength training is safe and effective for teenagers" is in feedback\'s evidence (with qualified supervision). Nothing left.',
    needsOwner: false,
  },
  'rc-sick-return': {
    decision: 'hold',
    unique: [
      'Whole-body signs (fever, aches, chills, a racing heart, feeling wiped out) are the ones to take seriously; a mild cold in the head is different, but easy is still the word.',
      'In a study of race runners, those with a whole-body illness were about 5 times as likely not to finish; when it started less than a day before, about 7 times (CampusFact: Gordon et al., SAFER, BJSM 2017).',
      'Restart easy and shorter and build over a few days; after a fever, chest pain, trouble breathing or a racing heart, check with an athletic trainer or doctor before hard training.',
      'Regularly sleeping under 7 hours goes with catching more colds.',
    ],
    reason: 'Illness and return-to-training advice is medical content: hide until outside review. No concept in the 156 covers illness; a future held concept (e.g. "training when ill and coming back") would take it. Today it is shown (unmapped), so this is a change in what athletes see.',
    needsOwner: false,
  },
  'rc-sleep-bank': {
    decision: 'merge',
    concept: 'sleep.sleep-is-an-opportunity',
    target: 'sr-how-much',
    unique: [
      'Across 69 studies, a night of 6 hours or less cut physical performance by about 7.5 % on average; afternoon sessions suffered most, and each extra hour awake before training took a little more off.',
      'If you want to try more sleep before a big week: start one to two weeks before, go to bed 30–60 minutes earlier and keep your wake-up time the same; compare with your own usual sleep.',
    ],
    reason: 'sr-how-much already cites the Stanford basketball study (Mah 2011) with the caveat that it can\'t promise gains. The 69-study meta-analysis has no source record yet. The old CampusFact ("111 min… faster sprints and about 9 % better shooting") states the uncontrolled result as a gain; if the lesson retires, retire the fact card too or reword it to the modern caveat.',
    needsOwner: false,
  },
  'sc-adjusting': {
    decision: 'merge',
    concept: 'long-term.motivation-changes',
    target: 'sc-low-energy',
    unique: [
      'Short on time: do the main exercises and drop the extras; two good sets of the main lift beat a rushed full session.',
      'Rough day: cut sets or weight, keep the movement (lighter, not nothing).',
      'Some days the right session is no session: fever, sharp pain, a head knock, or a game tomorrow after a brutal practice.',
    ],
    reason: 'sc-low-energy has full / shorter / smallest versions of a habit and rest when ill; it lacks the practical "keep the main lifts when time is short" rule, which is also how ATHLE recomposes a session for told time. The skip list is safety text already used across lessons.',
    needsOwner: false,
  },
  'sc-own-session': {
    decision: 'migrate',
    unique: [
      'A session\'s shape: movement prep → fast and explosive work → main strength → secondary strength → trunk and small injury-prevention work → conditioning if needed.',
      'A complete session: one lower-body main lift (squat or hinge), one upper push, one upper pull, a single-leg exercise and a trunk exercise.',
      'Five or six exercises done with quality beat twelve done tired; add sets or weight over weeks, not more exercises.',
    ],
    reason: 'Pieces exist (am-patterns: pick by pattern; ts-power and ts-acceleration: fast work fresh and early; ts-conditioning: strength before running) but no lesson or concept teaches building a whole session, which fits "develop independence". Needs a curriculum decision: a new concept (e.g. "training-science.building-a-session") or a merge into am-patterns.',
    needsOwner: true,
  },
  'sc-reading-body': {
    decision: 'merge',
    concept: 'sleep.soreness-is-not-the-objective',
    target: 'ts-soreness',
    unique: [
      'Signals worth noticing: how you slept, how your legs feel on the stairs, mood, motivation, how warm-ups feel; patterns over a few days matter more than one bad morning.',
      'Tiredness that lasts days means more recovery (distinct from soreness and pain).',
      'Feeling flat in the morning often improves after a good warm-up; feeling worse as you warm up is a stronger signal to back off.',
    ],
    reason: 'Soreness vs pain is fully in ts-soreness; feelings vs devices in bs-trends. The warm-up test is a readiness rule of thumb with no source, and bs-trends promises "Campus never adds a new readiness rule"; it also sits next to pain text. Owner to decide: carry the warm-up test (hedged, as a thing to notice, not a rule), or drop it and retire.',
    needsOwner: true,
  },
  'sc-season-plan': {
    decision: 'migrate',
    unique: [
      'A year has phases: off-season (recover, then build), pre-season (get sport-ready), in-season (maintain and perform), post-season (rest and reflect).',
      'Games, tournaments, exams and holidays go in the calendar first; training fits around them.',
      'Every few weeks, look back: what worked, what didn\'t, how do you feel.',
    ],
    reason: 'No concept in the 156 covers the season\'s phases; ts-in-season covers only the taper and balance covers one plan for the week. Pairs with ts-off-season: owner to decide on one new concept (e.g. "training-science.the-season-has-phases") or merging the calendar-first idea into balance and the phases into ts-in-season.',
    needsOwner: true,
  },
  'sleep-power': {
    decision: 'merge',
    concept: 'sleep.sleep-is-an-opportunity',
    target: 'sr-how-much',
    unique: [
      'Athletes who sleep less tend to react slower, make more mistakes, get sick more and get injured more (CampusFact: teenage athletes sleeping under 8 hours had 1.7× the injury risk, Milewski et al., J Pediatr Orthop 2014).',
      'A dark, cool room helps.',
      'Avoid caffeine in the afternoon and evening.',
    ],
    reason: 'Hours (8–10), same schedule, screens and naps are covered by sr-how-much, sr-consistency, dg-sleep and sr-naps. Two calls for the owner: the injury-risk figure is an observational relative risk that the modern lesson\'s tone ("be wary of a fixed amount better") avoids, and it currently shows as a fact card; the caffeine line belongs to the caffeine concept, which is held for review.',
    needsOwner: true,
  },
  'specialise': {
    decision: 'merge',
    concept: 'long-term.opportunity-cost',
    target: 'balance',
    unique: [
      'Sports-medicine groups suggest young athletes avoid training their main sport year-round without breaks and keep weekly training hours roughly in line with their age.',
    ],
    reason: 'balance carries the AAP early-specialisation guidance and years the multi-sport history; "protect the fun" is ps-keep-it-fun. The hours-≤-age guide needs a checked source. The old CampusFact (1.81× overuse injuries, Bell et al., Pediatrics 2018) is injury content: carry it only with a claim record, or drop it.',
    needsOwner: false,
  },
  'sr-after-games': {
    decision: 'hold',
    unique: [
      'The next day, easy movement (a walk, an easy bike, mobility) usually feels better than complete rest; save hard training until you feel fresh.',
      'At tournaments, between games: rest in the shade, keep moving lightly, plan ahead.',
      'After a soccer match, soreness and muscle damage were still not fully back to normal at 72 h (CampusFact: Silva et al., Sports Med 2018).',
      'An easy cool-down, fluid, and a meal or snack with carbs and protein within a couple of hours (nutrition guidance).',
    ],
    reason: 'Its fuel and fluid timing is nutrition guidance, held for domain review everywhere else, so by the rule it is held. But most of it is plain recovery that sr-downshift (after a late game) and rest-days only partly cover. Owner to decide: hold as written, or rewrite without the fuel lines and merge the rest into rest-days.',
    needsOwner: true,
  },
  'sr-routine': {
    decision: 'merge',
    concept: 'sleep.sleep-regularity',
    target: 'sr-consistency',
    unique: [
      'Wind down in the last 30–60 minutes: dim lights, calm activities, the same order every night (shower, reading, calm music, packing tomorrow\'s bag).',
      'Cool, dark and quiet works best; keep the bed for sleep, not long phone sessions.',
      'If you can\'t sleep, don\'t lie there stressed: get up, do something calm in dim light, and go back when sleepy.',
    ],
    reason: 'The to-do list is in sr-night-before; wind-down options in sr-downshift; light and screens in dg-sleep. "Get up and come back when sleepy" is a technique from clinical insomnia care and sits uneasily next to sr-night-before ("your bed is for resting, whether sleep comes quickly or not"); no concept covers a bedtime routine. Owner to decide which message to keep and where.',
    needsOwner: true,
  },
  'technique-load': {
    decision: 'retire',
    concept: 'injury-anatomy.technique-feedback',
    target: 'feedback',
    unique: [],
    reason: 'Learn light, film and add load when it repeats → feedback; sudden spikes → ts-more-less ("coaches avoid big sudden jumps"); prevention programmes, whole programme regularly → tr-prevention-programs. Nothing left.',
    needsOwner: false,
  },
  'tr-how-fitness-fades': {
    decision: 'merge',
    concept: 'training-science.stimulus-recovery-adaptation',
    target: 'adaptation',
    unique: [
      'Power athletes who stopped lifting for 14 days changed squat by under 1 % and bench by under 2 %; only slow, lowering strength dropped (CampusFact: Hortobágyi et al., MSSE 1993).',
      'Endurance athletes who stopped training lost about 7 % aerobic fitness in three weeks and about 16 % by eight weeks, then held there, still above untrained people.',
      'Strength fades slowly, endurance faster; after a break ease in over a few sessions (ATHLE shortens the first two strength sessions after 14 days off).',
    ],
    reason: 'adaptation\'s "When training stops" (103 studies) gives the direction but not the time course or the strength-vs-endurance difference; ts-in-season covers "keep the intensity, cut the amount". Both small studies need source records (the endurance one is not named in the Swift text) before merging.',
    needsOwner: false,
  },
  'tr-more-than-one-sport': {
    decision: 'merge',
    concept: 'long-term.patience-and-time-horizons',
    target: 'years',
    unique: [
      'Across 6,096 athletes, 772 world-class: the best adults had played more sports as kids, started their main sport later and improved more slowly at first (CampusFact: Güllich et al., Perspect Psychol Sci 2022).',
      'Highly specialised young athletes had about 1.8 times the overuse injuries of those who mixed sports.',
      'A rough guide: weekly hours of organised sport at or under your age in years, and more free play than half of that.',
      'If you\'ve already chosen one sport: give your body other movement and plan real breaks from the one motion you repeat most.',
    ],
    reason: 'years already reports the larger meta-analysis (71 reports, 9,241 athletes) with the same finding, so the Güllich figures are a second source, not new knowledge. The overuse ratio and the hours guide need source records. The "already chosen" advice is new and useful. Whether multi-sport deserves its own concept is open, but years and balance hold it well enough.',
    needsOwner: false,
  },
  'ts-fatigue': {
    decision: 'merge',
    concept: 'sleep.rest-days-are-training-decisions',
    target: 'rest-days',
    unique: [
      'Short-term fatigue (during and right after training) usually resets with a night\'s sleep and food; accumulated fatigue builds over days or weeks when hard days stack up without enough recovery.',
      'Fatigue isn\'t only training: school stress, short sleep, travel and games draw from the same account.',
    ],
    reason: 'adaptation ("tired isn\'t better"), rest-days (overload plus recovery, ECSS/ACSM) and ps-burnout cover the consequences, but none names the two kinds of fatigue. "Not eating enough" stays out (nutrition).',
    needsOwner: false,
  },
  'ts-frequency': {
    decision: 'merge',
    concept: 'training-science.stimulus-recovery-adaptation',
    target: 'adaptation',
    unique: [
      'Leave at least a day between hard sessions for the same muscles.',
      'Power and speed: short, sharp exposures, always fresh.',
    ],
    reason: 'adaptation covers frequency research (22 studies: total work matters more than the number of sessions), tr-practice-counts that practice counts, ts-variation consistency. Don\'t carry "two or three strength sessions a week is enough for most": the planner gives experienced athletes 16+ up to six off-season gym days. The rest is covered.',
    needsOwner: false,
  },
  'ts-off-season': {
    decision: 'migrate',
    unique: [
      'After a long season, a couple of easy weeks first, staying active with things you enjoy.',
      'Then build: longer sessions, more sets, strength, power and fitness with real progression.',
      'Pick one or two goals (e.g. acceleration or strength) and build the off-season around them.',
      'As the season approaches, training gets more sport-like and less tiring so you arrive fresh.',
    ],
    reason: 'No concept covers the off-season or the year\'s phases (ts-in-season covers the taper only). Pairs with sc-season-plan: one owner decision for both. Note the focus cut removed a separate Off-season program feature; a lesson is learning, not that feature.',
    needsOwner: true,
  },
  'ts-relative-strength': {
    decision: 'hold',
    unique: [
      'Absolute strength is the total force you can make; relative strength is strength for your body weight, which drives jumping, sprinting, climbing and changing direction.',
      'As you grow, body weight changes too, so relative strength can dip during growth spurts; that is normal.',
      'Relative strength improves by getting stronger, not by trying to weigh less; for growing athletes, eating enough is part of getting stronger.',
    ],
    reason: 'Its third section is body-weight and eating guidance (nutrition domain, held elsewhere), so by the rule it is held. The first two ideas are plain training science that could go to ts-specificity and tr-growth-spurts. Owner to decide: hold, or rewrite without the weight lines (but the anti-diet sentence is protective, so dropping it has a cost too).',
    needsOwner: true,
  },
  'warm-up': {
    decision: 'migrate',
    unique: [
      'Four steps: raise heart rate and temperature, activate key muscles, move joints through full range, finish with a few fast, sport-like efforts.',
      'Move dynamically before training; long static holds right before sprinting or jumping can make you briefly slower, so save them for after training.',
      'Warm up for about 10–15 minutes before every session.',
      'CampusFact: 79 % of performance measures studied improved after a proper warm-up (Fradkin et al., JSCR 2010).',
    ],
    reason: 'tr-prevention-programs covers FIFA 11+ (whole programme, done regularly) and am-mobility-stability covers stretching vs injury, but nothing teaches how to warm up or static-before-sprint. No concept in the 156 covers it. Owner to decide: a new concept (e.g. "training-science.warming-up") or a merge into tr-prevention-programs. The static-stretch and 79 % claims need source records.',
    needsOwner: true,
  },
  'what-matters': {
    decision: 'merge',
    concept: 'training-science.testing-and-measurement-noise',
    target: 'ts-testing-noise',
    unique: [
      'Pick a few measures linked to your sport (a sprint, a jump, a key lift, how you feel each morning) rather than tracking everything.',
      'How hard and how long you trained (effort × minutes) is one of the most useful numbers.',
    ],
    reason: 'ts-testing-noise teaches trends over single days and fair repeats; healthy-data teaches dropping numbers that don\'t help; bs-recovery-strain explains minutes × effort (session RPE). Only "choose a few sport-linked measures" is new to ts-testing-noise. "Sudden load spikes are a warning sign" is in ts-more-less as a coaching rule; never turn it into a ratio or risk number.',
    needsOwner: false,
  },
};
