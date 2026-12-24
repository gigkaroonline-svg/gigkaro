import { env } from "../config/env.js";
import { Job } from "../models/Job.js";
import {
  indexStatusFor,
  indexingQuotaUsage,
  notifyGoogleJobUrl,
  type IndexingResult,
} from "../utils/googleIndexing.js";

const MS_DAY = 24 * 60 * 60 * 1000;
const RETRY_BATCH = 10;

export async function recordIndexResult(
  jobId: unknown,
  result: IndexingResult,
) {
  await Job.updateOne(
    { _id: jobId },
    {
      $set: {
        lastIndexedAt: new Date(),
        lastIndexStatus: indexStatusFor(result),
        lastIndexError: result.error || "",
      },
    },
  );
}

/**
 * Quota to hold back for scheduled publishes, scheduled expiries and
 * deferred retries in the next 24h, so freshness re-notifies never starve them.
 */
export async function highPriorityReserve(now = new Date()) {
  const horizon = new Date(now.getTime() + MS_DAY);
  const [publishing, expiring, deferred] = await Promise.all([
    Job.countDocuments({
      status: "Pending approval",
      scheduledActivateAt: { $ne: null, $lte: horizon },
    }),
    Job.countDocuments({
      status: "Active",
      scheduledExpireAt: { $ne: null, $lte: horizon },
    }),
    Job.countDocuments({
      lastIndexStatus: { $in: ["deferred", "waiting-build"] },
      status: { $in: ["Active", "Expired"] },
    }),
  ]);
  return publishing + expiring + deferred;
}

/** Usage ceiling for low-priority (freshness) notifies today. */
export async function lowPriorityCeiling(now = new Date()) {
  const reserve = await highPriorityReserve(now);
  return Math.max(0, env.googleIndexingDailyLimit - reserve);
}

/** Re-send notifies that were deferred by the daily quota. */
export async function retryDeferredIndexing(limit = RETRY_BATCH) {
  if (!env.googleIndexingEnabled) return { retried: 0, deferred: 0 };
  const { used, limit: cap } = await indexingQuotaUsage();
  if (used >= cap) return { retried: 0, deferred: 0 };

  const jobs = await Job.find({
    lastIndexStatus: "deferred",
    status: { $in: ["Active", "Expired"] },
  })
    .sort({ lastIndexedAt: 1 })
    .limit(limit)
    .select("slug status city locality showEverywhere");

  let retried = 0;
  for (const job of jobs) {
    const result = await notifyGoogleJobUrl(
      job.slug,
      job.status === "Active" ? "URL_UPDATED" : "URL_DELETED",
      {
        showEverywhere: Boolean(job.showEverywhere),
        city: job.city || "",
        locality: job.locality || "",
      },
    );
    if (result.deferred) break;
    await recordIndexResult(job._id, result);
    retried += 1;
  }
  return { retried, deferred: jobs.length - retried };
}
