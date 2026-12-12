import type { Metadata } from "next";
import { headers } from "next/headers";
import { JobPage } from "@/features/job-page";
import { JobSlugPage, loadPublicJob } from "@/features/job-slug-page";
import {
  jobWithPlaceOverlay,
  parseJobPathname,
} from "@/lib/job-url";
import { jobPageMetadata, noindex } from "@/lib/metadata";

export const dynamic = "force-dynamic";

async function resolveFromRequest() {
  const headerStore = await headers();
  const pathname =
    headerStore.get("x-pathname") ||
    headerStore.get("x-invoke-path") ||
    headerStore.get("x-matched-path") ||
    "";
  const parsed = parseJobPathname(pathname);
  if (!parsed.slug) {
    return { slug: "", city: "", locality: "", job: null as null };
  }
  const job = (await loadPublicJob(parsed.slug)) || null;
  return {
    slug: parsed.slug,
    city: parsed.city,
    locality: parsed.locality,
    job,
  };
}

export async function generateMetadata(): Promise<Metadata> {
  try {
    const resolved = await resolveFromRequest();
    if (!resolved.job) {
      return { title: "Job", ...noindex };
    }
    return jobPageMetadata(
      jobWithPlaceOverlay(resolved.job, resolved.city, resolved.locality),
    );
  } catch {
    return { title: "Job", ...noindex };
  }
}

export default async function Page() {
  try {
    const resolved = await resolveFromRequest();
    if (!resolved.job) return <JobPage />;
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
