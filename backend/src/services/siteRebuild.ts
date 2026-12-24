import { env } from "../config/env.js";
import { Job } from "../models/Job.js";
import { SiteRebuild } from "../models/SiteRebuild.js";

const KEY = "frontend";
const MS_MIN = 60_000;
const RETRY_AFTER_FAILURE_MS = 10 * MS_MIN;

export const WAITING_BUILD_NOTE = "Waiting for site rebuild before notifying Google";

export function siteRebuildEnabled() {
  return env.vercelDeployHookUrls.length > 0;
}

export async function siteRebuildState() {
  return SiteRebuild.findOne({ key: KEY }).lean();
}

async function postHooks() {
  const errors: string[] = [];
  let ok = 0;
  for (const url of env.vercelDeployHookUrls) {
    try {
      const res = await fetch(url, { method: "POST" });
      if (res.ok) ok += 1;
      else errors.push(`HTTP ${res.status}`);
    } catch (err) {
      errors.push(err instanceof Error ? err.message : "request failed");
    }
  }
  return { ok, error: errors.join("; ").slice(0, 300) };
}

/** Trigger a frontend rebuild when published jobs are not yet in a build. */
export async function maybeTriggerSiteRebuild(now = new Date()) {
  if (!siteRebuildEnabled()) return { triggered: false };

  const state = await siteRebuildState();
  const waiting = await Job.exists({
    lastIndexStatus: "waiting-build",
    ...(state?.lastTriggeredAt
      ? { publishedAt: { $gt: state.lastTriggeredAt } }
      : {}),
  });
  if (!waiting) return { triggered: false };

  await SiteRebuild.updateOne(
    { key: KEY },
    { $setOnInsert: { key: KEY } },
    { upsert: true },
  );
  const intervalAgo = new Date(
    now.getTime() - env.siteRebuildIntervalMinutes * MS_MIN,
  );
  const failureAgo = new Date(now.getTime() - RETRY_AFTER_FAILURE_MS);
  const claimed = await SiteRebuild.findOneAndUpdate(
    {
      key: KEY,
      $and: [
        { $or: [{ lastTriggeredAt: null }, { lastTriggeredAt: { $lte: intervalAgo } }] },
        { $or: [{ lastAttemptAt: null }, { lastAttemptAt: { $lte: failureAgo } }] },
      ],
    },
    { $set: { lastAttemptAt: now } },
    { new: true },
  );
  if (!claimed) return { triggered: false };

  const result = await postHooks();
  await SiteRebuild.updateOne(
    { key: KEY },
    {
      $set: {
        lastError: result.error,
        ...(result.ok > 0 ? { lastTriggeredAt: now } : {}),
      },
    },
  );
  return { triggered: result.ok > 0, error: result.error };
}

/**
 * Hand jobs covered by a finished rebuild to the Google retry queue.
 * If hooks are switched off, release everything so nothing stays stuck.
 */
export async function releaseBuiltJobs(now = new Date()) {
  if (!siteRebuildEnabled()) {
    const res = await Job.updateMany(
      { lastIndexStatus: "waiting-build" },
      { $set: { lastIndexStatus: "deferred", lastIndexError: "" } },
    );
    return res.modifiedCount;
  }

  const state = await siteRebuildState();
  if (!state?.lastTriggeredAt) return 0;
  const settledAt =
    new Date(state.lastTriggeredAt).getTime() +
    env.siteRebuildSettleMinutes * MS_MIN;
  if (now.getTime() < settledAt) return 0;

  const res = await Job.updateMany(
    {
      lastIndexStatus: "waiting-build",
      publishedAt: { $lte: state.lastTriggeredAt },
    },
    { $set: { lastIndexStatus: "deferred", lastIndexError: "" } },
  );
  return res.modifiedCount;
}
