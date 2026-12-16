-- Admin alerts: the 24-hour report warning and web push to the people running ATHLE.
ALTER TABLE "Report" ADD COLUMN     "deadlineAlertAt" TIMESTAMP(3);

-- CreateTable
CREATE TABLE "AdminPushSub" (
    "endpoint" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "p256dh" TEXT NOT NULL,
    "auth" TEXT NOT NULL,
    "label" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "lastSentAt" TIMESTAMP(3),

    CONSTRAINT "AdminPushSub_pkey" PRIMARY KEY ("endpoint")
);

-- CreateIndex
CREATE INDEX "AdminPushSub_userId_idx" ON "AdminPushSub"("userId");

-- AddForeignKey
ALTER TABLE "AdminPushSub" ADD CONSTRAINT "AdminPushSub_userId_fkey" FOREIGN KEY ("userId") REFERENCES "AdminUser"("id") ON DELETE CASCADE ON UPDATE CASCADE;
