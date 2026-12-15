// Learning objectives for the body-signals subcategory (schema and rules: ../objectives.js).
// A wearable number is always one input read against the learner's own usual, never a verdict on the athlete.
const a = (item, method, rationale) => ({ item, method, rationale });

export const OBJECTIVES = [
  // what-hrv-measures
  {
    id: 'obj.body-signals.what-hrv-measures.variation-not-grade', concept: 'body-signals.what-hrv-measures', type: 'explain',
    statement: 'Explain that HRV describes the variation in time between heartbeats, and why a higher number than someone else’s is not a grade or a target.',
    purpose: 'HRV differs between healthy people for many reasons, so chasing a friend’s number can lead to needless changes in training.',
    material: ['bs-hrv'], claims: [], response: 'explanation',
    assessments: [
      a('bs-hrv#a', 'application', 'A friend with twice the HRV says to train less until it catches up; the learner picks “only your own trend means anything”.'),
      a('bs-hrv#retrieval', 'explanation', 'Asks why a friend’s larger HRV is not a target; the reveal names age, genes, device and method.'),
      a('body-signals.what-hrv-measures#transfer', 'transfer', 'Asks why a friend’s larger number is not a target, the between-people point of this objective.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.body-signals.what-hrv-measures.one-low-reading', concept: 'body-signals.what-hrv-measures', type: 'evaluate_decision',
    statement: 'Decide how to respond to one low HRV reading when you feel normal, treating it as one input next to how you feel.',
    purpose: 'Cancelling training over one reading, or ignoring how you feel in favour of the number, both misuse it.',
    material: ['bs-hrv'], claims: ['athle.claim.hrv-guided-training'], response: 'decision',
    assessments: [a('bs-hrv#b', 'application', 'One low night while feeling normal; the learner picks noting it, answering honestly and following the plan.')],
    revision: 1,
  },
  {
    id: 'obj.body-signals.what-hrv-measures.no-direction-verdict', concept: 'body-signals.what-hrv-measures', type: 'interpret_evidence',
    statement: 'Explain why research in endurance athletes linked both rises and falls in HRV with poor adaptation, so neither direction is a verdict on its own.',
    purpose: 'Reading higher as always better or lower as always bad turns a noisy signal into a judgement.',
    material: ['bs-hrv'], claims: ['athle.claim.hrv-direction-elite', 'athle.claim.hrv-guided-training'], response: 'explanation',
    assessments: [],
    revision: 1,
  },

  // your-usual-has-context
  {
    id: 'obj.body-signals.your-usual-has-context.comparable-readings', concept: 'body-signals.your-usual-has-context', type: 'interpret_evidence',
    statement: 'Check whether a reading is recent and comparable with your own earlier readings, same device, time and routine, before treating a change as a pattern.',
    purpose: 'One odd reading or a new watch can look like a change in the body when it is a change in the measurement.',
    material: ['bs-trends'], claims: ['athle.claim.wearable-accuracy'], response: 'explanation',
    assessments: [a('body-signals.your-usual-has-context#transfer', 'transfer', 'Asks what might change when measurement time or device changes, the comparability check this objective names.')],
    revision: 1,
  },

  // resting-heart-rate
  {
    id: 'obj.body-signals.resting-heart-rate.many-explanations', concept: 'body-signals.resting-heart-rate', type: 'explain',
    statement: 'Explain why one resting heart rate reading can’t explain a symptom on its own, since training, sleep, heat, stress or a cold can all move it.',
    purpose: 'Reading a diagnosis into one number causes needless worry or false reassurance.',
    material: ['bs-resting-hr'], claims: ['athle.claim.heart-rate-context'], response: 'explanation',
    assessments: [
      a('bs-resting-hr#a', 'application', 'A few beats up after a late game and late night; the learner picks noting likely reasons and seeing tomorrow over assuming illness.'),
      a('bs-resting-hr#retrieval', 'explanation', 'Asks why one reading shouldn’t explain every symptom; the reveal explains the many causes.'),
      a('body-signals.resting-heart-rate#transfer', 'transfer', 'Asks why a single reading should not explain every symptom, the core of this objective.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.body-signals.resting-heart-rate.symptoms-lead', concept: 'body-signals.resting-heart-rate', type: 'evaluate_decision',
    statement: 'Decide to stop training and get checked when symptoms like dizziness or a racing heart at rest appear, whatever the watch shows.',
    purpose: 'A reading that is only slightly up can make a worrying symptom seem minor.',
    material: ['bs-resting-hr'], claims: [], response: 'decision',
    assessments: [a('bs-resting-hr#b', 'application', 'Dizziness on standing and a racing heart at rest are added; the learner picks stopping and seeing a doctor over training on.')],
    revision: 1,
  },

  // missing-is-not-zero
  {
    id: 'obj.body-signals.missing-is-not-zero.distinct-states', concept: 'body-signals.missing-is-not-zero', type: 'compare',
    statement: 'Tell data that didn’t arrive, data that is out of date and data you didn’t share apart from a low reading.',
    purpose: 'Treating a gap as a bad night or a bad score makes the athlete worry about something that was never measured.',
    material: ['bs-trends'], claims: [], response: 'explanation',
    assessments: [a('body-signals.missing-is-not-zero#transfer', 'transfer', 'Asks what a chart should show when no sleep data arrived, which needs telling missing from low.')],
    revision: 1,
  },

  // sleep-stage-estimates
  {
    id: 'obj.body-signals.sleep-stage-estimates.estimate-not-measurement', concept: 'body-signals.sleep-stage-estimates', type: 'interpret_evidence',
    statement: 'Explain that a watch estimates sleep stages from movement and pulse while a sleep lab measures them from brain activity, and what lab comparisons found.',
    purpose: 'A deep-sleep bar looks like a measurement of the brain, and treating it as one gives a guess too much weight.',
    material: ['bs-sleep-stages'], claims: ['athle.claim.sleep-tracker-stages', 'athle.claim.wearable-accuracy'], response: 'explanation',
    assessments: [
      a('bs-sleep-stages#retrieval', 'explanation', 'Asks what remains unknown when the stage bar and feeling rested disagree; the reveal names the estimate’s accuracy.'),
      a('body-signals.sleep-stage-estimates#transfer', 'transfer', 'Asks what remains unknown when the watch shows little deep sleep but the learner feels rested.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.body-signals.sleep-stage-estimates.feel-rested', concept: 'body-signals.sleep-stage-estimates', type: 'evaluate_decision',
    statement: 'Decide how to act when a stage estimate and how you feel disagree, giving weight to your own honest answer and sleep time.',
    purpose: 'Skipping a session or buying a new tracker over a stage guess changes training for no good reason.',
    material: ['bs-sleep-stages'], claims: [], response: 'decision',
    assessments: [a('bs-sleep-stages#a', 'application', 'Little deep sleep shown but feeling rested; the learner picks answering honestly and training as planned.')],
    revision: 1,
  },

  // recovery-and-strain-labels
  {
    id: 'obj.body-signals.recovery-and-strain-labels.different-recipes', concept: 'body-signals.recovery-and-strain-labels', type: 'compare',
    statement: 'Explain why Recovery or Strain scores from different apps are different recipes that can’t be compared, converted or averaged.',
    purpose: 'Comparing a friend’s score with yours, or blending two trackers, produces a number that means nothing.',
    material: ['bs-recovery-strain'], claims: ['athle.claim.composite-scores-opaque'], response: 'explanation',
    assessments: [
      a('bs-recovery-strain#a', 'application', 'A friend’s 80 % versus ATHLE’s 55 %; the learner picks “different recipes on different bodies” over comparing or averaging.'),
      a('bs-recovery-strain#b', 'application', 'With a second tracker, the learner rejects combining scores because inputs, weights and windows differ.'),
      a('bs-recovery-strain#retrieval', 'explanation', 'Asks whether two brand scores can be averaged into one; the reveal explains the separate recipes.'),
      a('body-signals.recovery-and-strain-labels#transfer', 'transfer', 'Asks whether two brand scores can be averaged into an ATHLE score, the core of this objective.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.body-signals.recovery-and-strain-labels.what-a-score-describes', concept: 'body-signals.recovery-and-strain-labels', type: 'explain',
    statement: 'Explain what a Recovery score describes, this morning against your own usual, and what Strain describes, how much the day asked, and what neither can tell you.',
    purpose: 'Reading a score as a medical test or a grade for the day gives it a job it cannot do.',
    material: ['bs-recovery-strain'], claims: ['athle.claim.session-rpe-valid', 'athle.claim.subjective-measures-sensitive'], response: 'explanation',
    assessments: [],
    revision: 1,
  },
  {
    id: 'obj.body-signals.recovery-and-strain-labels.pain-overrides', concept: 'body-signals.recovery-and-strain-labels', type: 'evaluate_decision',
    statement: 'Decide that pain leads, stop and get checked, even when a score reads Recovered.',
    purpose: 'A good number can tempt an athlete to train through pain that needs checking.',
    material: ['bs-recovery-strain'], claims: [], response: 'decision',
    assessments: [a('bs-recovery-strain#c', 'application', 'Recovery 72 % but the knee hurts when jogging; the learner picks stopping and getting it checked over the number.')],
    revision: 1,
  },

  // feelings-and-devices-disagree
  {
    id: 'obj.body-signals.feelings-and-devices-disagree.pain-first', concept: 'body-signals.feelings-and-devices-disagree', type: 'evaluate_decision',
    statement: 'Decide which input comes first when how you feel and what a device shows disagree, with reported pain always taking the safety route.',
    purpose: 'Letting a watch overrule a pain report, or ignoring both, can turn a small problem into a bigger one.',
    material: ['bs-trends'], claims: [], response: 'decision',
    assessments: [
      a('bs-trends#a', 'application', 'One athlete has low HRV and feels fine, another reports pain with a normal watch; the learner puts the pain report first.'),
      a('body-signals.feelings-and-devices-disagree#transfer', 'transfer', 'Asks which input has safety priority when pain is reported, the rule this objective applies.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.body-signals.feelings-and-devices-disagree.different-measures', concept: 'body-signals.feelings-and-devices-disagree', type: 'explain',
    statement: 'Explain why a watch and how you feel can describe the same night differently, and why neither should simply be dismissed.',
    purpose: 'Knowing that each has limits lets an athlete use both in a check-in instead of trusting one blindly.',
    material: ['bs-trends'], claims: ['athle.claim.wearable-accuracy', 'athle.claim.hrv-guided-training'], response: 'explanation',
    assessments: [],
    revision: 1,
  },

  // turning-measurement-down
  {
    id: 'obj.body-signals.turning-measurement-down.worth-keeping', concept: 'body-signals.turning-measurement-down', type: 'evaluate_decision',
    statement: 'Decide whether a number is worth keeping: it helps a decision you care about, you roughly know what it measures, and it leaves you clearer.',
    purpose: 'A metric that never changes what you do but keeps you checking costs more than it gives.',
    material: ['healthy-data'], claims: [], response: 'short_answer',
    assessments: [
      a('healthy-data#retrieval', 'recall', 'Asks what would make a number worth keeping; the reveal gives the three conditions.'),
      a('body-signals.turning-measurement-down#transfer', 'transfer', 'Asks what would make a metric worth keeping in the learner’s routine, applied to their own numbers.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.body-signals.turning-measurement-down.look-less', concept: 'body-signals.turning-measurement-down', type: 'apply',
    statement: 'Choose to look at a number less often, or take a break from it, when checking leaves you more anxious, and talk to someone when the worry spreads.',
    purpose: 'Using a chart less is a reasonable decision, and the plan and check-in keep working without it.',
    material: ['healthy-data'], claims: ['athle.claim.orthosomnia-cases'], response: 'decision',
    assessments: [
      a('healthy-data#a', 'application', 'A low recovery number ruins the learner’s mood several times a day; they pick looking less often and keeping the check-in.'),
      a('healthy-data#b', 'application', 'Worry about tomorrow’s score keeps the learner awake; they pick a break from sleep numbers and talking to someone.'),
    ],
    revision: 1,
  },
  {
    id: 'obj.body-signals.turning-measurement-down.case-reports', concept: 'body-signals.turning-measurement-down', type: 'interpret_evidence',
    statement: 'Explain what three case reports of tracker worry can show, that it happens, and what they cannot show, how common it is.',
    purpose: 'Reading case reports honestly avoids both dismissing tracker worry and assuming everyone who tracks gets it.',
    material: ['healthy-data'], claims: ['athle.claim.orthosomnia-cases'], response: 'explanation',
    assessments: [],
    revision: 1,
  },
];
