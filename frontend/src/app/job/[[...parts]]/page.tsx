import type { Metadata } from "next";
import { JobSlugPage, loadPublicJob } from "@/features/job-slug-page";
import { JobPage } from "@/features/job-page";
import {
  decodeJobPlaceSegment,
  jobCanonicalSlug,
  jobPlaceDisplayName,
  jobPlacePathSegment,
  jobWithPlaceOverlay,
  slugWithoutPincode,
} from "@/lib/job-url";
import { jobPageMetadata } from "@/lib/metadata";
import { fetchPublicJobs } from "@/lib/services/api-jobs";
import { getCityBySlug, slugifyPlace } from "@/lib/services/locations";
import type { Job } from "@/types";

type PageProps = {
  params: Promise<{ parts?: string[] }>;
};

type Resolved = {
  slug: string;
  city: string;
  locality: string;
  job: Job | null;
};

export const revalidate = 7200;
/**
 * Only prerendered paths are served here. Unknown multi-segment URLs still
 * fall through to the /job/view rewrite (Vercel on-demand SSR 500s otherwise).
 */
export const dynamicParams = false;

export async function generateStaticParams() {
  try {
    const jobs = await fetchPublicJobs();
    const paths = new Map<string, { parts: string[] }>();
    const add = (parts: string[]) => {
      const key = parts.join("/");
      if (!key || paths.has(key)) return;
      paths.set(key, { parts });
    };

    for (const job of jobs) {
      if (!job.slug) continue;
      const slug = jobCanonicalSlug(job);
      add([job.slug]);
      if (job.showEverywhere) add([slugWithoutPincode(job.slug)]);
      if (slug && slug !== job.slug) add([slug]);

      const city = jobPlacePathSegment(job.city || "");
      const locality = jobPlacePathSegment(job.locality || "");
      if (city && slug) {
        add([city, slug]);
        if (locality) add([city, locality, slug]);
      }
    }
    return [...paths.values()];
  } catch {
    return [];
  }
}

function decodeParts(parts?: string[]) {
  return (parts || [])
    .map((part) => decodeJobPlaceSegment(part).trim())
    .filter(Boolean);
}

function placeLabels(citySeg: string, localitySeg = "") {
  const city = citySeg ? jobPlaceDisplayName(citySeg, "city") : "";
  const locality = localitySeg
    ? jobPlaceDisplayName(localitySeg, "locality", citySeg)
    : "";
  return { city, locality };
}

/** City/place segments must not trigger a full jobs-list pinless fallback. */
function looksLikeJobSlug(segment: string) {
  const key = slugifyPlace(segment);
  if (!key) return false;
  if (getCityBySlug(key)) return false;
  // Job slugs are hyphenated role ids; bare city tokens are not.
  return key.includes("-");
}

async function resolveParts(parts?: string[]): Promise<Resolved | null> {
  const segs = decodeParts(parts);
  if (!segs.length) return null;

  // Canonical: /job/{slug}
  if (segs.length === 1) {
    const job = (await loadPublicJob(segs[0])) || null;
    return { slug: segs[0], city: "", locality: "", job };
  }

  // Preferred place-first paths when the first segment is a city/place token.
  if (!looksLikeJobSlug(segs[0])) {
    if (segs.length === 2) {
      const job = (await loadPublicJob(segs[1])) || null;
      const labels = placeLabels(segs[0]);
      return { slug: segs[1], city: labels.city, locality: "", job };
    }
    const job = (await loadPublicJob(segs[segs.length - 1])) || null;
    const labels = placeLabels(segs[0], segs[1] || "");
    return {
      slug: segs[segs.length - 1],
      city: labels.city,
      locality: labels.locality,
      job,
    };
  }

  // Legacy slug-first: /job/{slug}/{city}[/{locality}]
  const legacyJob = (await loadPublicJob(segs[0])) || null;
  if (legacyJob) {
    const labels = placeLabels(segs[1] || "", segs[2] || "");
    return {
      slug: segs[0],
      city: labels.city,
      locality: labels.locality,
      job: legacyJob,
    };
  }

  // Fallback: treat as place-first even if the city slug looked hyphenated.
  if (segs.length === 2) {
    const job = (await loadPublicJob(segs[1])) || null;
    const labels = placeLabels(segs[0]);
    return { slug: segs[1], city: labels.city, locality: "", job };
  }
  const job = (await loadPublicJob(segs[segs.length - 1])) || null;
  const labels = placeLabels(segs[0], segs[1] || "");
  return {
    slug: segs[segs.length - 1],
    city: labels.city,
    locality: labels.locality,
    job,
  };
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  try {
    const { parts } = await params;
    const resolved = await resolveParts(parts);
    if (!resolved?.job) {
      return {
        title: "Job",
        robots: { index: false, follow: false },
      };
    }
    return jobPageMetadata(
      jobWithPlaceOverlay(resolved.job, resolved.city, resolved.locality),
    );
  } catch {
    return {
      title: "Job",
      robots: { index: false, follow: false },
    };
  }
}

export default async function Page({ params }: PageProps) {
  try {
    const { parts } = await params;
    const resolved = await resolveParts(parts);
    if (!resolved?.job) return <JobPage />;

    return (
      <JobSlugPage
        slug={resolved.slug}
        placeCity={resolved.city}
        placeLocality={resolved.locality}
      />
    );
  } catch {
    return <JobPage />;
  }
}
