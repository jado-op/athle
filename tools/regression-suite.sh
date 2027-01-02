#!/bin/sh
# The 40 serious bugs corrected in December 2026 (issue #44): is each one still away? docs/technical-excellence/REGRESSION.md
#
#   tools/regression-suite.sh [dir]              # default dir: /tmp/athle-regression. Needs Docker, Node and a built content/dist
#   tools/regression-suite.sh --read <dir>       # no run: only read the logs of an earlier run in <dir>
#
# Runs the whole engine harness and the one server test side by side, then prints one line per bug and test.
# A test counts as passed only when its own "passed" line is in this run's log. "Mac only", "no test" and "NOT FIXED" are
# never passes. NOT FIXED is known (see REGRESSION.md) and does not fail the run; close the bug, then put its test here.
# Exit: 0 all Linux tests passed, 1 one failed, was skipped or didn't run, or a run itself failed.
set -eu
REPO=$(cd "$(dirname "$0")/.." && pwd)
READ=0
[ "${1:-}" = "--read" ] && { READ=1; shift; }
DIR=${1:-/tmp/athle-regression}
mkdir -p "$DIR"
DIR=$(cd "$DIR" && pwd)
SERVER_TEST='teams: health is shared only with consent, with the coach and the athletic trainer'

if [ "$READ" = 0 ]; then
  [ -d "$REPO/content/dist" ] || { echo "content/dist is missing: cd content && npm ci && npm run build"; exit 1; }
  # Nothing from an earlier run may be read as this one's.
  rm -rf "$DIR/harness" "$DIR/harness.out" "$DIR/harness.status" "$DIR/server.log" "$DIR/server.status"
  ( s=0; "$REPO/tools/engine-harness.sh" "$DIR/harness" > "$DIR/harness.out" 2>&1 || s=$?; echo "$s" > "$DIR/harness.status" ) &
  ( s=0
    cd "$REPO/backend"
    if [ -d node_modules ]; then node --test --test-reporter=tap test/social.test.js > "$DIR/server.log" 2>&1 || s=$?
    else echo "backend/node_modules is missing: cd backend && npm ci" > "$DIR/server.log"; s=1; fi
    echo "$s" > "$DIR/server.status" ) &
  wait
fi

# The result of one harness test, from its own line in the log. Nothing there = it did not run.
harness() {
  hit=$(grep -E "^Test Case '$1' (passed|failed|skipped)" "$DIR/harness/log" 2>/dev/null | sed -E "s/^Test Case '[^']*' ([a-z]+).*/\1/" | sort -u | tr '\n' ' ')
  case "$hit" in
    "passed ") echo passed ;;
    *failed*) echo FAILED ;;
    *skipped*) echo SKIPPED ;;
    *) echo "DID NOT RUN" ;;
  esac
}
server() {
  if grep -F "ok " "$DIR/server.log" 2>/dev/null | grep -F -- "- $SERVER_TEST" | grep -q "^not ok"; then echo FAILED
  elif grep -F -- "- $SERVER_TEST" "$DIR/server.log" 2>/dev/null | grep -v "# SKIP" | grep -q "^ok"; then echo passed
  else echo "DID NOT RUN"; fi
}

# bug | where (linux, server, mac, none, open) | test. Name only tests of code the app really calls.
LIST=$(cat <<'EOF'
B001|linux|CorrectedBugsTests.testB001B002TheCheckInButtonAlwaysOpensTheCheckIn
B002|linux|CorrectedBugsTests.testB001B002TheCheckInButtonAlwaysOpensTheCheckIn
B016|none|read in the code: every change of the day's status is announced and redraws Home
B041|none|read in the code: a second setup is not opened when an athlete exists
B042|linux|SetupDraftTests.testEveryAnswerComesBackForTheSameAthleteOnly
B042|linux|SetupDraftTests.testADraftFromAnotherVersionStillOpens
B056|none|read in the code: the sleep question stays when Apple Health answers late
B058|linux|CheckInFlowTests.testUntickedPainGoesAndEarlierPainStays
B058|linux|CheckInFlowTests.testShownAreasAreTheWholeAnswer
B061|none|read in the code: skipping the evening keeps what was saved
B065|linux|CheckInFlowTests.testAMistapLeavesNothing
B065|linux|CheckInFlowTests.testPainFromElsewhereStays
B067|linux|CorrectedBugsTests.testB067IllnessOutranksGoodAnswers
B073|linux|CorrectedBugsTests.testB073TheLastSkippedExerciseCanStillBeDone
B073|linux|LiveQueueTests.testSkippedCanBeDoneAfterAll
B074|linux|CorrectedBugsTests.testB074ResumeKeepsTheRestOfTheWorkout
B074|linux|CorrectnessTests.testAWorkoutCarriedOnKeepsItsExercisesAndItsRealLength
B084|none|read in the code: a stop for an emergency shows no effort question
B090|linux|CorrectedBugsTests.testB090NoWorkoutStartsWhilePausedOrSick
B090|linux|TrainingGateTests.testIllnessStopsEverySourceButLeavesEasyMobility
B090|mac|SafetyGateTests.testOwnSharedCoachAndLibraryWorkoutsFollowTheSameAnswer
B091|mac|ProgressModelsTests.testASecondSportOnTheSameDayNeverReplacesTheFirst
B098|linux|PracticeLogDraftTests.testChangingTheMoodKeepsEverythingElse
B132|none|read in the code: the lesson colours follow light and dark
B150|linux|CorrectedBugsTests.testB150NothingOnTheDayLiftsAHeadInjuryPause
B150|mac|SafetyGateTests.testAHeadInjuryHoldsUntilItIsLiftedAndThenLetsGo
B151|none|read in the code: games stay while a linked calendar can't be read
B170|open|only announced: log out still deletes told and Health workouts. LogOutNoticeTests check a text the app never shows
B171|none|read in the code (AddSportSheet.save). DataKeepingTests checks SportChange, which the app never calls
B172|mac|AccountAndBackupTests.testTheWipeLeavesNothingBehind
B184|none|read in the code: X asks, a swipe down saves
B186|open|half fixed: a file now, but not everything in it. ExportFormatTests check DataExport, which the app never calls
B191|linux|TellSentenceTests.test08
B191|linux|TellSentenceTests.test02
B192|linux|TellSentenceTests.test13
B193|linux|TellSentenceTests.test02
B194|linux|TellSentenceTests.test13
B194|linux|TellSentenceTests.test16b
B195|linux|TellSentenceTests.test13
B196|linux|TellSentenceTests.test13
B197|linux|TellSentenceTests.test13
B198|linux|TellSentenceTests.test13
B203|linux|TellSentenceTests.test13
B216|none|read in the code; needs a real Watch: a tracked activity carries its own mark into Apple Health
B218|linux|TrainingGateTests.testPainSaidOnTheWatchCountsThereBeforeThePhoneAnswers
B218|linux|TrainingGateTests.testAHeadSaidOnTheWatchHoldsTheRunningWorkoutBeforeThePhoneAnswers
B218|mac|SafetyGateTests.testPainFromTheWatchIsFiledOnceAndAcknowledged
B233|none|read in the code: the Watch's Undo sits in the top bar
N074|linux|CorrectedBugsTests.testN074NoKindOfSessionPutsASoreKneeUnderABentLeg
N074|linux|PainFilterTests.testAStretchOnABentLegLoadsASoreKnee
F189|linux|CorrectedBugsTests.testF189PainWithoutAPlaceIsNeverDropped
N6|linux|TrainingGateTests.testNoStepUpOnAnyDayWhileTheAreaEasesBackIn
N6|linux|TrainingGateTests.testAfterTheRampTheStepHasToBeEarnedAgain
XS01|linux|HealthOutboxTests.testNotesWaitInOrderAndKeepTheirDay
XS01|linux|HealthOutboxTests.testWhatIsWorthTryingAgain
XS01|server|takes the note with its day, only with consent (backend/test/social.test.js)
EOF
)

passed=0; bad=0; mac=0; none=0; open=0
printf '%-5s %-12s %s\n' BUG RESULT TEST
while IFS='|' read -r bug where test; do
  case "$where" in
    linux) result=$(harness "$test") ;;
    server) result=$(server) ;;
    mac) result="Mac only" ;;
    none) result="no test" ;;
    open) result="NOT FIXED" ;;
    *) echo "unknown kind in the list: $where"; exit 1 ;;
  esac
  case "$result" in
    passed) passed=$((passed + 1)) ;;
    "Mac only") mac=$((mac + 1)) ;;
    "no test") none=$((none + 1)) ;;
    "NOT FIXED") open=$((open + 1)) ;;
    *) bad=$((bad + 1)) ;;
  esac
  printf '%-5s %-12s %s\n' "$bug" "$result" "$test"
done <<EOF
$LIST
EOF

h=$(cat "$DIR/harness.status" 2>/dev/null || echo "did not run")
s=$(cat "$DIR/server.status" 2>/dev/null || echo "did not run")
echo
echo "$(echo "$LIST" | cut -d'|' -f1 | sort -u | wc -l | tr -d ' ') bugs: $passed checks passed, $bad failed or did not run, $mac Mac only (not run here), $none without a test, $open known as not fixed."
echo "Whole harness: exit $h, $(grep -cE "^Test Case '.*' passed" "$DIR/harness/log" 2>/dev/null || true) tests passed. Server: exit $s. Logs: $DIR"
[ "$h" = 0 ] && [ "$s" = 0 ] && [ "$bad" = 0 ] || { grep -E "error:" "$DIR/harness/log" 2>/dev/null | sort -u | head -20; echo "NOT OK"; exit 1; }
echo "OK"
