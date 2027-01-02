#!/bin/sh
# Puts the app's Foundation-only engine sources (the V6 workout engine, gym
# planner, Campus, twin analysis...) into one Swift target directory, with the
# few app-only pieces stubbed. Used by tools/engine-harness.sh (links) and by
# the developer portal's server build (copies), so both compile exactly the
# same files.
#
#   tools/engine-sources.sh <target dir> [link|copy]
set -eu
REPO=${AOS_REPO:-$(cd "$(dirname "$0")/.." && pwd)}
SRC="$REPO/app/Shared/Sources"
DEST=$1
MODE=${2:-link}
mkdir -p "$DEST"
put() { if [ "$MODE" = copy ]; then cp "$1" "$2"; else ln -s "$1" "$2"; fi; }

for f in CatalogueModels ExerciseProfile ExerciseEligibility TrainingGate TrainingSpace SessionDuration SportDemands WorkoutEngine GymFocus DayChoice ConditioningEngine SessionBuilder PlanExplanation \
         CheckInPrefill PainAnswer PlanGenerator SeasonPhase TrainingExperience SeededGenerator Mindset ReflectionInsight TodayPlan MeLogic \
         CampusContent CampusQuiz CampusLibrary CampusLessonsSupplements CampusLessonsDigital CampusLessonsPsychology \
         CampusLessonsTraining CampusLessonsAnatomy CampusLessonsNutrition CampusLessonsSleep CampusLessonsSelfCoaching CampusLessonsBody CampusGrowth CampusLessonsResearch CampusPack CampusCatalog CampusGraph CampusAnswers CampusShort CampusCard CampusExtras LongReads \
         AcademyModels TwinAnalysis Performances AcademyStore SupportResources UsageCounts TellParser TellGuard TellSafety TellSpelling TellLexicon TellModelReader CompetitionCoach GameLine MuscleTraining SleepMath GameTime ProgressionEngine OpenWorkout WearableSignals HealthMetric HealthWidgetRegistry WorkoutTagging TwinWeek AthleteContext WorkoutVoice WeekBend TrainingCalendar PlanRecord PlanChanges TwinKnowledge PracticeRoutine HeartSignals TwinPage TwinAgent GoogleHealthModel TwinBand TwinChanges TwinReadings BodyScores LiveSet PushUps FoodLog Localization ContentLocalization WeekBalance SportLanguage ParentConsent PainReturn DistanceUnits ReminderTiming WeekReview WeekPlacement WeekDevelopment OptionalSessions ExerciseIntelligence TaperCalculator TaperApplier KnowledgeSystem ReadinessRule WhatsNew AppWords DayFacts NowCard PainDraft UnfinishedAnswers DetailLevel Hints ChangeToday FirstOpen HealthOutbox Adaptation GuestMerge ThreeWayMerge BackupDictionaries LogOutNotice SetupDraft WorkoutClock ExportFormat TwinDeletionKept StarterRules StrengthEffort LiveQueue WorkoutPage LiveWords WeightHelp ExerciseSteps BodyPage WatchBody WatchSessionMessage WidgetSnapshotModel DayCard TimeText TellPage SafetyHelper TwinLetter IntakeRounds WorkoutNote SetupPlan LivingWeek TellWeekdays TellLasting BuiltInPack HomeList GameClock PracticeLogDraft WinterIconOffer LoadCalculator LiftStanding NextSeason PlanComparison CalendarToday \
         Generated/Qualities Generated/Equipment Generated/AllSports Generated/AcademyContent Generated/Muscles Generated/TellLexiconBundled Generated/CampusPackContent; do
  put "$SRC/$f.swift" "$DEST/$(basename "$f").swift"
done
# Team group (#40): schedule counts, phone numbers on the emergency card.
put "$SRC/TeamWords.swift" "$DEST/TeamWords.swift"
# App-only lines stripped.
grep -v "KnowledgeReleaseStore" "$SRC/CatalogueStore.swift" > "$DEST/CatalogueStore.swift"
awk '/^\/\/\/ Today.s workouts with today.s pain/{exit} {print}' "$SRC/PainFilter.swift" > "$DEST/PainFilter.swift"
{ echo "import Foundation"; awk '/^public enum LessonPicker/,/^}/' "$SRC/CampusToday.swift"; } > "$DEST/LessonPicker.swift"
{
  echo "import Foundation"
  awk '/^public enum PainArea/,/^}/' "$SRC/DailyLoop.swift"
  awk '/^public enum PainLevel/,/^}/' "$SRC/DailyLoop.swift"
  awk '/^public struct PainReport: Codable/,/^}/' "$SRC/DailyLoop.swift"
  awk '/^public enum DayKey/,/^}/' "$SRC/ProgressModels.swift"
  awk '/^public struct PracticeLog: Codable/,/^}/' "$SRC/ProgressModels.swift"
  awk '/^public struct EveningSignal/,/^}/' "$SRC/DailyLoop.swift"
  awk '/^public enum ReadinessBand/,/^}/' "$SRC/AthleteModels.swift"
  awk '/^public struct Dose: Codable/,/^}/' "$SRC/AthleteModels.swift"
  awk '/^public struct CustomItem: Codable/,/^}/' "$SRC/PlanCustomization.swift"
  awk '/^public struct CustomWorkout: Codable/,/^}/' "$SRC/PlanCustomization.swift"
} > "$DEST/Shims.swift"

