import type { Job } from "@/types";
import {
  getCityBySlug,
  getLocalityInCity,
  getLocationByCityLocality,
  slugifyPlace,
} from "@/lib/services/locations";

/** Nationwide roles are stored as title-560034; hubs use the pinless form. */
export function slugWithoutPincode(slug: string) {
  return (
    String(slug || "")
      .replace(/-\d{6}(?=-|$)/g, "")
      .replace(/-+/g, "-")
      .replace(/^-|-$/g, "") || String(slug || "")
  );
}

export function jobCanonicalSlug(job: Pick<Job, "slug" | "showEverywhere">) {
  return job.showEverywhere ? slugWithoutPincode(job.slug) : job.slug;
}

export function jobCanonicalPath(job: Pick<Job, "slug" | "showEverywhere">) {
  return `/job/${jobCanonicalSlug(job)}`;
}

/**
 * Preferred public job path for SEO: place-first when city is known
 * (`/job/{city}/{locality}/{slug}`), otherwise the clean slug path.
 */
export function jobPreferredPath(
  job: Pick<Job, "slug" | "showEverywhere" | "city" | "locality">,
) {
  const city = (job.city || "").trim();
  const locality = (job.locality || "").trim();
  const slug = jobCanonicalSlug(job);
  if (!city) return `/job/${slug}`;
  const citySeg = jobPlacePathSegment(city);
  if (!locality) return `/job/${citySeg}/${slug}`;
  return `/job/${citySeg}/${jobPlacePathSegment(locality)}/${slug}`;
}

/** Lowercase hyphenated place segment (no %20). */
export function jobPlacePathSegment(value: string) {
  return slugifyPlace(String(value || "").trim());
}

export function decodeJobPlaceSegment(value: string) {
  try {
    return decodeURIComponent(value);
  } catch {
    return value;
  }
}

/** Human label from a URL place segment (delhi → Delhi, aman-vihar → Aman Vihar). */
export function jobPlaceDisplayName(
  segment: string,
  kind: "city" | "locality" = "city",
  citySegment = "",
) {
  const raw = decodeJobPlaceSegment(segment).trim();
  if (!raw) return "";
  const key = slugifyPlace(raw);
  if (kind === "city") {
    const city = getCityBySlug(key);
    if (city) return city.name;
  }
  if (kind === "locality" && citySegment) {
    const hit = getLocalityInCity(slugifyPlace(citySegment), key);
    if (hit) return hit.locality;
  }
  return key
    .split("-")
    .filter(Boolean)
    .map((word) => word.charAt(0).toUpperCase() + word.slice(1))
    .join(" ");
}

/** Clean slug-only job URL (no city/locality). Prefer {@link jobHrefWithPlace} for public links. */
export function jobHref(job: Job) {
  if (job.id.startsWith("posted_")) {
    return `/job/local?id=${encodeURIComponent(job.id)}`;
  }
  return `${jobCanonicalPath(job)}/`;
}

/**
 * Place-aware card/hub links: `/job/{city}/{locality}/{slug}/` (slug last).
 * City/locality segments are lowercase with hyphens (no %20).
 * This is the preferred indexable URL when city is set.
 */
export function jobHrefWithPlace(job: Job) {
  if (job.id.startsWith("posted_")) {
    return `/job/local?id=${encodeURIComponent(job.id)}`;
  }
  return `${jobPreferredPath(job)}/`;
}

/**
 * Multi-segment place paths that were not prerendered still fall through to
 * /job/view — soft App Router nav can 307/500 on Vercel for those.
 */
export function jobHrefNeedsHardNav(href: string) {
  const path = String(href || "").split("?")[0].replace(/\/$/, "");
  const segs = path.split("/").filter(Boolean);
  return segs[0] === "job" && segs.length >= 3;
}

function looksLikeJobSlugSegment(segment: string) {
  const key = slugifyPlace(segment);
  if (!key) return false;
  if (getCityBySlug(key)) return false;
  return key.includes("-");
}

/** Parse /job/{slug}/, place-first, or legacy slug-first paths from a pathname. */
export function parseJobPathname(pathname: string): {
  slug: string;
  city: string;
  locality: string;
} {
  const segs = pathname.split("/").filter(Boolean);
  if (segs[0] !== "job" || segs.length < 2) {
    return { slug: "", city: "", locality: "" };
  }
  const parts = segs.slice(1).map((part) => {
    try {
      return decodeURIComponent(part).trim();
    } catch {
      return part.trim();
    }
  });
  if (!parts[0] || parts[0] === "view" || parts[0] === "local") {
    return { slug: "", city: "", locality: "" };
  }
  if (parts.length === 1) {
    return { slug: parts[0], city: "", locality: "" };
  }
  if (!looksLikeJobSlugSegment(parts[0])) {
    if (parts.length === 2) {
      return {
        slug: parts[1],
        city: jobPlaceDisplayName(parts[0], "city"),
        locality: "",
      };
    }
    return {
      slug: parts[parts.length - 1],
      city: jobPlaceDisplayName(parts[0], "city"),
      locality: jobPlaceDisplayName(parts[1], "locality", parts[0]),
    };
  }
  return {
    slug: parts[0],
    city: parts[1] ? jobPlaceDisplayName(parts[1], "city") : "",
    locality: parts[2]
      ? jobPlaceDisplayName(parts[2], "locality", parts[1])
      : "",
  };
}

function samePlace(a = "", b = "") {
  return slugifyPlace(a) === slugifyPlace(b);
}

/** Pincode for JobPosting schema and place overlay. */
export function jobPostalCode(
  job: Pick<Job, "pincode" | "city" | "locality">,
) {
  const stored = String(job.pincode || "").trim();
  if (stored) return stored;
  return getLocationByCityLocality(job.city || "", job.locality || "")?.pincode || "";
}

/** Overlay hub/place labels onto a nationwide job for SEO + display. */
export function jobWithPlaceOverlay(
  job: Job,
  city = "",
  locality = "",
): Job {
  const nextCity = city.trim();
  const nextLocality = locality.trim();
  if (!(nextCity || nextLocality) || !job.showEverywhere) return job;
  const placedCity = nextCity || job.city;
  const placedLocality = nextLocality;
  const catalog = getLocationByCityLocality(placedCity, placedLocality);
  const sameAsStored =
    samePlace(placedCity, job.city) &&
    (!placedLocality || samePlace(placedLocality, job.locality));
  return {
    ...job,
    city: placedCity,
    locality: placedLocality,
    pincode: catalog?.pincode || (sameAsStored ? job.pincode : ""),
    lat: catalog?.lat ?? job.lat,
    lng: catalog?.lng ?? job.lng,
  };
}
