-- The parent's email and page in the athlete's app language (#40, F012). Optional: older rows and older apps stay English.
ALTER TABLE "ConsentRequest" ADD COLUMN "language" TEXT;
