-- No data is changed or removed, and the version before this one runs against it unchanged.

-- The app's language, for the words of a push. Null = English.
ALTER TABLE "PushDevice" ADD COLUMN "language" TEXT;

-- A Watch workout is linked once per account, not once on the whole server.
DROP INDEX "Session_healthKitWorkoutId_key";
CREATE UNIQUE INDEX "Session_athleteId_healthKitWorkoutId_key" ON "Session"("athleteId", "healthKitWorkoutId");
