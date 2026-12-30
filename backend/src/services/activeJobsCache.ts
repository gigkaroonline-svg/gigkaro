import { Job } from "../models/Job.js";
import { Company } from "../models/Company.js";

/** Fields the public jobs list, pincode hub, and sitemap actually use. */
const LIST_PROJECTION = {
  slug: 1,
  title: 1,
  company: 1,
  companyId: 1,
  initials: 1,
  color: 1,
  category: 1,
  city: 1,
  locality: 1,
  pincode: 1,
  lat: 1,
  lng: 1,
  distanceKm: 1,
  salaryMin: 1,
  salaryMax: 1,
  salaryType: 1,
  incentiveMax: 1,
  openings: 1,
  immediateJoining: 1,
  vehicle: 1,
  verified: 1,
  employmentType: 1,
  shift: 1,
  postedAt: 1,
  status: 1,
  showEverywhere: 1,
} as const;

export type CachedActiveJob = {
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
  status?: string;
  showEverywhere?: boolean;
};

const TTL_MS = 30_000;

let jobs: CachedActiveJob[] = [];
let logos = new Map<string, string>();
let loadedAt = 0;
let dirty = false;
let inflight: Promise<void> | null = null;

async function loadActiveJobs() {
  dirty = false;
  const [rows, companies] = await Promise.all([
    Job.find({ status: "Active" }).select(LIST_PROJECTION).lean(),
    Company.find({}).select("key logo").lean(),
  ]);
  jobs = rows as CachedActiveJob[];
  logos = new Map(
    companies.map((row) => [String(row.key || ""), String(row.logo || "")]),
  );
  loadedAt = Date.now();
  if (dirty) await loadActiveJobs();
}

function refresh() {
  if (!inflight) {
    inflight = loadActiveJobs()
      .catch((err) => {
        console.error(
          "[active-jobs-cache] refresh failed",
          err instanceof Error ? err.message : err,
        );
      })
      .finally(() => {
        inflight = null;
        if (dirty) void refresh();
      });
  }
  return inflight;
}

export async function getActiveJobs() {
  if (jobs.length) {
    if (Date.now() - loadedAt >= TTL_MS) void refresh();
    return jobs;
  }
  await refresh();
  return jobs;
}

export function getCachedCompanyLogos() {
  return logos;
}

export function invalidateActiveJobsCache() {
  loadedAt = 0;
  dirty = true;
  void refresh();
}

export function startActiveJobsCache() {
  void refresh();
  setInterval(() => {
    loadedAt = 0;
    void refresh();
  }, TTL_MS);
  console.log("Active jobs cache armed (30s refresh).");
}
