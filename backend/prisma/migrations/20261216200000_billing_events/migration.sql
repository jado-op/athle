-- CreateTable
CREATE TABLE "BillingEvent" (
    "id" TEXT NOT NULL,
    "uuid" TEXT NOT NULL,
    "at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "signedAt" TIMESTAMP(3) NOT NULL,
    "type" TEXT NOT NULL,
    "subtype" TEXT,
    "environment" TEXT NOT NULL,
    "product" TEXT,
    "offer" TEXT,
    "price" INTEGER,
    "currency" TEXT,
    "storefront" TEXT,
    "expiresAt" TIMESTAMP(3),
    "autoRenew" BOOLEAN,
    "chain" TEXT,

    CONSTRAINT "BillingEvent_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "BillingEvent_uuid_key" ON "BillingEvent"("uuid");

-- CreateIndex
CREATE INDEX "BillingEvent_signedAt_idx" ON "BillingEvent"("signedAt");

-- CreateIndex
CREATE INDEX "BillingEvent_chain_signedAt_idx" ON "BillingEvent"("chain", "signedAt");
