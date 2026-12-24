import { Suspense } from "react";
import { JobDetail } from "@/features/job-detail";
import { JobPage } from "@/features/job-page";
import {
  breadcrumbSchema,
  faqSchema,
  jobPostingSchema,
} from "@/lib/metadata";
import { jobFaqItems } from "@/lib/job-copy";
import { jobPreferredPath, jobWithPlaceOverlay } from "@/lib/job-url";
import {
  fetchPublicJob,
  fetchPublicJobsByPincode,
  relatedJobsFor,
} from "@/lib/services/api-jobs";
import { getCityBySlug, slugifyPlace } from "@/lib/services/locations";
import type { Job } from "@/types";

function cityPathForJob(city: string) {
  const normalized = /delhi/i.test(city)
    ? "delhi"
    : slugifyPlace(city.replace(/\s+ncr$/i, ""));
  const hit = getCityBySlug(normalized);
  return hit ? `/locations/${hit.slug}` : "/locations";
}

export async function loadPublicJob(slug: string): Promise<Job | null | undefined> {
  try {
    return await fetchPublicJob(slug);
  } catch {
    return undefined;
  }
}

export async function JobSlugPage({
  slug,
  placeCity = "",
  placeLocality = "",
}: {
  slug: string;
  placeCity?: string;
  placeLocality?: string;
}) {
  try {
    if (!slug) return <JobPage />;

    const job = await loadPublicJob(slug);
    // Client JobPage can still resolve pinless slugs if SSR misses.
    if (!job) return <JobPage />;

    let nearby: Job[] = [];
    try {
      // The full /jobs list grows past Next's 2MB fetch-cache limit, and every
      // job page renders this; the per-pincode list stays small and cacheable.
      const pool = job.pincode ? await fetchPublicJobsByPincode(job.pincode) : [];
      nearby = relatedJobsFor(job, pool).nearby;
    } catch {
      nearby = [];
    }

    const placed = jobWithPlaceOverlay(job, placeCity, placeLocality);
    const path = jobPreferredPath(placed);
    let postingJson = "";
    let breadcrumbJson = "";
    let faqJson = "";
    try {
      postingJson = JSON.stringify(jobPostingSchema(placed));
      breadcrumbJson = JSON.stringify(
        breadcrumbSchema([
          { name: "Find jobs", path: "/jobs" },
          ...(placed.city
            ? [{ name: placed.city, path: cityPathForJob(placed.city) }]
            : []),
          { name: placed.title, path },
        ]),
      );
      faqJson = JSON.stringify(faqSchema(jobFaqItems(placed)));
    } catch {
      // Schema is best-effort — never take down the job page.
    }

    return (
      <>
        {postingJson ? (
          <script
            type="application/ld+json"
            dangerouslySetInnerHTML={{ __html: postingJson }}
          />
        ) : null}
        {breadcrumbJson ? (
          <script
            type="application/ld+json"
            dangerouslySetInnerHTML={{ __html: breadcrumbJson }}
          />
        ) : null}
        {faqJson ? (
          <script
            type="application/ld+json"
            dangerouslySetInnerHTML={{ __html: faqJson }}
          />
        ) : null}
        <Suspense fallback={null}>
          <JobDetail
            job={job}
            nearby={nearby}
            placeCity={placeCity}
            placeLocality={placeLocality}
          />
        </Suspense>
      </>
    );
  } catch {
    return <JobPage />;
  }
}
