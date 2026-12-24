/**
 * Schedules delivery + warehouse jobs across 8 cities × 20 localities.
 * 100 jobs per IST day for 30 days, each at a random time between
 * 09:00 and 20:00 IST. Jobs are saved as Pending approval with
 * scheduledActivateAt (jobPublishScheduler publishes them) and
 * scheduledExpireAt = go-live + 90 days (jobExpiryScheduler expires them).
 *
 * Dry run (default, no writes):
 *   npx tsx scripts/schedule-eight-city-jobs.ts
 * Write to the database:
 *   npx tsx scripts/schedule-eight-city-jobs.ts --apply
 * Optional first IST day:
 *   npx tsx scripts/schedule-eight-city-jobs.ts --start=2026-12-24 --apply
 *
 * Re-runs are safe: jobs that already went live are never touched.
 */
import "dotenv/config";
import { connectDb } from "../src/config/db.js";
import { Company } from "../src/models/Company.js";
import { Job } from "../src/models/Job.js";
import { eightCityLocalities, type LocalityPin } from "./data/eight-city-localities.js";

const BATCH_ID = "city8_m1";
const DAYS = 30;
const JOBS_PER_DAY = 100;
const TOTAL_JOBS = DAYS * JOBS_PER_DAY;
const EXPIRY_DAYS = 90;
const DELIVERY_SHARE = 0.6;
const WINDOW_START_MIN = 9 * 60;
const WINDOW_END_MIN = 20 * 60;
const MS_DAY = 24 * 60 * 60 * 1000;

type Category =
  | "delivery"
  | "maintenance"
  | "technician"
  | "electrician-plumber"
  | "field";

type Role = {
  title: string;
  category: Category;
  min: number;
  max: number;
  incentive: number;
  vehicle?: "Bike required" | "EV accepted" | "No vehicle required";
  /** Restrict to companies where the role makes sense; omit for any. */
  companies?: string[];
};

const quickCommerce = ["swiggy-instamart", "blinkit", "zepto", "bigbasket", "flipkart-minutes"];
const parcel = ["porter", "xpress-bees", "zippee", "pronto", "flipkart-minutes"];

const deliveryRoles: Role[] = [
  { title: "Delivery Boy", category: "delivery", min: 18000, max: 28000, incentive: 4000 },
  { title: "Delivery Partner", category: "delivery", min: 20000, max: 32000, incentive: 5000 },
  { title: "Bike Delivery Executive", category: "delivery", min: 19000, max: 30000, incentive: 4500 },
  { title: "Food Delivery Rider", category: "delivery", min: 18000, max: 30000, incentive: 5000, companies: ["swiggy"] },
  { title: "Grocery Delivery Partner", category: "delivery", min: 20000, max: 31000, incentive: 4500, companies: quickCommerce },
  { title: "Last Mile Delivery Executive", category: "delivery", min: 18000, max: 28000, incentive: 4000, companies: parcel },
  { title: "Hyperlocal Delivery Rider", category: "delivery", min: 19000, max: 30000, incentive: 4500, companies: ["swiggy", "porter", "pronto", "zippee", ...quickCommerce] },
  { title: "Quick Commerce Delivery Partner", category: "delivery", min: 20000, max: 32000, incentive: 5000, companies: quickCommerce },
  { title: "Parcel Delivery Executive", category: "delivery", min: 18000, max: 27000, incentive: 3500, companies: parcel },
  { title: "E-commerce Delivery Associate", category: "delivery", min: 18000, max: 28000, incentive: 4000, companies: ["xpress-bees", "zippee", "flipkart-minutes"] },
];

const homeServiceRoles: Role[] = [
  { title: "House Helper", category: "maintenance", min: 15000, max: 25000, incentive: 2500, vehicle: "No vehicle required" },
  { title: "Home Cleaning Partner", category: "maintenance", min: 16000, max: 26000, incentive: 3000, vehicle: "No vehicle required" },
  { title: "Housekeeping Associate", category: "maintenance", min: 15000, max: 24000, incentive: 2500, vehicle: "No vehicle required" },
  { title: "Deep Cleaning Specialist", category: "maintenance", min: 18000, max: 28000, incentive: 3500, vehicle: "No vehicle required" },
  { title: "Home Maintenance Worker", category: "maintenance", min: 15000, max: 25000, incentive: 2500, vehicle: "No vehicle required" },
  { title: "Home Service Partner", category: "field", min: 18000, max: 30000, incentive: 3500, vehicle: "No vehicle required" },
  { title: "Field Service Executive", category: "field", min: 18000, max: 28000, incentive: 3500, vehicle: "Bike required" },
  { title: "Home Appliance Technician", category: "technician", min: 20000, max: 34000, incentive: 4500, vehicle: "Bike required", companies: ["urban-company", "snabbit"] },
  { title: "AC Repair Technician", category: "technician", min: 22000, max: 36000, incentive: 5000, vehicle: "Bike required", companies: ["urban-company"] },
  { title: "Electrician", category: "electrician-plumber", min: 20000, max: 35000, incentive: 4000, vehicle: "Bike required", companies: ["urban-company", "snabbit"] },
  { title: "Plumber", category: "electrician-plumber", min: 18000, max: 32000, incentive: 4000, vehicle: "Bike required", companies: ["urban-company", "snabbit"] },
];

const deliveryCompanyKeys = [
  "swiggy",
  "swiggy-instamart",
  "blinkit",
  "zepto",
  "bigbasket",
  "flipkart-minutes",
  "porter",
  "pronto",
  "xpress-bees",
  "zippee",
];

const homeServiceCompanyKeys = ["snabbit", "pronto", "urban-company"];

type TitleFormat =
  | "plain"
  | "inLocality"
  | "company"
  | "localityCity"
  | "urgent"
  | "partTime"
  | "nearLocality"
  | "jobInCity"
  | "companyInLocality";

const titleFormats: TitleFormat[] = [
  "plain",
  "inLocality",
  "company",
  "localityCity",
  "urgent",
  "partTime",
  "nearLocality",
  "jobInCity",
  "companyInLocality",
];

const shifts = ["Morning", "Evening", "Flexible", "Night"] as const;

const deliveryRequirements = [
  "Must be at least 18 years old",
  "A smartphone with an active mobile number",
  "Valid driving licence and vehicle documents",
  "Basic familiarity with your local area",
];

const homeServiceRequirements = [
  "Must be at least 18 years old",
  "A smartphone with an active mobile number",
  "Aadhaar card for verification",
  "Polite, punctual, and comfortable working at customer homes",
];

/** Seeded PRNG so a re-run on the same start day yields the same plan. */
function mulberry32(seed: number) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function hashString(value: string) {
  let h = 2166136261;
  for (let i = 0; i < value.length; i += 1) {
    h ^= value.charCodeAt(i);
    h = Math.imul(h, 16777619);
  }
  return h >>> 0;
}

function shuffle<T>(items: T[], rand: () => number) {
  const out = [...items];
  for (let i = out.length - 1; i > 0; i -= 1) {
    const j = Math.floor(rand() * (i + 1));
    [out[i], out[j]] = [out[j], out[i]];
  }
  return out;
}

function pick<T>(items: readonly T[], rand: () => number) {
  return items[Math.floor(rand() * items.length)];
}

function slugify(value: string) {
  return value
    .toLowerCase()
    .normalize("NFKD")
    .replace(/[\u0300-\u036f]/g, "")
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "");
}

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

function addIstDays(day: string, days: number) {
  const [y, m, d] = day.split("-").map(Number);
  return new Date(Date.UTC(y, m - 1, d + days)).toISOString().slice(0, 10);
}

function istWallTime(day: string, minuteOfDay: number, second: number) {
  const hh = String(Math.floor(minuteOfDay / 60)).padStart(2, "0");
  const mm = String(minuteOfDay % 60).padStart(2, "0");
  const ss = String(second).padStart(2, "0");
  return new Date(`${day}T${hh}:${mm}:${ss}+05:30`);
}

/** Today if before 09:00 IST, otherwise tomorrow. */
function defaultStartDay(now = new Date()) {
  const { day, hour, minute } = istParts(now);
  return hour * 60 + minute < WINDOW_START_MIN ? day : addIstDays(day, 1);
}

function roundTo500(value: number) {
  return Math.round(value / 500) * 500;
}

function buildTitle(
  format: TitleFormat,
  role: Role,
  companyName: string,
  pin: LocalityPin,
  city: string,
) {
  switch (format) {
    case "plain":
      return role.title;
    case "inLocality":
      return `${role.title} in ${pin.locality}`;
    case "company":
      return `${companyName} ${role.title}`;
    case "localityCity":
      return `${role.title} – ${pin.locality}, ${city}`;
    case "urgent":
      return `Urgent Hiring: ${role.title}`;
    case "partTime":
      return `Part-Time ${role.title}`;
    case "nearLocality":
      return `${role.title} near ${pin.locality}`;
    case "jobInCity":
      return `${role.title} Job in ${city}`;
    case "companyInLocality":
      return `${companyName} ${role.title} in ${pin.locality}`;
  }
}

function buildDescription(
  role: Role,
  companyName: string,
  pin: LocalityPin,
  city: string,
  rand: () => number,
) {
  const where = `${pin.locality}, ${city}`;
  const roleLower = role.title.toLowerCase();
  if (role.category === "delivery") {
    return pick(
      [
        `${companyName} is hiring a ${roleLower} in ${where}. Deliver orders across your local zone, keep the partner app updated, and earn with clear daily payouts.`,
        `Join ${companyName} as a ${roleLower} around ${where}. Pick up orders from nearby stores, deliver them on time, and earn extra with per-order incentives.`,
        `${companyName} needs a ${roleLower} for ${where}. Choose shifts that suit you, ride within your neighbourhood, and get weekly payouts with incentives.`,
      ],
      rand,
    );
  }
  return pick(
    [
      `${companyName} is hiring a ${roleLower} in ${where}. Serve verified household bookings near your area, choose flexible shifts, and get timely payouts with incentives.`,
      `Join ${companyName} as a ${roleLower} around ${where}. Complete home service visits on time, use the partner app for bookings, and earn steady weekly income.`,
      `${companyName} needs a ${roleLower} for ${where}. Training and onboarding support are provided, with regular bookings close to your neighbourhood.`,
    ],
    rand,
  );
}

type PlannedJob = {
  city: string;
  pin: LocalityPin;
  role: Role;
  companyKey: string;
  format: TitleFormat;
};

function planLocalityJobs(
  city: string,
  pin: LocalityPin,
  count: number,
  deliveryKeys: string[],
  warehouseKeys: string[],
  rand: () => number,
): PlannedJob[] {
  const deliveryCount = Math.round(count * DELIVERY_SHARE);
  const pairs = (roles: Role[], keys: string[]) =>
    shuffle(
      roles.flatMap((role) =>
        keys
          .filter((k) => !role.companies || role.companies.includes(k))
          .map((companyKey) => ({ role, companyKey })),
      ),
      rand,
    );
  const delivery = pairs(deliveryRoles, deliveryKeys).slice(0, deliveryCount);
  const homeService = pairs(homeServiceRoles, warehouseKeys).slice(
    0,
    count - delivery.length,
  );
  const formats = shuffle(
    Array.from({ length: count }, (_, i) => titleFormats[i % titleFormats.length]),
    rand,
  );
  return [...delivery, ...homeService].map((pair, i) => ({
    city,
    pin,
    role: pair.role,
    companyKey: pair.companyKey,
    format: formats[i],
  }));
}

function argValue(name: string) {
  const hit = process.argv.find((arg) => arg.startsWith(`--${name}=`));
  return hit ? hit.slice(name.length + 3) : "";
}

async function main() {
  const apply = process.argv.includes("--apply");
  const startDay = argValue("start") || defaultStartDay();
  if (!/^\d{4}-\d{2}-\d{2}$/.test(startDay)) {
    throw new Error(`Invalid --start day: ${startDay}`);
  }

  await connectDb();

  if (apply) {
    await Company.updateOne(
      { key: "urban-company" },
      {
        $setOnInsert: {
          key: "urban-company",
          name: "Urban Company",
          initials: "uc",
          color: "slate",
          active: true,
        },
      },
      { upsert: true },
    );
  }

  const allKeys = [...new Set([...deliveryCompanyKeys, ...homeServiceCompanyKeys])];
  const companies = await Company.find({
    key: { $in: allKeys },
    active: { $ne: false },
  }).lean();
  const byKey = new Map<
    string,
    { key: string; name: string; initials: string; color: string }
  >(companies.map((c) => [c.key, c]));
  if (!byKey.has("urban-company")) {
    byKey.set("urban-company", {
      key: "urban-company",
      name: "Urban Company",
      initials: "uc",
      color: "slate",
    });
  }
  for (const key of allKeys) {
    if (!byKey.has(key)) console.warn(`Skip company missing/inactive: ${key}`);
  }
  const deliveryKeys = deliveryCompanyKeys.filter((k) => byKey.has(k));
  const homeServiceKeys = homeServiceCompanyKeys.filter((k) => byKey.has(k));
  if (!deliveryKeys.length || !homeServiceKeys.length) {
    throw new Error("Need at least one active delivery and home-service company");
  }

  const rand = mulberry32(hashString(`${BATCH_ID}:${startDay}`));

  const pins = eightCityLocalities.flatMap((c) =>
    c.localities.map((pin) => ({ city: c.city, pin })),
  );
  const base = Math.floor(TOTAL_JOBS / pins.length);
  const extra = TOTAL_JOBS % pins.length;
  const extraIdx = new Set(
    shuffle(
      pins.map((_, i) => i),
      rand,
    ).slice(0, extra),
  );

  const planned = pins.flatMap(({ city, pin }, i) =>
    planLocalityJobs(
      city,
      pin,
      base + (extraIdx.has(i) ? 1 : 0),
      deliveryKeys,
      homeServiceKeys,
      rand,
    ),
  );
  if (planned.length !== TOTAL_JOBS) {
    throw new Error(`Planned ${planned.length} jobs, expected ${TOTAL_JOBS}`);
  }

  // Mix cities and categories within each day, then give every job a
  // random IST time inside the publish window.
  const ordered = shuffle(planned, rand);
  const windowMins = WINDOW_END_MIN - WINDOW_START_MIN;
  const schedule = Array.from({ length: DAYS }, (_, d) => {
    const day = addIstDays(startDay, d);
    return Array.from({ length: JOBS_PER_DAY }, () =>
      istWallTime(
        day,
        WINDOW_START_MIN + Math.floor(rand() * windowMins),
        Math.floor(rand() * 60),
      ),
    ).sort((a, b) => a.getTime() - b.getTime());
  }).flat();

  const docs = ordered.map((job, index) => {
    const company = byKey.get(job.companyKey)!;
    const seq = String(index + 1).padStart(4, "0");
    const activateAt = schedule[index];
    const activateDay = istParts(activateAt).day;
    const partTime = job.format === "partTime";
    const urgent = job.format === "urgent";
    const isDelivery = job.role.category === "delivery";
    const jitter = 0.9 + rand() * 0.2;
    return {
      jobKey: `${BATCH_ID}_${seq}`,
      slug: `${slugify(job.role.title)}-${slugify(job.companyKey)}-${slugify(job.pin.locality)}-${job.pin.pincode}-${seq}`,
      title: buildTitle(job.format, job.role, company.name, job.pin, job.city),
      company: company.name,
      companyId: company.key,
      initials: company.initials || company.name.slice(0, 2).toLowerCase(),
      color: company.color || "blue",
      category: job.role.category,
      city: job.city,
      locality: job.pin.locality,
      pincode: job.pin.pincode,
      lat: job.pin.lat + (index % 17) * 0.0001,
      lng: job.pin.lng + (index % 17) * 0.0001,
      distanceKm: 0,
      salaryMin: roundTo500(job.role.min * jitter),
      salaryMax: roundTo500(job.role.max * jitter),
      salaryType: "monthly" as const,
      incentiveMax: job.role.incentive,
      openings: 5 + Math.floor(rand() * 36),
      immediateJoining: urgent || rand() < 0.7,
      vehicle: job.role.vehicle
        ? job.role.vehicle
        : isDelivery
          ? rand() < 0.25
            ? ("EV accepted" as const)
            : ("Bike required" as const)
          : ("No vehicle required" as const),
      verified: true,
      employmentType: partTime
        ? ("Part-time" as const)
        : rand() < 0.7
          ? ("Full-time" as const)
          : ("Flexible" as const),
      shift: pick(shifts, rand),
      postedAt: activateDay,
      description: buildDescription(job.role, company.name, job.pin, job.city, rand),
      requirements: isDelivery ? deliveryRequirements : homeServiceRequirements,
      status: "Pending approval" as const,
      showEverywhere: false,
      scheduledActivateAt: activateAt,
      scheduledExpireAt: new Date(activateAt.getTime() + EXPIRY_DAYS * MS_DAY),
    };
  });

  const existing = await Job.find({
    $or: [
      { jobKey: { $in: docs.map((d) => d.jobKey) } },
      { slug: { $in: docs.map((d) => d.slug) } },
    ],
  })
    .select("jobKey slug status")
    .lean();
  const existingByKey = new Map(existing.map((j) => [j.jobKey, j]));
  const slugClash = existing.filter(
    (j) => !String(j.jobKey || "").startsWith(`${BATCH_ID}_`),
  );
  if (slugClash.length) {
    throw new Error(
      `Slug already used by other jobs: ${slugClash.map((j) => j.slug).slice(0, 5).join(", ")}`,
    );
  }
  const writable = docs.filter((d) => {
    const prev = existingByKey.get(d.jobKey);
    return !prev || prev.status === "Pending approval";
  });
  const skippedLive = docs.length - writable.length;

  const countBy = (key: (d: (typeof docs)[number]) => string) => {
    const map = new Map<string, number>();
    for (const d of docs) map.set(key(d), (map.get(key(d)) || 0) + 1);
    return [...map.entries()].sort();
  };

  console.log(`Mode: ${apply ? "APPLY (writing to database)" : "DRY RUN (no writes)"}`);
  console.log(`Start day (IST): ${startDay} · ${DAYS} days · ${JOBS_PER_DAY}/day · ${TOTAL_JOBS} jobs`);
  console.log(`First go-live: ${schedule[0].toISOString()} | Last: ${schedule[schedule.length - 1].toISOString()}`);
  console.log(`Expiry: ${EXPIRY_DAYS} days after each go-live (last expiry ${docs[docs.length - 1].scheduledExpireAt.toISOString().slice(0, 10)})`);
  console.log("By city:", countBy((d) => d.city).map(([k, v]) => `${k} ${v}`).join(" · "));
  console.log("By category:", countBy((d) => d.category).map(([k, v]) => `${k} ${v}`).join(" · "));
  const perDay = countBy((d) => istParts(d.scheduledActivateAt).day);
  console.log(`Days scheduled: ${perDay.length} (min ${Math.min(...perDay.map(([, v]) => v))}, max ${Math.max(...perDay.map(([, v]) => v))} per day)`);
  console.log(`Existing batch jobs already live (left untouched): ${skippedLive}`);
  console.log("Sample titles:");
  for (const d of docs.slice(0, 15)) {
    const t = d.scheduledActivateAt.toLocaleString("en-IN", { timeZone: "Asia/Kolkata" });
    console.log(`  ${t} | ${d.title} | ${d.company} | ${d.locality}, ${d.city}`);
  }

  if (!apply) {
    console.log("\nDry run only. Re-run with --apply to save these jobs.");
    process.exit(0);
  }

  const CHUNK = 500;
  let written = 0;
  for (let i = 0; i < writable.length; i += CHUNK) {
    const chunk = writable.slice(i, i + CHUNK);
    await Job.bulkWrite(
      chunk.map((doc) => ({
        updateOne: {
          filter: { jobKey: doc.jobKey },
          update: { $set: doc },
          upsert: true,
        },
      })),
      { ordered: false },
    );
    written += chunk.length;
    console.log(`  saved ${written}/${writable.length}`);
  }
  console.log(`Done. Saved ${written} scheduled jobs (Pending approval).`);
  process.exit(0);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
