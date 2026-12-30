import type { Request, Response, NextFunction } from "express";
import { Job } from "../models/Job.js";
import { Company } from "../models/Company.js";
import {
  getActiveJobs,
  getCachedCompanyLogos,
} from "../services/activeJobsCache.js";
import {
  distanceKm,
  serializeJob,
  serializeJobList,
  slugForPlace,
  slugWithoutPincode,
} from "../utils/jobs.js";
import {
  bestPlaceMatch,
  getIndiaPincode,
  normalizePlaceQuery,
} from "../utils/indiaPincodes.js";
import { maybeRefreshPostedDates } from "../utils/refreshPostedAt.js";
import { toIsoDate, resolvePostedAt } from "../utils/postedAt.js";
import { categoryGroupId, pausedCategoryKeys } from "../data/taxonomy.js";

const PAUSED_CATEGORIES = new Set<string>(pausedCategoryKeys);

function isPausedCategory(category: unknown) {
  return PAUSED_CATEGORIES.has(categoryGroupId(String(category || "")));
}

type LocationRef = {
  pincode: string;
  locality: string;
  city: string;
  lat: number;
  lng: number;
  scope: "pin" | "city" | "area";
  /** Normalized place text, so "New Delhi" and "Bangalore" match stored cities. */
  query: string;
};

async function logosFor(companyIds: string[]) {
  const keys = [...new Set(companyIds.filter(Boolean))];
  if (!keys.length) return new Map<string, string>();
  const cached = getCachedCompanyLogos();
  if (cached.size) {
    return new Map(keys.map((key) => [key, cached.get(key) || ""]));
  }
  const rows = await Company.find({ key: { $in: keys } })
    .select("key logo")
    .lean();
  return new Map(rows.map((row) => [row.key, row.logo || ""]));
}

function findOrigin(location: string): LocationRef | undefined {
  const q = location.trim();
  if (!q) return undefined;

  if (/^\d{6}$/.test(q)) {
    const pin = getIndiaPincode(q);
    if (pin) {
      return {
        pincode: pin.pincode,
        locality: pin.locality,
        city: pin.city,
        lat: pin.lat || 0,
        lng: pin.lng || 0,
        scope: "pin",
        query: q,
      };
    }
    return {
      pincode: q,
      locality: "",
      city: "",
      lat: 0,
      lng: 0,
      scope: "pin",
      query: q,
    };
  }

  const hit = bestPlaceMatch(q);
  if (!hit) return undefined;
  return {
    pincode: hit.pincode,
    locality: hit.scope === "city" ? "" : hit.locality,
    city: hit.city,
    lat: hit.lat || 0,
    lng: hit.lng || 0,
    scope: hit.scope,
    query: normalizePlaceQuery(q),
  };
}

export async function listJobs(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  try {
    maybeRefreshPostedDates();
    const categoryRaw = String(req.query.category || "");
    const categories = [
      ...new Set(
        categoryRaw
          .split(",")
          .map((value) => categoryGroupId(value.trim().toLowerCase()))
          .filter(Boolean),
      ),
    ];
    const f = {
      location: String(req.query.location || ""),
      categories,
      company: String(req.query.company || ""),
      radius: String(req.query.radius || ""),
      salary: String(req.query.salary || ""),
      type: String(req.query.type || ""),
      vehicle: String(req.query.vehicle || ""),
      shift: String(req.query.shift || ""),
      immediate:
        req.query.immediate === "true" || req.query.immediate === "1",
      postedToday:
        req.query.postedToday === "true" || req.query.postedToday === "1",
      sort: String(req.query.sort || "recommended"),
    };

    const jobs = await getActiveJobs();
    const q = f.location.trim().toLowerCase();
    const origin = findOrigin(f.location);
    const isPin = /^\d+$/.test(q);

    let results = jobs
      .map((j) => {
        const dist = origin
          ? Math.round(distanceKm(origin, j) * 10) / 10
          : j.distanceKm;
        return {
          job: j,
          distanceKm: dist,
          distanceFromSearch: !!origin,
        };
      })
      .filter(({ job: j, distanceKm: d }) => {
        if (isPausedCategory(j.category)) return false;
        if (q && !j.showEverywhere) {
          if (origin?.scope === "city") {
            const needles = [origin.city, origin.query, q]
              .map((value) => value.toLowerCase())
              .filter((value) => value.length >= 3);
            const city = (j.city || "").toLowerCase();
            const locality = (j.locality || "").toLowerCase();
            const named = needles.some(
              (needle) =>
                (city && (city.includes(needle) || needle.includes(city))) ||
                (locality.length >= 3 && locality.includes(needle)),
            );
            if (!named) return false;
          } else if (origin?.scope === "area") {
            const locality = (j.locality || "").toLowerCase();
            const inArea =
              locality.length >= 3 &&
              (locality.includes(q) || q.includes(locality));
            const inRadius =
              f.radius === "0"
                ? j.pincode === origin.pincode
                : d <= Number(f.radius || 10);
            if (!inArea && !inRadius) return false;
          } else if (origin) {
            if (f.radius === "0" ? j.pincode !== origin.pincode : d > Number(f.radius || 10))
              return false;
          } else if (
            isPin
              ? j.pincode !== q
              : ![j.city, j.locality].some((v) => v.toLowerCase().includes(q)) &&
                !(q === "delhi" && j.city === "Delhi NCR")
          )
            return false;
        }
        if (f.categories.length > 0) {
          const jobCategory = categoryGroupId(String(j.category || ""));
          if (!f.categories.includes(jobCategory)) return false;
        }
        if (f.company) {
          const companyKey = f.company.trim().toLowerCase();
          const jobCompanyId = (j.companyId || "").toLowerCase();
          const jobCompany = (j.company || "").trim().toLowerCase();
          if (jobCompanyId !== companyKey && jobCompany !== companyKey) {
            return false;
          }
        }
        if (f.salary) {
          const [min, max] = f.salary.split("-").map(Number);
          if (j.salaryMax < min || (max && j.salaryMin > max)) return false;
        }
        if (f.postedToday) {
          const postedIso = resolvePostedAt(
            String(j._id || j.slug || j.title || ""),
            j.postedAt,
          ).iso;
          if (postedIso !== toIsoDate(new Date())) return false;
        }
        return (
          (!f.type || j.employmentType === f.type) &&
          (!f.vehicle || j.vehicle === f.vehicle) &&
          (!f.shift || j.shift === f.shift) &&
          (!f.immediate || j.immediateJoining)
        );
      });

    if (f.sort === "salary") {
      results = results.sort((a, b) => b.job.salaryMax - a.job.salaryMax);
    } else if (f.sort === "newest") {
      results = results.sort((a, b) => {
        const aPosted = new Date(a.job.postedAt || 0).getTime();
        const bPosted = new Date(b.job.postedAt || 0).getTime();
        return bPosted - aPosted;
      });
    } else if (f.sort === "distance" && origin) {
      results = results.sort((a, b) => a.distanceKm - b.distanceKm);
    } else {
      // recommended / default — nearer first, then fresher.
      results = results.sort((a, b) => {
        const byDistance = a.distanceKm - b.distanceKm;
        if (byDistance !== 0) return byDistance;
        const aPosted = new Date(a.job.postedAt || 0).getTime();
        const bPosted = new Date(b.job.postedAt || 0).getTime();
        return bPosted - aPosted;
      });
    }

    const total = results.length;
    const hasPaging =
      req.query.page !== undefined || req.query.limit !== undefined;
    const limit = hasPaging
      ? Math.min(100, Math.max(1, Number(req.query.limit) || 10))
      : total || 1;
    const pages = Math.max(1, Math.ceil(total / limit) || 1);
    const page = hasPaging
      ? Math.min(pages, Math.max(1, Number(req.query.page) || 1))
      : 1;
    const pageRows = hasPaging
      ? results.slice((page - 1) * limit, page * limit)
      : results;

    const logos = await logosFor(pageRows.map(({ job }) => job.companyId));

    res.setHeader("Cache-Control", "public, max-age=30");
    res.json({
      jobs: pageRows.map(({ job, distanceKm: d, distanceFromSearch }) => {
        const logo = logos.get(job.companyId) || "";
        // Nationwide roles surface under the searched pin, not the seed locality.
        if (job.showEverywhere && origin) {
          const cityWide = origin.scope === "city";
          const sameCity =
            (job.city || "").toLowerCase() === (origin.city || "").toLowerCase();
          return serializeJobList(job, {
            slug: cityWide
              ? job.slug
              : slugForPlace(job.slug, job.pincode, origin.pincode),
            locality: cityWide
              ? sameCity
                ? job.locality || ""
                : ""
              : origin.locality,
            city: origin.city,
            pincode: cityWide ? "" : origin.pincode,
            lat: origin.lat,
            lng: origin.lng,
            distanceKm: 0,
            distanceFromSearch: true,
            logo,
          });
        }
        return serializeJobList(job, {
          distanceKm: d,
          distanceFromSearch,
          logo,
        });
      }),
      page,
      limit: hasPaging ? limit : total,
      total,
      pages: hasPaging ? pages : 1,
    });
  } catch (err) {
    next(err);
  }
}

export async function getJobBySlug(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  try {
    maybeRefreshPostedDates();
    const slug = String(req.params.slug || "");
    let job =
      (await Job.findOne({ slug, status: "Active" })) ||
      (await Job.findOne({ previousSlugs: slug, status: "Active" }));
    let placePin = "";
    if (!job) {
      const pin = slug.match(/-(\d{6})(?=-|$)/)?.[1] || "";
      if (pin) {
        const candidates = await Job.find({
          status: "Active",
          showEverywhere: true,
        });
        job =
          candidates.find(
            (item) => slugForPlace(item.slug, item.pincode, pin) === slug,
          ) || null;
        if (job) placePin = pin;
      } else {
        // Canonical/sitemap URLs omit the seed pincode (blinkit-delivery-job).
        const base = slugWithoutPincode(slug);
        if (base) {
          const escaped = base.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
          const candidates = await Job.find({
            status: "Active",
            showEverywhere: true,
            slug: { $regex: `^${escaped}(-\\d{6})?$` },
          });
          job =
            candidates.find(
              (item) => slugWithoutPincode(item.slug) === base,
            ) || null;
        }
      }
    }
    if (!job || isPausedCategory(job.category)) {
      res.status(404).json({ error: "Job not found." });
      return;
    }
    const place = placePin ? getIndiaPincode(placePin) : undefined;
    const logos = await logosFor([job.companyId]);
    res.json({
      job: serializeJob(job, {
        logo: logos.get(job.companyId) || "",
        ...(placePin
          ? {
              slug,
              pincode: placePin,
              locality: place?.locality ?? "",
              city: place?.city ?? "",
              lat: place?.lat,
              lng: place?.lng,
            }
          : {}),
      }),
    });
  } catch (err) {
    next(err);
  }
}

export async function getJobsByPincode(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  try {
    const pin = String(req.params.pincode || "");
    const jobs = (await getActiveJobs()).filter(
      (job) =>
        !isPausedCategory(job.category) &&
        (job.pincode === pin || job.showEverywhere),
    );
    const place = getIndiaPincode(pin);
    const logos = await logosFor(jobs.map((job) => job.companyId));
    res.setHeader("Cache-Control", "public, max-age=30");
    res.json({
      jobs: jobs.map((job) =>
        job.showEverywhere
          ? serializeJobList(job, {
              slug: slugForPlace(job.slug, job.pincode, pin),
              pincode: pin,
              locality: place?.locality ?? "",
              city: place?.city ?? "",
              lat: place?.lat,
              lng: place?.lng,
              logo: logos.get(job.companyId) || "",
            })
          : serializeJobList(job, { logo: logos.get(job.companyId) || "" }),
      ),
    });
  } catch (err) {
    next(err);
  }
}
