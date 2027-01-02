-- Additive only: the version before this one runs against it unchanged.

-- AlterTable
ALTER TABLE "Athlete" ADD COLUMN "signInsValidFrom" TIMESTAMP(3);

-- AlterTable
ALTER TABLE "PushDevice" ADD COLUMN "signInId" TEXT;

-- CreateTable
CREATE TABLE "SignIn" (
    "id" TEXT NOT NULL,
    "athleteId" TEXT NOT NULL,
    "kind" TEXT NOT NULL,
    "device" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "lastUsedOn" DATE NOT NULL,
    "expiresAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "SignIn_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "DeletionRecord" (
    "kind" TEXT NOT NULL,
    "idHash" TEXT NOT NULL,
    "at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "DeletionRecord_pkey" PRIMARY KEY ("kind","idHash")
);

-- CreateIndex
CREATE INDEX "SignIn_athleteId_idx" ON "SignIn"("athleteId");

-- CreateIndex
CREATE INDEX "DeletionRecord_at_idx" ON "DeletionRecord"("at");

-- AddForeignKey
ALTER TABLE "SignIn" ADD CONSTRAINT "SignIn_athleteId_fkey" FOREIGN KEY ("athleteId") REFERENCES "Athlete"("id") ON DELETE CASCADE ON UPDATE CASCADE;
