import { JobNotification } from "../models/JobNotification.js";
import { User } from "../models/User.js";
import { distanceKm } from "../utils/jobs.js";
import { getIndiaPincode } from "../utils/indiaPincodes.js";

type JobAlertSource = {
  _id: { toString(): string };
  slug: string;
  title: string;
  company: string;
  locality?: string;
  city?: string;
  pincode?: string;
  lat: number;
  lng: number;
  status?: string;
};

const BATCH_LIMIT = 500;

function parseRadiusKm(raw: unknown) {
  const value = Number(String(raw ?? "10").trim());
  if (!Number.isFinite(value) || value < 0) return 10;
  return value;
}

/**
 * Create in-app nearby-job notifications for opted-in candidates
 * whose preferred pincode falls within their search radius of the job.
 * Fire-and-forget safe — never throws to the caller.
 */
export async function notifyNearbyCandidates(job: JobAlertSource) {
  if (job.status && job.status !== "Active") return;
  if (!Number.isFinite(job.lat) || !Number.isFinite(job.lng)) return;

  const jobCoords = { lat: job.lat, lng: job.lng };
  const candidates = await User.find({
    role: "candidate",
    "profile.nearbyAlerts": true,
    "profile.pincode": { $exists: true, $ne: "" },
  })
    .select("_id profile.pincode profile.radius mobile")
    .limit(BATCH_LIMIT)
    .lean();

  if (!candidates.length) return;

  const docs: Array<{
    userId: (typeof candidates)[number]["_id"];
    jobId: typeof job._id;
    jobSlug: string;
    title: string;
    company: string;
    locality: string;
    city: string;
    pincode: string;
    distanceKm: number;
    type: "nearby_job";
    read: boolean;
  }> = [];

  for (const candidate of candidates) {
    const pin = String(candidate.profile?.pincode || "").trim();
    if (!/^[1-9]\d{5}$/.test(pin)) continue;

    const location = getIndiaPincode(pin);
    if (!location) continue;

    const radiusKm = parseRadiusKm(candidate.profile?.radius);
    const dist = distanceKm(
      { lat: location.lat, lng: location.lng },
      jobCoords,
    );
    // Exact-pincode mode ("0") still matches the job's own pin.
    const nearby =
      radiusKm === 0
        ? pin === String(job.pincode || "").trim()
        : dist <= radiusKm;
    if (!nearby) continue;

    docs.push({
      userId: candidate._id,
      jobId: job._id,
      jobSlug: job.slug,
      title: job.title,
      company: job.company,
      locality: job.locality || "",
      city: job.city || "",
      pincode: job.pincode || "",
      distanceKm: Math.round(dist * 10) / 10,
      type: "nearby_job",
      read: false,
    });
  }

  if (!docs.length) {
    console.log("[nearby-alerts] no matching candidates for", job.slug);
    return;
  }

  try {
    const result = await JobNotification.insertMany(docs, { ordered: false });
    console.log(
      `[nearby-alerts] created ${result.length} notifications for ${job.slug}`,
    );
  } catch (err) {
    // Duplicate key errors are expected when the same job is re-activated.
    const inserted =
      err &&
      typeof err === "object" &&
      "insertedDocs" in err &&
      Array.isArray((err as { insertedDocs?: unknown[] }).insertedDocs)
        ? (err as { insertedDocs: unknown[] }).insertedDocs.length
        : 0;
    if (inserted > 0) {
      console.log(
        `[nearby-alerts] created ${inserted} notifications for ${job.slug} (partial)`,
      );
      return;
    }
    const code =
      err && typeof err === "object" && "code" in err
        ? (err as { code?: number }).code
        : undefined;
    if (code === 11000) {
      console.log(`[nearby-alerts] already notified for ${job.slug}`);
      return;
    }
    console.error(
      "[nearby-alerts] failed",
      err instanceof Error ? err.message : err,
    );
  }
}
