import { resolvePostedAt } from "./postedAt.js";

export function distanceKm(
  a: { lat: number; lng: number },
  b: { lat: number; lng: number },
) {
  const r = Math.PI / 180;
  const x = (b.lat - a.lat) * r;
  const y = (b.lng - a.lng) * r;
  return (
    6371 *
    2 *
    Math.atan2(
      Math.sqrt(
        Math.sin(x / 2) ** 2 +
          Math.cos(a.lat * r) * Math.cos(b.lat * r) * Math.sin(y / 2) ** 2,
      ),
      Math.sqrt(
        1 -
          (Math.sin(x / 2) ** 2 +
            Math.cos(a.lat * r) * Math.cos(b.lat * r) * Math.sin(y / 2) ** 2),
      ),
    )
  );
}

export type JobLike = {
  _id: { toString(): string };
  slug: string;
  title: string;
  company: string;
  companyId: string;
  initials: string;
  color: string;
  category: string;
  city: string;
  locality: string;
  pincode: string;
  lat: number;
  lng: number;
  distanceKm: number;
  salaryMin: number;
  salaryMax: number;
  salaryType: string;
  incentiveMax: number;
  openings: number;
  immediateJoining: boolean;
  vehicle: string;
  verified: boolean;
  employmentType: string;
  shift: string;
  postedAt: string;
  description?: string;
  requirements?: string[];
  status?: string;
  jobKey?: string;
  showEverywhere?: boolean;
  scheduledActivateAt?: Date | string | null;
  scheduledExpireAt?: Date | string | null;
  publishedAt?: Date | string | null;
  lastIndexedAt?: Date | string | null;
  lastIndexStatus?: string | null;
  lastIndexError?: string | null;
};

export function serializeJob(
  job: JobLike,
  extras?: {
    distanceKm?: number;
    distanceFromSearch?: boolean;
    locality?: string;
    city?: string;
    pincode?: string;
    lat?: number;
    lng?: number;
    slug?: string;
    logo?: string;
  },
) {
  return {
    id: job._id.toString(),
    slug: extras?.slug ?? job.slug,
    title: job.title,
    company: job.company,
    companyId: job.companyId,
    companyLogo: extras?.logo ?? "",
    initials: job.initials,
    color: job.color,
    category: job.category,
    city: extras?.city ?? job.city,
    locality: extras?.locality ?? job.locality,
    pincode: extras?.pincode ?? job.pincode,
    lat: extras?.lat ?? job.lat,
    lng: extras?.lng ?? job.lng,
    distanceKm: extras?.distanceKm ?? job.distanceKm,
    distanceFromSearch: extras?.distanceFromSearch,
    salaryMin: job.salaryMin,
    salaryMax: job.salaryMax,
    salaryType: job.salaryType,
    incentiveMax: job.incentiveMax,
    openings: job.openings,
    immediateJoining: job.immediateJoining,
    vehicle: job.vehicle,
    verified: job.verified,
    employmentType: job.employmentType,
    shift: job.shift,
    postedAt: resolvePostedAt(
      job._id.toString(),
      job.postedAt,
    ).iso,
    description: job.description ?? "",
    requirements: job.requirements ?? [],
    status: job.status ?? "Active",
    showEverywhere: !!job.showEverywhere,
    scheduledActivateAt: job.scheduledActivateAt
      ? new Date(job.scheduledActivateAt).toISOString()
      : null,
    scheduledExpireAt: job.scheduledExpireAt
      ? new Date(job.scheduledExpireAt).toISOString()
      : null,
    publishedAt: job.publishedAt
      ? new Date(job.publishedAt).toISOString()
      : null,
    lastIndexedAt: job.lastIndexedAt
      ? new Date(job.lastIndexedAt).toISOString()
      : null,
    lastIndexStatus: job.lastIndexStatus ?? null,
    lastIndexError: job.lastIndexError ?? "",
  };
}

/** Public list/card payload. Detail pages still load the full job by slug. */
export function serializeJobList(
  job: JobLike,
  extras?: Parameters<typeof serializeJob>[1],
) {
  const {
    scheduledActivateAt: _scheduledActivateAt,
    scheduledExpireAt: _scheduledExpireAt,
    publishedAt: _publishedAt,
    lastIndexedAt: _lastIndexedAt,
    lastIndexStatus: _lastIndexStatus,
    lastIndexError: _lastIndexError,
    ...card
  } = serializeJob(job, extras);
  return {
    ...card,
    description: "",
    requirements: [] as string[],
  };
}

export function slugForPlace(slug: string, storedPin: string, placePin: string) {
  if (!storedPin || !placePin || storedPin === placePin) return slug;
  const needle = `-${storedPin}`;
  const at = slug.indexOf(needle);
  if (at < 0) return slug;
  return `${slug.slice(0, at)}-${placePin}${slug.slice(at + needle.length)}`;
}

/** City/locality hub links omit the seed pincode: delivery-partner-560034 → delivery-partner */
export function slugWithoutPincode(slug: string) {
  return (
    String(slug || "")
      .replace(/-\d{6}(?=-|$)/g, "")
      .replace(/-+/g, "-")
      .replace(/^-|-$/g, "") || String(slug || "")
  );
}

export function slugifyJobPart(value: string) {
  return value
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "")
    .slice(0, 60);
}

/**
 * Unique job slug with company in the stem and any counter *before* the pincode.
 * Avoids SEO-hostile forms like delivery-boy-560034-1 (pinless → delivery-boy-1).
 */
export async function allocateJobSlug(input: {
  title: string;
  companyKey: string;
  pincode: string;
  exists: (slug: string) => Promise<boolean>;
}) {
  const pin = String(input.pincode || "").trim();
  const company = slugifyJobPart(input.companyKey) || "company";
  const title = slugifyJobPart(input.title) || "job";
  const stem = slugifyJobPart(`${title}-${company}`) || "job";
  const candidates = [
    pin ? `${stem}-${pin}` : stem,
    ...Array.from({ length: 40 }, (_, i) =>
      pin ? `${stem}-${i + 2}-${pin}` : `${stem}-${i + 2}`,
    ),
    pin
      ? `${stem}-${Date.now().toString(36)}-${pin}`
      : `${stem}-${Date.now().toString(36)}`,
  ];
  for (const slug of candidates) {
    if (!(await input.exists(slug))) return slug;
  }
  return candidates[candidates.length - 1];
}

/** True when slug ends with -{pincode}-{n} from the old collision scheme. */
export function isLegacyPincodeCounterSlug(slug: string) {
  return /-\d{6}-\d+$/.test(String(slug || ""));
}
