import { env } from "../config/env.js";
import { Job } from "../models/Job.js";
import { notifyGoogleJobUrl } from "../utils/googleIndexing.js";
import { notifyNearbyCandidates } from "./nearbyJobAlerts.js";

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

  for (const job of due) {
    job.status = "Active";
    job.postedAt = postedAt;
    job.scheduledActivateAt = null;
    await job.save();
    activated += 1;

    void notifyGoogleJobUrl(job.slug, "URL_UPDATED", {
      showEverywhere: Boolean(job.showEverywhere),
      city: job.city || "",
      locality: job.locality || "",
    }).then(async (result) => {
      try {
        await Job.updateOne(
          { _id: job._id },
          {
            $set: {
              lastIndexedAt: new Date(),
              lastIndexStatus: result.skipped
                ? "skipped"
                : result.ok
                  ? "ok"
                  : "failed",
              lastIndexError: result.error || "",
            },
          },
        );
      } catch {
        /* ignore index bookkeeping errors */
      }
    });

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
