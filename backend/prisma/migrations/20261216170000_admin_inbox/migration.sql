-- Admin inbox: who took an item on, notes and sent replies.
ALTER TABLE "Report" ADD COLUMN     "assignedTo" TEXT;
ALTER TABLE "SupportMessage" ADD COLUMN     "assignedTo" TEXT;

-- CreateTable
CREATE TABLE "AdminNote" (
    "id" TEXT NOT NULL,
    "subjectType" TEXT NOT NULL,
    "subjectId" TEXT NOT NULL,
    "kind" TEXT NOT NULL DEFAULT 'note',
    "userId" TEXT,
    "name" TEXT NOT NULL,
    "text" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "AdminNote_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "AdminNote_subjectType_subjectId_idx" ON "AdminNote"("subjectType", "subjectId");
