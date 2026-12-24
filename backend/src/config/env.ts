import "dotenv/config";

function parseIdentifiers(raw: string | undefined) {
  return (raw || "9999999999,admin@gigkaro.local")
    .split(",")
    .map((s) => s.trim().toLowerCase())
    .filter(Boolean);
}

function parseCorsOrigins(raw: string | undefined) {
  const configured = (raw || "http://127.0.0.1:3000")
    .split(",")
    .map((value) => value.trim())
    .filter(Boolean);
  const origins = new Set(configured);
  for (const origin of configured) {
    try {
      const url = new URL(origin);
      if (url.hostname === "localhost") {
        url.hostname = "127.0.0.1";
        origins.add(url.origin);
      } else if (url.hostname === "127.0.0.1") {
        url.hostname = "localhost";
        origins.add(url.origin);
      }
    } catch {
      // Keep the configured value even if it is not a URL.
    }
  }
  return [...origins];
}

export const env = {
  port: Number(process.env.PORT || 5000),
  mongoUri: process.env.MONGODB_URI || "mongodb://127.0.0.1:27017/gigkaro",
  jwtSecret: process.env.JWT_SECRET || "gigkaro-dev-secret",
  corsOrigin: process.env.CORS_ORIGIN || "http://127.0.0.1:3000",
  corsOrigins: parseCorsOrigins(process.env.CORS_ORIGIN),
  smsGupshupUserId: process.env.SMS_GUPSHUP_USERID || "",
  smsGupshupPassword: process.env.SMS_GUPSHUP_PASSWORD || "",
  smsGupshupUrl: (
    process.env.SMS_GUPSHUP_URL ||
    "https://enterprise.smsgupshup.com/GatewayAPI/rest"
  ).replace(/\/$/, ""),
  /** Optional master OTP accepted alongside the SMS code. Leave empty in production. */
  defaultOtp: (process.env.DEFAULT_OTP || "").trim(),
  adminIdentifiers: parseIdentifiers(process.env.ADMIN_IDENTIFIERS),
  adminEmail: (process.env.ADMIN_EMAIL || "").trim().toLowerCase(),
  adminPassword: process.env.ADMIN_PASSWORD || "",
  contactTo: process.env.CONTACT_TO || "info@gigkaro.in",
  gcsBucket: process.env.GCS_BUCKET || "",
  gcsProjectId: process.env.GCS_PROJECT_ID || "",
  gcsClientEmail: process.env.GCS_CLIENT_EMAIL || "",
  gcsPrivateKey: (process.env.GCS_PRIVATE_KEY || "").replace(/\\n/g, "\n"),
  metaGraphApiVersion: process.env.META_GRAPH_API_VERSION || "v21.0",
  whatsappPhoneNumberId: process.env.WHATSAPP_PHONE_NUMBER_ID || "",
  whatsappAccessToken: process.env.WHATSAPP_ACCESS_TOKEN || "",
  whatsappWabaId: process.env.WHATSAPP_WABA_ID || "",
  whatsappApplicationTemplate: process.env.WHATSAPP_APPLICATION_TEMPLATE || "",
  whatsappTemplateLanguage: process.env.WHATSAPP_TEMPLATE_LANGUAGE || "en_IN",
  whatsappNotifyTo: (process.env.WHATSAPP_NOTIFY_TO || "")
    .split(",")
    .map((s) => s.trim())
    .filter(Boolean),
  vahanBaseUrl: (process.env.VAHAN_BASE_URL || "https://pwa-jobfinder.vahan.co").replace(/\/$/, ""),
  vahanClientId: process.env.VAHAN_CLIENT_ID || "",
  vahanClientSecret: process.env.VAHAN_CLIENT_SECRET || "",
  vahanSourceId: process.env.VAHAN_SOURCE_ID || "",
  vahanSource: process.env.VAHAN_SOURCE || "mitra-leader",
  // Never fall back to CORS_ORIGIN (often localhost) — Indexing must hit prod.
  publicSiteOrigin: (
    process.env.PUBLIC_SITE_ORIGIN || "https://www.gigkaro.in"
  ).replace(/\/$/, ""),
  googleIndexingEnabled: /^(1|true|yes)$/i.test(
    process.env.GOOGLE_INDEXING_ENABLED || "",
  ),
  googleIndexingClientEmail: process.env.GOOGLE_INDEXING_CLIENT_EMAIL || "",
  googleIndexingPrivateKey: (process.env.GOOGLE_INDEXING_PRIVATE_KEY || "").replace(
    /\\n/g,
    "\n",
  ),
  /** In-process 3-slot IST freshness cron for existing Active jobs. */
  googleFreshnessEnabled: /^(1|true|yes)$/i.test(
    process.env.GOOGLE_FRESHNESS_ENABLED || "",
  ),
  /**
   * Activate Pending jobs with scheduledActivateAt during IST 09:00–20:00.
   * Default on; set JOB_PUBLISH_SCHEDULER_ENABLED=false to disable.
   */
  jobPublishSchedulerEnabled: !/^(0|false|no)$/i.test(
    process.env.JOB_PUBLISH_SCHEDULER_ENABLED || "true",
  ),
  googleIndexingBatchSize: Math.max(
    1,
    Math.min(100, Number(process.env.GOOGLE_INDEXING_BATCH_SIZE || 50) || 50),
  ),
  /**
   * Vercel deploy hook URL(s), comma-separated. When set, newly published jobs
   * wait for a frontend rebuild (so their page is prerendered and indexable)
   * before Google is notified.
   */
  vercelDeployHookUrls: (process.env.VERCEL_DEPLOY_HOOK_URL || "")
    .split(",")
    .map((url) => url.trim())
    .filter(Boolean),
  /** Minimum minutes between triggered frontend rebuilds. */
  siteRebuildIntervalMinutes: Math.max(
    15,
    Number(process.env.SITE_REBUILD_INTERVAL_MINUTES || 180) || 180,
  ),
  /** Minutes to wait after triggering a rebuild before notifying Google. */
  siteRebuildSettleMinutes: Math.max(
    5,
    Number(process.env.SITE_REBUILD_SETTLE_MINUTES || 40) || 40,
  ),
  /** Shared cap on Indexing API publishes per Google quota day (default quota is 200). */
  googleIndexingDailyLimit: Math.max(
    1,
    Number(process.env.GOOGLE_INDEXING_DAILY_LIMIT || 190) || 190,
  ),
  /** API key for client access to non-bike output candidates. */
  outputClientApiKey: (process.env.OUTPUT_CLIENT_API_KEY || "").trim(),
  /** Max client API requests per key per rolling minute (default 60). */
  outputClientRateLimitPerMin: Math.max(
    1,
    Math.min(120, Number(process.env.OUTPUT_CLIENT_RATE_LIMIT_PER_MIN || 60) || 60),
  ),
};

export function isAdminIdentifier(mobile?: string, email?: string) {
  const values = [
    mobile?.trim().toLowerCase(),
    email?.trim().toLowerCase(),
  ].filter(Boolean) as string[];
  return values.some((v) => env.adminIdentifiers.includes(v));
}
