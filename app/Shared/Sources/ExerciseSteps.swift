import Foundation

/// The short how-to for somebody's first time with an exercise (#40, CH05): at most three steps of at most eight words,
/// written by hand from the exercise's own instructions, never cut by a machine (that would lose "then the other side").
/// `content/test/exercise-steps.test.js` checks length, count and that every exercise exists. An exercise without an entry
/// shows its first cue and "New to you? See how it works". Which ones come first was counted, not guessed: 720 simulated
/// starting-level athletes over their first 14 days (all 60 sports, gym, home and no equipment).
public enum ExerciseSteps {
    public static func steps(_ slug: String) -> [String]? { table[slug] }

    /// At most four steps, the rest behind "Show all". One side at a time: all of them, so the step about the other side is
    /// never the one that is hidden.
    public static func visible(_ all: [String], perSide: Bool) -> [String] { perSide ? all : Array(all.prefix(4)) }

    /// Dumbbells in both hands: "each hand", "take the lightest pair". Every other dumbbell exercise uses one.
    static let pairs: Set<String> = [
        "competitive-spirit-base-press-strength", "weighted-jump-squat", "step-up", "reverse-lunge", "dumbbell-bench-press",
        "overhead-press-dumbbell", "dumbbell-curl", "bent-knee-calf-raise", "clean-pull-dumbbell", "dumbbell-incline-press",
        "reverse-fly-dumbbell", "trap-bar-deadlift-dumbbell", "bench-press-dumbbell", "barbell-front-squat-dumbbell",
        "romanian-deadlift-dumbbell", "reverse-lunge-eccentric", "reverse-lunge-explosive", "dumbbell-bench-press-eccentric",
        "dumbbell-bench-press-explosive", "overhead-press-dumbbell-eccentric", "overhead-press-dumbbell-explosive",
        "dumbbell-curl-eccentric", "dumbbell-curl-explosive", "push-press-dumbbell", "powerlifting-dumbbell-floor-press",
        "farmers-carry", "overhead-press-dumbbell-isometric",
    ]

    static let table: [String: [String]] = [
        // Warm-up and stretches
        "hip-circles-standing": ["Stand on one leg. Hold a wall.", "Draw big, slow circles with your knee.", "Then the other way, then the other leg."],
        "mobility-flow-series": ["Step into a long lunge. Stay a moment.", "Sit into a deep squat. Stay a moment.", "Fold forward. Then do the other side."],
        "worlds-greatest-stretch": ["Take a long step into a lunge.", "Elbow down, then reach that arm up.", "Straighten the front leg. Then the other side."],
        "scapular-wall-slide": ["Back, head and arms against a wall.", "Slide your arms up the wall.", "Slide them back down slowly."],
        "deep-squat-hold": ["Feet shoulder-width apart, toes slightly out.", "Squat as deep as your heels allow.", "Stay there. Push your knees out gently."],
        "pigeon-stretch": ["Start on your hands and knees.", "Bring one knee forward, other leg long behind.", "Lean forward and breathe. Then the other side."],
        "90-90-hip-switch": ["Sit down. Bend both knees to one side.", "Turn both knees to the other side.", "Sit tall and go slowly."],
        "couch-stretch": ["Kneel with one shin against a wall.", "Other foot in front. Lift your chest.", "Breathe. Then the other side."],
        "serratus-wall-slide": ["Forearms on a foam roller at the wall.", "Roll it up. Push gently into it.", "Lift your hands off, then roll down."],
        "barbell-overhead-squat-pvc": ["Hold the stick overhead with wide hands.", "Squat down. The stick stays above your feet.", "Stand back up slowly."],
        "breathing-90-90": ["Lie down with your feet on a wall.", "Breathe in through your nose.", "Breathe all the way out through your mouth."],
        "acceleration-march": ["Stand tall and lean slightly forward.", "March. Lift each knee to your hip.", "Push each foot down under your hip."],
        "acceleration-wall-drill": ["Lean into a wall with straight arms.", "Lift one knee to your hip.", "Switch legs fast. Keep your body straight."],
        "bear-crawl-forward": ["Hands and feet down, knees just off the floor.", "Move one hand and the other foot.", "Keep your knees low and your back flat."],
        "bear-crawl-hold": ["Hands under your shoulders, knees under your hips.", "Lift your knees just off the floor.", "Stay there. Keep your back flat."],
        "drop-squat": ["Stand tall with your arms up.", "Drop fast into a small squat.", "Freeze. Then stand back up."],
        "lateral-band-walk": ["Band around your legs. Bend your knees slightly.", "Step sideways. Keep the band tight.", "Then go back the other way."],
        "clamshell": ["Lie on your side, band above your knees.", "Feet together. Open the top knee.", "Close it slowly. Then the other side."],
        "bird-dog": ["Start on your hands and knees.", "Reach one arm and the other leg out.", "Hold 2 seconds. Then switch."],
        "cat-camel": ["Start on your hands and knees.", "Round your back up slowly.", "Then let it sink down. Keep breathing."],

        // Core
        "plank-shoulder-tap": ["Start at the top of a push-up.", "Touch one shoulder with the other hand.", "Switch hands. Keep your hips still."],
        "superman-hold": ["Lie face down with your arms overhead.", "Lift arms, chest and legs a little.", "Stay there and keep breathing."],
        "sit-up": ["Lie down, knees bent, arms on your chest.", "Curl up until you sit tall.", "Go back down slowly."],
        "pallof-press": ["Stand sideways to the band.", "Hold it at your chest with both hands.", "Push it straight out. Don't let it turn you."],
        "pallof-press-eccentric": ["Stand sideways to the band.", "Push it straight out from your chest.", "Bring it back very slowly. Don't turn."],
        "pallof-hold-split-stance": ["Stand sideways to the band, one foot forward.", "Push the band out and hold it there.", "Don't let it turn you. Then switch sides."],
        "side-plank": ["Lie on your side, elbow under your shoulder.", "Lift your hips. Make a straight line.", "Hold it. Then the other side."],
        "dead-bug": ["Lie down. Arms up, knees above your hips.", "Lower one arm and the other leg.", "Come back. Then the other side."],
        "adductor-squeeze": ["Lie down with a ball between your knees.", "Squeeze it for 5 seconds.", "Let go and do it again."],

        // Push
        "push-up": ["Hands a bit wider than your shoulders.", "Lower your chest. Keep your body straight.", "Push back up."],
        "pike-push-up": ["Hands and feet down, hips up high.", "Bend your elbows. Lower your head.", "Push back up."],
        "plyo-push-up": ["Start at the top of a push-up.", "Go down, then push up fast.", "Hands leave the floor. Land with soft elbows."],
        "dumbbell-bench-press": ["Lie on the bench, one dumbbell per hand.", "Lower them to the sides of your chest.", "Push them back up."],
        "overhead-press-dumbbell": ["Stand tall, dumbbells at your shoulders.", "Push them straight up.", "Lower them slowly to your shoulders."],
        "overhead-press-dumbbell-eccentric": ["Stand tall, dumbbells at your shoulders.", "Push them straight up.", "Lower them very slowly."],
        "overhead-press-dumbbell-band": ["Stand on the band, ends at your shoulders.", "Push your hands straight up.", "Lower them slowly to your shoulders."],

        // Pull
        "dumbbell-row": ["One knee and one hand on the bench.", "Pull the dumbbell to your hip.", "Lower it slowly. Then the other side."],
        "dumbbell-row-band": ["Face the band, one end in each hand.", "Pull your hands to your ribs.", "Go back until your arms are straight."],
        "lat-pulldown": ["Sit down with your thighs under the pad.", "Pull the bar to the top of your chest.", "Let it rise slowly."],
        "seated-cable-row": ["Sit tall with the handle in both hands.", "Pull it to your lower ribs.", "Go back slowly. Keep your back straight."],
        "seated-cable-row-band": ["Sit tall and face the band.", "Pull your hands to your lower ribs.", "Go back slowly. Keep your back straight."],
        "face-pull": ["Hold the band at head height.", "Pull it to your face, hands apart.", "Go back slowly."],
        "band-pull-apart": ["Hold the band in front of you.", "Pull it apart with straight arms.", "Go back slowly."],
        "band-assisted-pull-up": ["Put one foot or knee in the band.", "Pull until your chin is over the bar.", "Lower yourself slowly."],
        "chin-up": ["Hang from the bar, palms facing you.", "Pull until your chin is over the bar.", "Lower yourself until your arms are straight."],
        "chin-up-eccentric": ["Hang from the bar, palms facing you.", "Pull until your chin is over the bar.", "Lower yourself very slowly."],
        "pull-up": ["Hang from the bar, palms facing away.", "Pull until your chin is over the bar.", "Lower yourself until your arms are straight."],
        "reverse-fly-dumbbell": ["Lean forward with a flat back.", "Lift both dumbbells out to the sides.", "Lower them slowly."],
        "prone-i-raise": ["Lie face down, arms overhead, thumbs up.", "Lift your arms a little. Hold 2 seconds.", "Do it again with your arms in a Y."],
        "prone-y-t-w-raise": ["Lie face down with your arms in front.", "Lift your arms in a Y, then a T.", "Then a W. Hold each one briefly."],
        "prone-y-t-w-raise-eccentric": ["Lie face down with your arms in front.", "Lift your arms in a Y, then a T.", "Then a W. Lower them slowly each time."],
        "prone-y-t-w-raise-isometric": ["Lie face down with your arms in front.", "Lift your arms in a Y and hold.", "Then hold a T, then a W."],

        // Legs and hips
        "goblet-squat-bodyweight": ["Feet shoulder-width apart.", "Squat down. Heels stay on the floor.", "Stand back up."],
        "trap-bar-deadlift-bodyweight": ["Feet shoulder-width apart, arms at your sides.", "Sit back and down. Keep your chest up.", "Stand back up."],
        "goblet-squat": ["Hold it at your chest.", "Squat down. Chest up.", "Stand back up."],
        "split-squat": ["Take a long step and stay there.", "Lower your back knee toward the floor.", "Push back up. Then the other leg."],
        "single-leg-glute-bridge": ["Lie down, one foot flat, other leg up.", "Push your hips up. Hold one second.", "Lower slowly. Then the other leg."],
        "single-leg-rdl": ["Stand on one leg, knee slightly bent.", "Lean forward. Free leg goes straight back.", "Come back up. Then the other leg."],
        "trap-bar-deadlift": ["Stand inside the bar. Grip the handles.", "Chest up, back flat. Stand up.", "Lower it slowly the same way."],
        "trap-bar-deadlift-dumbbell": ["Stand between the dumbbells. Bend and grip them.", "Chest up, back flat. Stand up.", "Lower them slowly the same way."],
        "hip-thrust": ["Upper back on the bench, bar on your hips.", "Push your hips up. Hold one second.", "Lower slowly."],
        "eccentric-step-down": ["Stand on a step with one leg.", "Lower slowly until the other heel touches.", "Push back up. Then the other leg."],
        "single-leg-balance-reach": ["Stand on one leg, knee slightly bent.", "Reach the other foot front, side and back.", "Then the other leg."],
        "orienteering-single-leg-balance-reach": ["Stand on one leg, knee slightly bent.", "Reach the other foot front, side and back.", "Then the other leg."],
        "single-leg-balance-eyes-closed": ["Stand on one leg next to a wall.", "Close your eyes and stay still.", "Then the other leg."],
        "hip-airplane": ["Stand on one leg and lean forward.", "Turn your hips open, then closed.", "Go slowly. Then the other leg."],
        "bodyweight-squat": ["Feet shoulder-width apart.", "Squat down. Heels stay on the floor.", "Stand back up."],
        "hip-thrust-bodyweight": ["Upper back on a bench or sofa.", "Push your hips up. Hold one second.", "Lower slowly."],

        // Landing, jumping, running, throwing
        "drop-landing-stick": ["Stand on a low step.", "Step off. Land on both feet.", "Bend your knees and stand still 2 seconds."],
        "deceleration-drop-stick": ["Run three fast steps.", "Stop within two steps.", "Stand still for 2 seconds."],
        "lateral-hop-to-stick": ["Stand on one leg next to a line.", "Hop sideways. Land on the same leg.", "Stand still 2 seconds. Later the other leg."],
        "pro-agility-plant-hold": ["Jog to a cone.", "Stop hard on your outside foot. Hold 2 seconds.", "Push off the other way."],
        "continuous-easy-run": ["Pick a flat, safe way.", "Run slowly enough to talk.", "Keep the same speed."],
        "med-ball-rotational-throw": ["Stand sideways to a wall, ball at your hip.", "Turn away, then turn back and throw.", "Catch it. Later the other side."],
        "med-ball-shotput-throw": ["Stand sideways to a wall, ball at your shoulder.", "Turn from your back foot. Push the ball.", "Catch it. Later the other side."],
        "med-ball-scoop-toss": ["Stand sideways to a wall, ball at your hip.", "Turn your hips and throw from below.", "Catch it. Later the other side."],
        "medball-side-toss-lateral-step": ["Stand sideways to a wall with the ball.", "Step behind with your back foot. Throw.", "Catch it. Later the other side."],
        "farmers-carry": ["Pick up one dumbbell in each hand.", "Walk tall, shoulders back.", "Put them down slowly."],
    ]
}
