// Learning objectives for the digital subcategory (schema and rules: ../objectives.js).
const a = (item, method, rationale) => ({ item, method, rationale });

export const OBJECTIVES = [
  // attention-has-a-direction
  {
    id: 'obj.digital.attention-has-a-direction.task-and-cue', concept: 'digital.attention-has-a-direction', type: 'apply',
    statement: 'Name the task you mean to do in a given moment and the cue that competes with it, such as a feed during a study block.',
    purpose: 'Deciding what the phone’s job is in a moment comes before any change to how it is used.',
    material: ['dg-attention'], claims: [], response: 'short_answer',
    assessments: [a('digital.attention-has-a-direction#transfer', 'transfer', 'Asks what deserves the learner’s attention in their next short block, which needs naming the task first.')],
    revision: 1,
  },

  // notifications-and-friction
  {
    id: 'obj.digital.notifications-and-friction.sort-first', concept: 'digital.notifications-and-friction', type: 'apply',
    statement: 'Sort notifications into ones that must still reach you, ones that can wait for a break and ones that can go, before silencing anything.',
    purpose: 'Turning everything off can cut off a parent or coach who needs you, while leaving everything on keeps breaking focus.',
    material: ['dg-notifications'], claims: [], response: 'decision',
    assessments: [
      a('dg-notifications#a', 'application', 'Studying while a parent may change pickup, the learner picks letting that contact through and silencing the rest.'),
      a('dg-notifications#retrieval', 'recall', 'Asks which notifications can wait and which can’t; the reveal gives the three-way sort.'),
      a('digital.notifications-and-friction#transfer', 'transfer', 'Asks which notification can wait and which cannot, applied to the learner’s own phone.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.digital.notifications-and-friction.add-friction', concept: 'digital.notifications-and-friction', type: 'apply',
    statement: 'Add one extra step between you and a habit, like the phone in a bag, when picking it up has become automatic, without treating it as a willpower test.',
    purpose: 'Friction stops a buzz or a reflex from deciding for you without forbidding anything.',
    material: ['dg-notifications'], claims: [], response: 'decision',
    assessments: [a('dg-notifications#b', 'application', 'Still reaching for the phone without a buzz, the learner picks adding friction over blaming willpower or quitting.')],
    revision: 1,
  },
  {
    id: 'obj.digital.notifications-and-friction.ignored-buzz', concept: 'digital.notifications-and-friction', type: 'interpret_evidence',
    statement: 'Explain what a lab study of unanswered notifications suggests about a buzz you ignore, and what one lab task cannot show about practice or class.',
    purpose: 'Knowing that an ignored buzz can still pull attention makes sorting notifications worth the effort.',
    material: ['dg-notifications'], claims: ['athle.claim.notification-cost'], response: 'explanation',
    assessments: [],
    revision: 1,
  },

  // phone-free-practice-windows
  {
    id: 'obj.digital.phone-free-practice-windows.bounded-and-reachable', concept: 'digital.phone-free-practice-windows', type: 'apply',
    statement: 'Set a bounded phone-free window, for example from warm-up to cool-down, while staying reachable for the people who may need you.',
    purpose: 'A small window you can keep protects focus before a game without cutting off family or a teammate.',
    material: ['dg-before-games'], claims: ['athle.claim.phone-block-compliance'], response: 'decision',
    assessments: [
      a('dg-before-games#a', 'application', 'A brother may need a lift; the learner picks telling parents the window and allowing family calls over dropping it or switching off.'),
      a('dg-before-games#retrieval', 'recall', 'Asks how family or a teammate would reach the learner during the window; the reveal lists the options.'),
      a('digital.phone-free-practice-windows#transfer', 'transfer', 'Asks how a teammate would reach the learner in an emergency, the reachability part of the window.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.digital.phone-free-practice-windows.helpful-or-not', concept: 'digital.phone-free-practice-windows', type: 'compare',
    statement: 'Tell short, chosen phone use before a game apart from use that tends to follow you onto the field, and review afterwards whether a window helped.',
    purpose: 'Music or a family message can help, while reading about the game or arguing online tends to carry into play.',
    material: ['dg-before-games'], claims: [], response: 'explanation',
    assessments: [],
    revision: 1,
  },

  // social-comparison
  {
    id: 'obj.digital.social-comparison.what-a-clip-leaves-out', concept: 'digital.social-comparison', type: 'interpret_evidence',
    statement: 'List what a highlight clip leaves out, such as failed tries, editing, age, years of training and payment, before comparing it with your own training.',
    purpose: 'Comparing a selection of someone’s life with all of your own can push an athlete to overtrain or feel behind.',
    material: ['dg-comparison'], claims: [], response: 'short_answer',
    assessments: [
      a('dg-comparison#a', 'application', 'After a peer’s big-lift clip, the learner picks asking what isn’t in the clip over trying to match it by next month.'),
      a('dg-comparison#retrieval', 'recall', 'Asks what is missing from a perfect training clip; the reveal lists what was cut.'),
      a('digital.social-comparison#transfer', 'transfer', 'Asks what is missing from a perfect training clip, the selection idea on any clip.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.digital.social-comparison.useful-or-verdict', concept: 'digital.social-comparison', type: 'compare',
    statement: 'Tell comparison that teaches you something apart from comparison that becomes a verdict on your body, and choose what to keep in your feed.',
    purpose: 'Watching good technique can help, while accounts that leave you feeling wrong about your body cost more than they give.',
    material: ['dg-comparison'], claims: [], response: 'decision',
    assessments: [a('dg-comparison#b', 'application', 'An account always leaves the learner feeling bad about their body; they pick muting it over watching to toughen up.')],
    revision: 1,
  },
  {
    id: 'obj.digital.social-comparison.correlation-only', concept: 'digital.social-comparison', type: 'interpret_evidence',
    statement: 'Explain why a link between online upward comparison and lower wellbeing doesn’t show which one causes the other.',
    purpose: 'Reading the research honestly avoids both dismissing feelings and blaming every bad mood on a feed.',
    material: ['dg-comparison'], claims: ['athle.claim.upward-comparison-maladjustment'], response: 'explanation',
    assessments: [],
    revision: 1,
  },

  // the-bedtime-scroll
  {
    id: 'obj.digital.the-bedtime-scroll.three-levers', concept: 'digital.the-bedtime-scroll', type: 'compare',
    statement: 'Tell apart the three levers of late phone use, time, arousal and light, and say which one a change like night mode affects.',
    purpose: 'Night mode alone leaves the later bedtime and the switched-on mind unchanged.',
    material: ['dg-sleep'], claims: ['athle.claim.ereader-light-sleep'], response: 'short_answer',
    assessments: [
      a('dg-sleep#a', 'recognition', 'Night mode on but scrolling past midnight; the learner recognises that only the light lever changed.'),
      a('dg-sleep#retrieval', 'recall', 'Asks which part of an evening experiment is being changed; the reveal names the three levers.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.digital.the-bedtime-scroll.one-lever-experiment', concept: 'digital.the-bedtime-scroll', type: 'apply',
    statement: 'Design an evening experiment that changes one lever at a time while keeping useful phone jobs like calm music or an alarm.',
    purpose: 'Changing one thing at a time shows what actually helps an athlete’s sleep.',
    material: ['dg-sleep'], claims: [], response: 'decision',
    assessments: [
      a('dg-sleep#b', 'application', 'Using the phone for music and an alarm, the learner picks a stop time on everything else over changing everything at once.'),
      a('digital.the-bedtime-scroll#transfer', 'transfer', 'Asks which part of the evening experiment is actually being changed, the one-lever rule on the learner’s plan.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.digital.the-bedtime-scroll.what-studies-show', concept: 'digital.the-bedtime-scroll', type: 'interpret_evidence',
    statement: 'Explain what studies linking screens with shorter sleep can and cannot show, and why a lab light study doesn’t make light the whole story.',
    purpose: 'Believing blue light explains everything leads to fixes that miss the time and the arousal.',
    material: ['dg-sleep'], claims: ['athle.claim.screens-sleep-review', 'athle.claim.bedtime-device-sleep', 'athle.claim.ereader-light-sleep'], response: 'explanation',
    assessments: [],
    revision: 1,
  },

  // study-and-retrieval
  {
    id: 'obj.digital.study-and-retrieval.why-rereading-fools', concept: 'digital.study-and-retrieval', type: 'explain',
    statement: 'Explain why rereading can feel more effective than it is, and why a later test can favour recall even when rereading wins right away.',
    purpose: 'Busy athletes need study time that sticks, and the easy feeling of rereading can mislead them.',
    material: ['dg-study-recall'], claims: ['athle.claim.retrieval-delayed-recall'], response: 'explanation',
    assessments: [a('dg-study-recall#retrieval', 'explanation', 'Asks why rereading can feel more effective than it is, to be answered from memory in the learner’s words.')],
    revision: 1,
  },
  {
    id: 'obj.digital.study-and-retrieval.recall-block', concept: 'digital.study-and-retrieval', type: 'apply',
    statement: 'Use a short recall block, notes closed, write what you remember, then check the gaps, and keep going when recall feels hard.',
    purpose: 'A recall block fits a bus ride before practice and shows which parts still need work.',
    material: ['dg-study-recall'], claims: ['athle.claim.practice-testing-utility', 'athle.claim.testing-classroom'], response: 'decision',
    assessments: [
      a('dg-study-recall#a', 'application', 'With 20 minutes before a test, the learner picks closing the notes and recalling over rereading or highlighting.'),
      a('dg-study-recall#b', 'application', 'Recall goes badly; the learner picks checking the gaps and trying again over going back to rereading.'),
      a('digital.study-and-retrieval#transfer', 'transfer', 'Asks whether the learner can explain yesterday’s concept before opening the notes, a recall attempt on their own topic.'),
    ],
    revision: 1,
  },

  // multitasking-costs
  {
    id: 'obj.digital.multitasking-costs.compete-or-parallel', concept: 'digital.multitasking-costs', type: 'compare',
    statement: 'Tell two demanding tasks that compete for the same attention apart from pairs where one task barely needs attention.',
    purpose: 'Music on an easy jog is fine, while a message thread during a technique talk costs what the athlete was meant to learn.',
    material: ['dg-switching'], claims: [], response: 'explanation',
    assessments: [
      a('dg-switching#b', 'application', 'The learner judges that music on an easy recovery jog is not the same problem, since the jog needs little attention.'),
      a('dg-switching#retrieval', 'explanation', 'Asks why a technique talk and a message thread compete while music and a jog don’t, in the learner’s words.'),
      a('digital.multitasking-costs#transfer', 'transfer', 'Asks why a technique explanation and a message thread might compete, the competing-attention idea.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.digital.multitasking-costs.leave-it-for-the-break', concept: 'digital.multitasking-costs', type: 'evaluate_decision',
    statement: 'Decide to leave a message thread until a break when a coach explains something new, instead of trying to do both.',
    purpose: 'Divided attention can cost more in what is remembered later than it seems at the time.',
    material: ['dg-switching'], claims: ['athle.claim.divided-attention-lectures'], response: 'decision',
    assessments: [a('dg-switching#a', 'application', 'A group chat buzzes as a new set play is explained; the learner picks replying at the break over reading while listening.')],
    revision: 1,
  },
  {
    id: 'obj.digital.multitasking-costs.open-question', concept: 'digital.multitasking-costs', type: 'interpret_evidence',
    statement: 'Explain why it is still open whether heavy media multitasking changes attention in general, given that a larger study didn’t repeat earlier findings.',
    purpose: 'Telling a known cost of switching apart from an unsettled claim avoids scare stories about phones.',
    material: ['dg-switching'], claims: ['athle.claim.media-multitasking-mixed'], response: 'explanation',
    assessments: [],
    revision: 1,
  },

  // algorithmic-persuasion
  {
    id: 'obj.digital.algorithmic-persuasion.repetition-is-not-evidence', concept: 'digital.algorithmic-persuasion', type: 'identify_misconception',
    statement: 'Explain why seeing a claim many times makes it feel truer without making it independent evidence.',
    purpose: 'Feeds repeat what keeps people watching, so one untested claim can seem proven by sheer volume.',
    material: ['dg-feeds'], claims: ['athle.claim.repetition-truth'], response: 'explanation',
    assessments: [
      a('dg-feeds#retrieval', 'explanation', 'Asks whether repetition makes a claim independent evidence; the reveal explains one source copied many times.'),
      a('digital.algorithmic-persuasion#transfer', 'transfer', 'Asks whether seeing a claim repeatedly makes it independent evidence, the core of this objective.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.digital.algorithmic-persuasion.who-benefits', concept: 'digital.algorithmic-persuasion', type: 'interpret_evidence',
    statement: 'Check who benefits from a post, such as payment, gifts or a discount code, and what was tested, in whom, before acting on it.',
    purpose: 'Products spread among teammates through creators who may be paid, and the claim still needs its own evidence.',
    material: ['dg-feeds'], claims: ['athle.claim.influencer-disclosure'], response: 'decision',
    assessments: [a('dg-feeds#a', 'application', 'A liked creator’s drink with a discount code; the learner picks asking what was tested and who pays over trusting the buzz.')],
    revision: 1,
  },
  {
    id: 'obj.digital.algorithmic-persuasion.steer-the-feed', concept: 'digital.algorithmic-persuasion', type: 'apply',
    statement: 'Use controls such as “not interested”, unfollowing or searching for what you want to learn to change what a feed shows you.',
    purpose: 'A feed drifting towards extreme training videos can be steered rather than followed.',
    material: ['dg-feeds'], claims: [], response: 'decision',
    assessments: [a('dg-feeds#b', 'application', 'The feed shows ever more extreme training videos; the learner picks the platform controls over watching them all.')],
    revision: 1,
  },

  // online-conflict-and-abuse (held concept: maps only to held items and its own transfer)
  {
    id: 'obj.digital.online-conflict-and-abuse.safe-response', concept: 'digital.online-conflict-and-abuse', type: 'evaluate_decision',
    statement: 'Decide on a safe response to hostile or pressuring online contact: don’t reply or join in, use mute, block and report, and tell a trusted adult.',
    purpose: 'Group-chat mocking and strangers asking for secrets or photos can escalate, and replying usually gives them more.',
    material: ['dg-online-safety'], claims: [], response: 'decision',
    assessments: [
      a('dg-online-safety#a', 'application', 'Added to a chat mocking a teammate, the learner picks not joining in, checking on the teammate and leaving or reporting.'),
      a('dg-online-safety#b', 'application', 'A stranger claiming to scout asks for secrecy and photos; the learner picks stopping, blocking, reporting and telling an adult.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.digital.online-conflict-and-abuse.who-can-help', concept: 'digital.online-conflict-and-abuse', type: 'recall',
    statement: 'Name who could help when online contact feels threatening, and know that asking for help doesn’t require collecting proof.',
    purpose: 'Believing screenshots are needed first can keep someone from asking for help when it matters.',
    material: ['dg-online-safety'], claims: [], response: 'short_answer',
    assessments: [
      a('dg-online-safety#retrieval', 'recall', 'Asks who could help if online contact feels threatening; the reveal lists adults, platforms and emergency services.'),
      a('digital.online-conflict-and-abuse#transfer', 'transfer', 'Asks who could help if online contact feels threatening, the support list this objective names.'),
    ],
    revision: 1,
  },

  // a-personal-attention-experiment
  {
    id: 'obj.digital.a-personal-attention-experiment.one-small-change', concept: 'digital.a-personal-attention-experiment', type: 'apply',
    statement: 'Choose one small, bounded change to how you use your phone that keeps important people able to reach you.',
    purpose: 'A change you can keep and that doesn’t cut off family is more useful than a dramatic rule that lasts a day.',
    material: ['dg-attention', 'dg-intentional'], claims: [], response: 'decision',
    assessments: [a('dg-attention#a', 'application', 'Needing a family message while a feed distracts, the learner picks keeping that channel and moving the feed over a week-long lockaway.')],
    revision: 1,
  },
  {
    id: 'obj.digital.a-personal-attention-experiment.low-compliance', concept: 'digital.a-personal-attention-experiment', type: 'interpret_evidence',
    statement: 'Explain why low compliance in a demanding phone-block trial limits what it says about that change being useful for everyone.',
    purpose: 'If most people cannot keep a change, its results describe the few who could, which is a reason to start small.',
    material: ['dg-attention'], claims: ['athle.claim.phone-block-compliance', 'athle.claim.phone-block-installed'], response: 'explanation',
    assessments: [a('dg-attention#retrieval', 'explanation', 'Asks why low compliance limits conclusions about a demanding change, answered in the learner’s words.')],
    revision: 1,
  },
  {
    id: 'obj.digital.a-personal-attention-experiment.decide-the-test', concept: 'digital.a-personal-attention-experiment', type: 'evaluate_decision',
    statement: 'Decide in advance what result would make you keep, change or stop your experiment, and keep the right to stop.',
    purpose: 'Knowing the test beforehand turns a phone change into something you learn from, not a purity rule.',
    material: ['dg-attention', 'dg-intentional'], claims: [], response: 'short_answer',
    assessments: [a('digital.a-personal-attention-experiment#transfer', 'transfer', 'Asks what result would make the learner revise their first assumption, the advance test this objective names.')],
    revision: 1,
  },
];
