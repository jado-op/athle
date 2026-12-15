// Learning objectives for the long-term subcategory (schema and rules: ../objectives.js).
const a = (item, method, rationale) => ({ item, method, rationale });

export const OBJECTIVES = [
  // your-future-self
  {
    id: 'obj.long-term.your-future-self.direction-and-action', concept: 'long-term.your-future-self', type: 'compare',
    statement: 'Tell a broad direction you care about apart from one specific next action you could take this week, leaving room to change either.',
    purpose: 'A distant ambition only shapes tomorrow once it is tied to something you can actually choose now.',
    material: ['sc-future-self'], claims: ['athle.claim.mcii-goal-attainment'], response: 'short_answer',
    assessments: [a('sc-future-self#retrieval', 'explanation', 'Asks the learner to state, from memory, how a direction differs from a next action; the reveal names both.')],
    revision: 1,
  },
  {
    id: 'obj.long-term.your-future-self.ambition-on-hard-days', concept: 'long-term.your-future-self', type: 'evaluate_decision',
    statement: 'Decide what a long-term ambition asks of you on a day when rest, a competition and schoolwork compete, without treating the ambition as a deadline.',
    purpose: 'Ambition that turns every hard day into a test leads either to extra load when tired or to giving up the goal.',
    material: ['sc-future-self'], claims: [], response: 'decision',
    assessments: [a('sc-future-self#a', 'application', 'The learner weighs an ambition against exhaustion and tomorrow’s competition, rejecting both an extra session and dropping the goal.')],
    revision: 1,
  },

  // values-before-borrowed-ambition
  {
    id: 'obj.long-term.values-before-borrowed-ambition.chosen-or-borrowed', concept: 'long-term.values-before-borrowed-ambition', type: 'compare',
    statement: 'Tell a goal you chose apart from one borrowed from what looks impressive, by asking whether it would still matter if nobody could see it.',
    purpose: 'Goals copied from a feed or a friend’s offer can pull training and choices away from what the athlete actually values.',
    material: ['sc-success', 'sc-future-self'], claims: ['athle.claim.autonomy-support'], response: 'short_answer',
    assessments: [
      a('sc-success#retrieval', 'recall', 'Asks for the question that separates a chosen goal from a borrowed one; the reveal gives it.'),
      a('sc-success#a', 'application', 'After a friend’s scholarship post, the learner picks checking whether that goal matters to them over copying it.'),
    ],
    revision: 1,
  },

  // motivation-changes
  {
    id: 'obj.long-term.motivation-changes.smallest-useful-action', concept: 'long-term.motivation-changes', type: 'apply',
    statement: 'Plan a full version, a shorter version and a smallest useful action for one habit, so the plan still works on a flat day.',
    purpose: 'Motivation rises and falls for everyone, and a plan that needs excitement stops working on ordinary days.',
    material: ['sc-low-energy', 'ps-motivation'], claims: [], response: 'decision',
    assessments: [
      a('sc-low-energy#a', 'application', 'On a flat but healthy morning the learner picks the smallest useful action over skipping in guilt or forcing a maximal session.'),
      a('sc-low-energy#retrieval', 'self_assessed', 'Asks the learner to name their own smallest useful action and compare it with the reveal; nothing is checked.'),
      a('long-term.motivation-changes#transfer', 'transfer', 'Asks for the smallest useful action on a low-energy day, which needs the three-version idea.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.long-term.motivation-changes.flat-or-unwell', concept: 'long-term.motivation-changes', type: 'compare',
    statement: 'Tell a flat mood that may lift once you start apart from signs that your body needs rest, such as illness after hard days.',
    purpose: 'Just starting helps with a passing mood but is the wrong answer when the body is ill or worn down.',
    material: ['sc-low-energy'], claims: [], response: 'decision',
    assessments: [a('sc-low-energy#b', 'application', 'Adds a sore throat and feeling hot to the flat morning; the learner must switch from warming up to resting and telling the app.')],
    revision: 1,
  },
  {
    id: 'obj.long-term.motivation-changes.no-fixed-habit-clock', concept: 'long-term.motivation-changes', type: 'interpret_evidence',
    statement: 'Explain what a small habit study can and cannot say about how long a habit takes, and why one missed day did not undo the process there.',
    purpose: 'Believing in a fixed number of days makes a slow habit or one miss feel like failure.',
    material: ['sc-low-energy'], claims: ['athle.claim.habit-automaticity'], response: 'explanation',
    assessments: [],
    revision: 1,
  },

  // discipline-without-punishment
  {
    id: 'obj.long-term.discipline-without-punishment.adapt-the-plan', concept: 'long-term.discipline-without-punishment', type: 'evaluate_decision',
    statement: 'Decide whether to keep, shrink or change a planned session when the day has changed, instead of finishing it at any cost or dropping everything.',
    purpose: 'Treating every plan as a promise to obey leads athletes to hide fatigue and train through what should change the plan.',
    material: ['sc-discipline'], claims: [], response: 'decision',
    assessments: [
      a('sc-discipline#a', 'application', 'With unusually tired legs, the learner picks telling the app over hiding it to finish the old session or cancelling the week.'),
      a('long-term.discipline-without-punishment#transfer', 'transfer', 'Asks when keeping the original plan would be the wrong decision, which needs judging a plan against a changed situation.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.long-term.discipline-without-punishment.purpose-of-less', concept: 'long-term.discipline-without-punishment', type: 'explain',
    statement: 'Explain how doing less on a given day can serve a serious goal, naming the purpose rather than just the permission.',
    purpose: 'Knowing why a lighter day helps lets an athlete adjust without feeling they lack discipline.',
    material: ['sc-discipline'], claims: [], response: 'explanation',
    assessments: [a('sc-discipline#retrieval', 'explanation', 'Asks for one case where less serves the goal and its purpose in the learner’s own words.')],
    revision: 1,
  },

  // if-then-plans
  {
    id: 'obj.long-term.if-then-plans.usable-plan', concept: 'long-term.if-then-plans', type: 'evaluate_decision',
    statement: 'Tell a usable if-then plan, a clear cue tied to a small practical action, apart from a vague promise or a punishing rule.',
    purpose: 'A sincere wish to improve changes nothing until it is tied to a moment the athlete will notice.',
    material: ['sc-wish-plan'], claims: [], response: 'choice',
    assessments: [
      a('sc-wish-plan#a', 'recognition', 'The learner picks the cue-and-action plan over “I will be disciplined” and a train-harder-when-anything-goes-wrong rule.'),
      a('sc-wish-plan#retrieval', 'explanation', 'Asks what makes a cue easy to recognise and what would make the action impractical, in the learner’s words.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.long-term.if-then-plans.write-a-cue', concept: 'long-term.if-then-plans', type: 'apply',
    statement: 'Write an if-then plan for one of your own goals that names exactly what will remind you to begin.',
    purpose: 'A plan only helps when its cue fits the athlete’s real day, not an ideal one.',
    material: ['sc-wish-plan'], claims: [], response: 'short_answer',
    assessments: [a('long-term.if-then-plans#transfer', 'transfer', 'Asks what exactly will remind the learner to begin, which needs a concrete cue for their own plan.')],
    revision: 1,
  },

  // wish-obstacle-plan
  {
    id: 'obj.long-term.wish-obstacle-plan.sort-the-obstacle', concept: 'long-term.wish-obstacle-plan', type: 'apply',
    statement: 'Connect a goal for the next week to a realistic obstacle and decide whether you can change it alone, need support, or should rethink the goal for now.',
    purpose: 'Many obstacles, like transport or a late practice, are not personal flaws, and some need another person to change them.',
    material: ['sc-wish-plan'], claims: ['athle.claim.mcii-goal-attainment'], response: 'short_answer',
    assessments: [a('long-term.wish-obstacle-plan#transfer', 'transfer', 'Asks which obstacle can be changed and which needs help, the sorting step of this objective.')],
    revision: 1,
  },
  {
    id: 'obj.long-term.wish-obstacle-plan.average-not-promise', concept: 'long-term.wish-obstacle-plan', type: 'interpret_evidence',
    statement: 'Explain what an average effect with a confidence interval, and a check suggesting it may be smaller, can and cannot promise about one person’s goal.',
    purpose: 'Reading research on plans as a guarantee sets athletes up to blame themselves when a plan does not work.',
    material: ['sc-wish-plan'], claims: ['athle.claim.mcii-goal-attainment', 'athle.claim.mcii-trim-and-fill'], response: 'explanation',
    assessments: [],
    revision: 1,
  },

  // environment-design
  {
    id: 'obj.long-term.environment-design.prepare-before', concept: 'long-term.environment-design', type: 'apply',
    statement: 'Prepare your surroundings before a hard moment, like kit by the door or the phone charging outside the bedroom, so a useful action takes less effort.',
    purpose: 'Most of the work of a tired day happens earlier, when the choice can still be made easy.',
    material: ['sc-low-energy', 'sc-discipline'], claims: [], response: 'short_answer',
    assessments: [a('long-term.environment-design#transfer', 'transfer', 'Asks what could be prepared before the difficult moment, which needs choosing a concrete change to surroundings.')],
    revision: 1,
  },
  {
    id: 'obj.long-term.environment-design.not-about-character', concept: 'long-term.environment-design', type: 'identify_misconception',
    statement: 'Correct the belief that making a choice easier through your surroundings is a trick for people with weak character.',
    purpose: 'Blaming character makes athletes give up on simple changes that help anyone when tired.',
    material: ['sc-low-energy'], claims: [], response: 'explanation',
    assessments: [],
    revision: 1,
  },

  // opportunity-cost
  {
    id: 'obj.long-term.opportunity-cost.name-the-cost', concept: 'long-term.opportunity-cost', type: 'evaluate_decision',
    statement: 'Name what each worthwhile option costs in sleep, school, rest or time with people, and choose with that cost in view.',
    purpose: 'Every yes to an extra session or camp takes something else, and naming it makes the choice the athlete’s own.',
    material: ['balance'], claims: [], response: 'decision',
    assessments: [
      a('balance#a', 'application', 'A camp clashes with a birthday and a test; the learner picks naming each option’s cost over yes-to-all or a reflex no.'),
      a('balance#retrieval', 'recall', 'Asks what a yes to an extra session says no to; the reveal names sleep, homework, rest and friends.'),
      a('long-term.opportunity-cost#transfer', 'transfer', 'Asks what the learner is saying no to when saying yes here, applied to a choice of their own.'),
    ],
    revision: 1,
  },

  // patience-and-time-horizons
  {
    id: 'obj.long-term.patience-and-time-horizons.wait-or-change', concept: 'long-term.patience-and-time-horizons', type: 'compare',
    statement: 'Tell slow progress that comes from learning, growth or a short stretch apart from a plan that needs revising, and say what would justify each.',
    purpose: 'Patience helps only when the plan is working; waiting on a plan that isn’t wastes months.',
    material: ['years'], claims: [], response: 'explanation',
    assessments: [
      a('years#retrieval', 'explanation', 'Asks what would justify waiting and what would justify changing the plan; the reveal lists both.'),
      a('long-term.patience-and-time-horizons#transfer', 'transfer', 'Asks for the evidence that would justify waiting versus changing, the same distinction on the learner’s own case.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.long-term.patience-and-time-horizons.early-results', concept: 'long-term.patience-and-time-horizons', type: 'interpret_evidence',
    statement: 'Explain why early results say less about later ones than they seem to, using what studies of junior and adult athletes did and did not show.',
    purpose: 'A teammate starting earlier can make a young athlete feel behind for good or train far too much to catch up.',
    material: ['years'], claims: ['athle.claim.junior-senior-opposite', 'athle.claim.youth-development'], response: 'explanation',
    assessments: [a('years#a', 'application', 'A same-age teammate already starts for seniors; the learner rejects “behind for good” and doubling training.')],
    revision: 1,
  },

  // a-lapse-is-information
  {
    id: 'obj.long-term.a-lapse-is-information.review-a-miss', concept: 'long-term.a-lapse-is-information', type: 'apply',
    statement: 'Review a missed session by asking which part of the plan was unrealistic, without treating one miss as proof of who you are.',
    purpose: 'Reading a miss as a broken identity leads to quitting, while reading it as information improves the next plan.',
    material: ['sc-discipline'], claims: [], response: 'short_answer',
    assessments: [a('long-term.a-lapse-is-information#transfer', 'transfer', 'Asks which part of the plan was unrealistic, the review step this objective describes.')],
    revision: 1,
  },

  // responsibility-and-limits
  {
    id: 'obj.long-term.responsibility-and-limits.three-circles', concept: 'long-term.responsibility-and-limits', type: 'compare',
    statement: 'Sort the parts of a situation into what is yours, what is shared with others and what is not yours to carry.',
    purpose: 'Owning everything, including a referee’s call or a schedule, quietly turns responsibility into blame.',
    material: ['sc-responsibility'], claims: [], response: 'short_answer',
    assessments: [
      a('sc-responsibility#retrieval', 'recall', 'Asks for one thing in the learner’s sport that is theirs, one shared and one not theirs.'),
      a('long-term.responsibility-and-limits#transfer', 'transfer', 'Asks which factor belongs to the system or another person, the outer circles of the sort.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.long-term.responsibility-and-limits.speak-up', concept: 'long-term.responsibility-and-limits', type: 'evaluate_decision',
    statement: 'Decide what is yours to do when someone else’s decision, like a schedule, collides with how you feel.',
    purpose: 'Saying nothing and pushing through, or skipping without a word, both leave a shared problem unsolved.',
    material: ['sc-responsibility'], claims: [], response: 'decision',
    assessments: [a('sc-responsibility#a', 'application', 'After a late exam night before a hard practice, the learner picks telling the coach and the app over pushing through or skipping silently.')],
    revision: 1,
  },

  // becoming-a-beginner
  {
    id: 'obj.long-term.becoming-a-beginner.ask-one-question', concept: 'long-term.becoming-a-beginner', type: 'apply',
    statement: 'Ask one specific question that makes your next attempt at an unfamiliar skill or drill clearer or safer.',
    purpose: 'Good athletes often hide being new, and copying others without a cue is how early mistakes become habits.',
    material: ['sc-beginner'], claims: [], response: 'decision',
    assessments: [
      a('sc-beginner#a', 'application', 'On a new team with an unknown drill, the learner picks one specific question over copying others or sitting out.'),
      a('long-term.becoming-a-beginner#transfer', 'transfer', 'Asks what question would make the next attempt safer or clearer, applied to the learner’s own situation.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.long-term.becoming-a-beginner.why-asking-helps', concept: 'long-term.becoming-a-beginner', type: 'explain',
    statement: 'Explain why asking early can make a beginner’s attempt safer when they cannot yet tell a good attempt from a poor one.',
    purpose: 'Seeing a question as a safety tool rather than a weakness makes it easier to ask.',
    material: ['sc-beginner'], claims: [], response: 'explanation',
    assessments: [a('sc-beginner#retrieval', 'explanation', 'Asks why a question can make an attempt safer; the reveal explains the cue that prevents a common mistake.')],
    revision: 1,
  },

  // learning-how-to-learn
  {
    id: 'obj.long-term.learning-how-to-learn.recall-beats-rereading', concept: 'long-term.learning-how-to-learn', type: 'explain',
    statement: 'Explain why reading something again feels like learning but is a weaker test than recalling it without looking.',
    purpose: 'Familiar notes or a familiar play sheet can hide gaps that only show up on the court or in the exam.',
    material: ['sc-learn-to-learn'], claims: ['athle.claim.practice-testing-utility', 'athle.claim.testing-classroom'], response: 'explanation',
    assessments: [a('sc-learn-to-learn#retrieval', 'explanation', 'Asks why rereading is a weaker test than recalling, to be answered in the learner’s words.')],
    revision: 1,
  },
  {
    id: 'obj.long-term.learning-how-to-learn.three-moves', concept: 'long-term.learning-how-to-learn', type: 'apply',
    statement: 'Use recall, explaining in your own words and a later revisit to keep a coach’s cue, a set play or a school topic.',
    purpose: 'The same three moves work for technique and for school, so time spent learning sticks.',
    material: ['sc-learn-to-learn'], claims: ['athle.claim.practice-testing-utility', 'athle.claim.self-explanation'], response: 'decision',
    assessments: [
      a('sc-learn-to-learn#a', 'application', 'Keeping Monday’s start cue until Thursday, the learner picks saying cue and reason from memory over rereading notes.'),
      a('sc-learn-to-learn#b', 'application', 'Remembering a cue but not why it helps, the learner picks asking what it should change, the explain move.'),
      a('long-term.learning-how-to-learn#transfer', 'transfer', 'Asks whether the learner can teach the idea in their own words, the explanation move on any topic.'),
    ],
    revision: 1,
  },

  // confidence-in-a-claim
  {
    id: 'obj.long-term.confidence-in-a-claim.not-proven', concept: 'long-term.confidence-in-a-claim', type: 'interpret_evidence',
    statement: 'Tell “not proven” apart from “proven not to work” and hold a view only as strongly as the evidence behind it.',
    purpose: 'Treating untested ideas as disproved, or confident ones as proved, leads to poor training and buying choices.',
    material: ['sc-read-claims'], claims: [], response: 'explanation',
    assessments: [
      a('sc-read-claims#retrieval', 'explanation', 'Its first part asks why “not proven” and “proven ineffective” differ; the reveal explains the difference.'),
      a('long-term.confidence-in-a-claim#transfer', 'transfer', 'Asks what would change the learner’s mind, which needs matching certainty to evidence.'),
    ],
    revision: 1,
  },

  // correlation-and-causation
  {
    id: 'obj.long-term.correlation-and-causation.other-explanation', concept: 'long-term.correlation-and-causation', type: 'interpret_evidence',
    statement: 'Name another explanation for a pattern, such as other changes in training or sleep, before concluding that one thing caused a result.',
    purpose: 'Products and routines are often sold on the success of people whose results had many other causes.',
    material: ['sc-read-claims'], claims: [], response: 'explanation',
    assessments: [a('long-term.correlation-and-causation#transfer', 'transfer', 'Asks whether owning a device causes success when successful athletes own it, which needs an alternative explanation.')],
    revision: 1,
  },

  // relative-and-absolute-effects
  {
    id: 'obj.long-term.relative-and-absolute-effects.both-numbers', concept: 'long-term.relative-and-absolute-effects', type: 'interpret_evidence',
    statement: 'Turn a relative claim like “cuts risk by half” into an absolute difference using a clearly labelled made-up baseline, and say what neither number shows.',
    purpose: 'A halved risk can mean one event in a hundred people, and adverts usually show only the bigger-sounding number.',
    material: ['sc-read-claims'], claims: [], response: 'explanation',
    assessments: [a('long-term.relative-and-absolute-effects#transfer', 'transfer', 'Asks which denominator is missing from an advert, the step that turns a relative claim into an absolute one.')],
    revision: 1,
  },

  // reading-a-study
  {
    id: 'obj.long-term.reading-a-study.five-questions', concept: 'long-term.reading-a-study', type: 'interpret_evidence',
    statement: 'Check who was studied, what was compared, what was measured and how uncertain the result is before applying a study to yourself.',
    purpose: 'A study in adults or on a lab marker is often presented as proof for teenage athletes’ performance.',
    material: ['sc-read-claims'], claims: [], response: 'decision',
    assessments: [
      a('sc-read-claims#a', 'application', 'An adult strength study is used to promise teen sprint speed; the learner asks what was tested, in whom and what was measured.'),
      a('sc-read-claims#b', 'recognition', 'A study in teen sprinters is added; the learner recognises that population and outcome now match the claim better.'),
      a('long-term.reading-a-study#transfer', 'transfer', 'Asks whether the study was actually about people like the learner, the population question on any study.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.long-term.reading-a-study.interval-not-range', concept: 'long-term.reading-a-study', type: 'interpret_evidence',
    statement: 'Explain why a confidence interval describes uncertainty about an average, not the range of results individual people got.',
    purpose: 'Reading an interval as everyone’s range makes an average effect look like a personal promise.',
    material: ['sc-read-claims'], claims: [], response: 'explanation',
    assessments: [a('sc-read-claims#retrieval', 'explanation', 'Its second part asks why a confidence interval isn’t the range of individual results; the reveal explains it.')],
    revision: 1,
  },

  // influencers-and-incentives
  {
    id: 'obj.long-term.influencers-and-incentives.three-threads', concept: 'long-term.influencers-and-incentives', type: 'interpret_evidence',
    statement: 'Separate a creator’s expertise, what they are selling and the evidence for a claim, and judge the claim mainly on the evidence.',
    purpose: 'Popularity, a great career and a confident voice arrive in one post, and none of them is evidence.',
    material: ['sc-influencers'], claims: ['athle.claim.influencer-credibility'], response: 'explanation',
    assessments: [
      a('sc-influencers#a', 'application', 'A popular creator promises doubled speed and links a paid plan; the learner picks asking about expertise, money and testing.'),
      a('sc-influencers#retrieval', 'recall', 'Asks what is being sold alongside the claim; the reveal lists paid posts, gifts, codes and own programmes.'),
      a('long-term.influencers-and-incentives#transfer', 'transfer', 'Asks what is being sold alongside a claim, the money thread, applied to any post the learner meets.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.long-term.influencers-and-incentives.missing-label', concept: 'long-term.influencers-and-incentives', type: 'interpret_evidence',
    statement: 'Explain why a missing “ad” label doesn’t prove there is no deal, and why money is a reason to check more carefully rather than a verdict.',
    purpose: 'Both trusting every unlabelled post and dismissing every sponsored one lead to wrong conclusions.',
    material: ['sc-influencers'], claims: ['athle.claim.influencer-disclosure'], response: 'explanation',
    assessments: [a('sc-influencers#b', 'application', 'A supplement post has no ad label; the learner rejects “so it is independent” and keeps checking the evidence.')],
    revision: 1,
  },

  // respectful-disagreement
  {
    id: 'obj.long-term.respectful-disagreement.ask-about-purpose', concept: 'long-term.respectful-disagreement', type: 'evaluate_decision',
    statement: 'Decide when and how to ask a coach what a drill is for, asking about its purpose rather than the coach’s authority.',
    purpose: 'Asking for reasons helps an athlete understand training without either blind obedience or open refusal.',
    material: ['sc-ask-why', 'coach'], claims: ['athle.claim.autonomy-support'], response: 'decision',
    assessments: [a('sc-ask-why#a', 'application', 'Facing a drill they think is outdated, the learner picks doing it unless it hurts and asking after practice.')],
    revision: 1,
  },
  {
    id: 'obj.long-term.respectful-disagreement.pain-first', concept: 'long-term.respectful-disagreement', type: 'apply',
    statement: 'Question a drill that hurts by stopping first, saying that it hurts, and asking about its purpose afterwards.',
    purpose: 'An athlete never needs to win an argument to protect their body.',
    material: ['sc-ask-why'], claims: [], response: 'short_answer',
    assessments: [
      a('sc-ask-why#retrieval', 'recall', 'Asks how to question a painful drill safely; the reveal gives stop, say it hurts, get checked, ask later.'),
      a('long-term.respectful-disagreement#transfer', 'transfer', 'Asks how to question a painful drill safely, the order this objective describes.'),
    ],
    revision: 1,
  },

  // changing-your-mind
  {
    id: 'obj.long-term.changing-your-mind.reason-or-pressure', concept: 'long-term.changing-your-mind', type: 'compare',
    statement: 'Tell changing your mind because a new fact or reason arrived apart from giving in to pressure, volume or tiredness.',
    purpose: 'Revising after better evidence is honest, while dropping a view because someone was loud is not.',
    material: ['sc-change-mind'], claims: [], response: 'explanation',
    assessments: [a('sc-change-mind#retrieval', 'explanation', 'Asks how changing your mind differs from giving in; the reveal gives the test of naming what changed.')],
    revision: 1,
  },
  {
    id: 'obj.long-term.changing-your-mind.decide-in-advance', concept: 'long-term.changing-your-mind', type: 'apply',
    statement: 'Say in advance what you would need to see before keeping or dropping a routine or plan.',
    purpose: 'Deciding the test beforehand keeps a few results or a teammate’s opinion from settling the question.',
    material: ['sc-change-mind'], claims: [], response: 'decision',
    assessments: [
      a('sc-change-mind#a', 'application', 'After mixed games and a teammate’s doubt, the learner picks keeping the routine and deciding what would judge it.'),
      a('long-term.changing-your-mind#transfer', 'transfer', 'Asks which new fact would alter the learner’s plan, naming the evidence in advance.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.long-term.changing-your-mind.when-evidence-shrinks', concept: 'long-term.changing-your-mind', type: 'interpret_evidence',
    statement: 'Explain how a check for selective publishing can shrink an effect that once looked clear, and why revising a view after that is a response to evidence.',
    purpose: 'Seeing researchers revise their own reading shows that changing a view is part of good thinking, not defeat.',
    material: ['sc-change-mind'], claims: ['athle.claim.self-controlled-naive', 'athle.claim.self-controlled-adjusted'], response: 'explanation',
    assessments: [],
    revision: 1,
  },

  // identity-beyond-sport
  {
    id: 'obj.long-term.identity-beyond-sport.name-roles', concept: 'long-term.identity-beyond-sport', type: 'apply',
    statement: 'Name roles, relationships and interests you have outside performance, including ordinary ones.',
    purpose: 'When a season pauses, other sources of connection and meaning keep one hard fact from becoming a verdict on the whole person.',
    material: ['ps-identity'], claims: [], response: 'short_answer',
    assessments: [a('long-term.identity-beyond-sport#transfer', 'transfer', 'Asks what would still matter if the season paused, which needs naming roles outside sport.')],
    revision: 1,
  },
  {
    id: 'obj.long-term.identity-beyond-sport.result-and-worth', concept: 'long-term.identity-beyond-sport', type: 'explain',
    statement: 'Explain how a result can matter for your goals without deciding what you are worth.',
    purpose: 'Tying worth to results makes every loss, injury or non-selection feel like a judgement of the person.',
    material: ['ps-identity'], claims: [], response: 'explanation',
    assessments: [a('ps-identity#retrieval', 'explanation', 'Asks how a result can be important without deciding worth, answered in the learner’s words.')],
    revision: 1,
  },

  // school-money-and-time
  {
    id: 'obj.long-term.school-money-and-time.one-view', concept: 'long-term.school-money-and-time', type: 'apply',
    statement: 'Put training, games, school and family plans in one view and raise a clash or a cost with your coach or family before the week fills up.',
    purpose: 'Exam weeks, travel and kit costs are easier to handle when spotted early and shared with the people who decide them.',
    material: ['balance'], claims: [], response: 'short_answer',
    assessments: [a('long-term.school-money-and-time#transfer', 'transfer', 'Asks which commitment needs a conversation before the week fills up, the early check this objective describes.')],
    revision: 1,
  },

  // transitions-and-endings
  {
    id: 'obj.long-term.transitions-and-endings.carry-forward', concept: 'long-term.transitions-and-endings', type: 'explain',
    statement: 'Explain what skills and relationships carry forward when you leave a team, a sport or an ambition.',
    purpose: 'Believing the years were wasted makes a reasonable change feel like failure.',
    material: ['sc-transitions'], claims: ['athle.claim.junior-senior-opposite'], response: 'short_answer',
    assessments: [
      a('sc-transitions#retrieval', 'recall', 'Asks for two things that would travel with the learner if they left their sport.'),
      a('long-term.transitions-and-endings#transfer', 'transfer', 'Asks what the learner might carry forward from an experience they leave.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.long-term.transitions-and-endings.support-a-decision', concept: 'long-term.transitions-and-endings', type: 'apply',
    statement: 'Respond to someone thinking about leaving a team by asking what is behind it and whether it could change, without pushing either way.',
    purpose: 'People step away for real reasons, and some of those reasons can change after a conversation.',
    material: ['sc-transitions'], claims: ['athle.claim.dropout-factors'], response: 'decision',
    assessments: [a('sc-transitions#a', 'application', 'A friend wants to quit but fears letting people down; the learner picks asking what is behind it over pressure or dismissal.')],
    revision: 1,
  },

  // your-own-definition-of-success
  {
    id: 'obj.long-term.your-own-definition-of-success.a-description', concept: 'long-term.your-own-definition-of-success', type: 'apply',
    statement: 'Write a description of what you want your sport to be like, covering skills, feelings, people and room in your life, rather than one result.',
    purpose: 'A definition that hangs on one outcome breaks with an injury or a lost game; a description can survive it.',
    material: ['sc-success'], claims: ['athle.claim.fun-determinants'], response: 'short_answer',
    assessments: [],
    revision: 1,
  },
];
