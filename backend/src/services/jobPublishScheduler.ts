import { env } from "../config/env.js";
import { Job } from "../models/Job.js";
import { notifyGoogleJobUrl } from "../utils/googleIndexing.js";
import { recordIndexResult, retryDeferredIndexing } from "./indexingQueue.js";
import {
  WAITING_BUILD_NOTE,
  maybeTriggerSiteRebuild,
  releaseBuiltJobs,
  siteRebuildEnabled,
} from "./siteRebuild.js";
import { notifyNearbyCandidates } from "./nearbyJobAlerts.js";
import { invalidateActiveJobsCache } from "./activeJobsCache.js";

const BATCH_SIZE = 10;
const WINDOW_START_MIN = 9 * 60; // 09:00 IST
const WINDOW_END_MIN = 20 * 60; // 20:00 IST

function istParts(now = new Date()) {
  const parts = new Intl.DateTimeFormat("en-GB", {
    timeZone: "Asia/Kolkata",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23",
  }).formatToParts(now);
  const get = (type: string) =>
    parts.find((p) => p.type === type)?.value || "00";
  return {
    day: `${get("year")}-${get("month")}-${get("day")}`,
    hour: Number(get("hour")),
    minute: Number(get("minute")),
  };
}

function insidePublishWindow(now = new Date()) {
  const { hour, minute } = istParts(now);
  const mins = hour * 60 + minute;
  return mins >= WINDOW_START_MIN && mins < WINDOW_END_MIN;
}

export async function activateDueJobs(now = new Date()) {
  if (!insidePublishWindow(now)) {
    return { activated: 0, skipped: true as const, reason: "outside-window" };
  }

  const due = await Job.find({
    status: "Pending approval",
    scheduledActivateAt: { $ne: null, $lte: now },
  })
    .sort({ scheduledActivateAt: 1 })
    .limit(BATCH_SIZE);

  if (!due.length) {
    return { activated: 0, skipped: false as const };
  }

  const postedAt = istParts(now).day;
  let activated = 0;

  const waitForBuild = siteRebuildEnabled();

  for (const job of due) {
    job.status = "Active";
    job.postedAt = postedAt;
    job.publishedAt = now;
    if (waitForBuild) {
      // Page is the noindex client shell until the next prerender.
      job.lastIndexStatus = "waiting-build";
      job.lastIndexError = WAITING_BUILD_NOTE;
    }
    await job.save();
    activated += 1;
    invalidateActiveJobsCache();

    if (!waitForBuild) {
      void notifyGoogleJobUrl(job.slug, "URL_UPDATED", {
        showEverywhere: Boolean(job.showEverywhere),
        city: job.city || "",
        locality: job.locality || "",
      }).then(async (result) => {
        try {
          await recordIndexResult(job._id, result);
        } catch {
          /* ignore index bookkeeping errors */
        }
      });
    }

    void notifyNearbyCandidates(job).catch((err) => {
      console.error(
        "[nearby-alerts] jobPublishScheduler",
        err instanceof Error ? err.message : err,
      );
    });
  }

  return { activated, skipped: false as const };
}

export function startJobPublishScheduler() {
  if (!env.jobPublishSchedulerEnabled) {
    console.log(
      "Job publish scheduler is off (set JOB_PUBLISH_SCHEDULER_ENABLED=true to enable).",
    );
    return;
  }

  let running = false;
  const tick = async () => {
    if (running) return;
    running = true;
    try {
      const result = await activateDueJobs();
      if (!result.skipped && result.activated > 0) {
        console.log(`Job publish: activated=${result.activated}`);
      }
      const rebuild = await maybeTriggerSiteRebuild();
      if (rebuild.triggered) console.log("Site rebuild triggered for newly published jobs");
      else if (rebuild.error) console.error(`Site rebuild hook failed: ${rebuild.error}`);
      const released = await releaseBuiltJobs();
      if (released > 0) console.log(`Site rebuild settled: queued ${released} jobs for Google`);
      const retry = await retryDeferredIndexing();
      if (retry.retried > 0) {
        console.log(`Google indexing retry: sent=${retry.retried}`);
      }
    } catch (err) {
      console.error(
        "Job publish scheduler failed",
        err instanceof Error ? err.message : err,
      );
    } finally {
      running = false;
    }
  };

  void tick();
  setInterval(() => void tick(), 60_000);
  console.log(
    "Job publish scheduler armed (Pending → Active, IST 09:00–20:00).",
  );
}
