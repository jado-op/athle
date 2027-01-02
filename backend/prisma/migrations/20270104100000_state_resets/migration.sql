-- Additive only: the version before this one runs against it unchanged.

-- CreateTable
CREATE TABLE "StateReset" (
    "athleteId" TEXT NOT NULL,
    "key" TEXT NOT NULL,
    "number" INTEGER NOT NULL,

    CONSTRAINT "StateReset_pkey" PRIMARY KEY ("athleteId","key")
);

-- AddForeignKey
ALTER TABLE "StateReset" ADD CONSTRAINT "StateReset_athleteId_fkey" FOREIGN KEY ("athleteId") REFERENCES "Athlete"("id") ON DELETE CASCADE ON UPDATE CASCADE;
