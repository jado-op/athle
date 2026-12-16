-- Admin operations: samples for the Server page and jobs the host runs.
-- CreateTable
CREATE TABLE "OpsSample" (
    "id" TEXT NOT NULL,
    "at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "kind" TEXT NOT NULL,
    "data" JSONB NOT NULL,

    CONSTRAINT "OpsSample_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "AdminJob" (
    "id" TEXT NOT NULL,
    "kind" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'queued',
    "requestedBy" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "startedAt" TIMESTAMP(3),
    "finishedAt" TIMESTAMP(3),
    "output" TEXT,

    CONSTRAINT "AdminJob_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "OpsSample_kind_at_idx" ON "OpsSample"("kind", "at");

-- CreateIndex
CREATE INDEX "AdminJob_status_createdAt_idx" ON "AdminJob"("status", "createdAt");

