import { Job } from "../models/Job.js";
import { notifyGoogleJobUrl } from "../utils/googleIndexing.js";
import { recordIndexResult } from "./indexingQueue.js";
import { invalidateActiveJobsCache } from "./activeJobsCache.js";

const BATCH_SIZE = 50;
const TICK_MS = 10 * 60_000;

/** Only touches jobs that carry scheduledExpireAt; others never expire here. */
export async function expireDueJobs(now = new Date()) {
  const due = await Job.find({
    status: "Active",
    scheduledExpireAt: { $ne: null, $lte: now },
  })
    .sort({ scheduledExpireAt: 1 })
    .limit(BATCH_SIZE);

  let expired = 0;
  for (const job of due) {
    job.status = "Expired";
    await job.save();
    expired += 1;
    invalidateActiveJobsCache();

    void notifyGoogleJobUrl(job.slug, "URL_DELETED", {
      showEverywhere: Boolean(job.showEverywhere),
      city: job.city || "",
      locality: job.locality || "",
    })
      .then((result) => recordIndexResult(job._id, result))
      .catch(() => {
        /* indexing is best-effort */
      });
  }

  return { expired };
}

export function startJobExpiryScheduler() {
  let running = false;
  const tick = async () => {
    if (running) return;
    running = true;
    try {
      const { expired } = await expireDueJobs();
      if (expired > 0) console.log(`Job expiry: expired=${expired}`);
    } catch (err) {
      console.error(
        "Job expiry scheduler failed",
        err instanceof Error ? err.message : err,
      );
    } finally {
      running = false;
    }
  };

  void tick();
  setInterval(() => void tick(), TICK_MS);
  console.log("Job expiry scheduler armed (Active → Expired at scheduledExpireAt).");
}
