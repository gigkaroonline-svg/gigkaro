/**
 * Upserts 200 city-pinned Ahmedabad/Surat delivery jobs as Pending approval,
 * with scheduledActivateAt spaced across 3 IST days (09:00–20:00).
 *
 * Run: npx tsx scripts/seed-ahmedabad-surat-delivery-jobs.ts
 */
import "dotenv/config";
import { connectDb } from "../src/config/db.js";
import { locationCatalog } from "../src/data/taxonomy.js";
import { Company } from "../src/models/Company.js";
import { Job } from "../src/models/Job.js";

const TOTAL_JOBS = 200;
const SCHEDULE_DAYS = 3;
const WINDOW_START_MIN = 9 * 60;
const WINDOW_END_MIN = 20 * 60;

const companyKeys = [
  "swiggy",
  "swiggy-instamart",
  "blinkit",
  "zepto",
  "bigbasket",
  "flipkart-minutes",
  "xpress-bees",
  "zippee",
  "porter",
  "pronto",
] as const;

const titles = [
  "Delivery Boy",
  "Delivery Partner",
  "Bike Delivery Executive",
  "Food Delivery Rider",
  "Grocery Delivery Partner",
  "Last Mile Delivery Boy",
  "Hyperlocal Delivery Rider",
  "Quick Commerce Delivery Partner",
] as const;

const salaryByTitle: Record<
  (typeof titles)[number],
  { min: number; max: number; incentive: number }
> = {
  "Delivery Boy": { min: 18000, max: 28000, incentive: 4000 },
  "Delivery Partner": { min: 20000, max: 32000, incentive: 5000 },
  "Bike Delivery Executive": { min: 19000, max: 30000, incentive: 4500 },
  "Food Delivery Rider": { min: 18000, max: 30000, incentive: 5000 },
  "Grocery Delivery Partner": { min: 20000, max: 31000, incentive: 4500 },
  "Last Mile Delivery Boy": { min: 18000, max: 28000, incentive: 4000 },
  "Hyperlocal Delivery Rider": { min: 19000, max: 30000, incentive: 4500 },
  "Quick Commerce Delivery Partner": { min: 20000, max: 32000, incentive: 5000 },
};

const shifts = ["Morning", "Evening", "Flexible", "Night"] as const;
const employmentTypes = ["Full-time", "Flexible", "Part-time"] as const;

const baseRequirements = [
  "Must be at least 18 years old",
  "A smartphone with an active mobile number",
  "Basic familiarity with your local area",
  "Valid driving licence and vehicle documents",
];

type PinRow = {
  city: string;
  locality: string;
  pincode: string;
  lat: number;
  lng: number;
};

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

/** IST calendar day YYYY-MM-DD + N days. */
function addIstDays(day: string, days: number) {
  const [y, m, d] = day.split("-").map(Number);
  const utc = Date.UTC(y, m - 1, d + days);
  const parts = new Intl.DateTimeFormat("en-GB", {
    timeZone: "UTC",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).formatToParts(new Date(utc));
  const get = (type: string) =>
    parts.find((p) => p.type === type)?.value || "00";
  return `${get("year")}-${get("month")}-${get("day")}`;
}

/** Instant for an IST wall-clock on a given calendar day. */
function istWallTime(day: string, hour: number, minute: number) {
  return new Date(
    `${day}T${String(hour).padStart(2, "0")}:${String(minute).padStart(2, "0")}:00+05:30`,
  );
}

/**
 * First drip day: today if still before 09:00 IST, else tomorrow.
 */
function firstScheduleDay(now = new Date()) {
  const { day, hour, minute } = istParts(now);
  const mins = hour * 60 + minute;
  return mins < WINDOW_START_MIN ? day : addIstDays(day, 1);
}

/** 200 activate times across 3 IST days, evenly spaced in 09:00–20:00. */
function buildActivateTimes(count: number, startDay: string) {
  const perDay = Array.from({ length: SCHEDULE_DAYS }, (_, i) =>
    Math.floor(count / SCHEDULE_DAYS) + (i < count % SCHEDULE_DAYS ? 1 : 0),
  );
  const windowMins = WINDOW_END_MIN - WINDOW_START_MIN;
  const times: Date[] = [];

  for (let dayIndex = 0; dayIndex < SCHEDULE_DAYS; dayIndex += 1) {
    const n = perDay[dayIndex];
    const day = addIstDays(startDay, dayIndex);
    for (let i = 0; i < n; i += 1) {
      const offset =
        n <= 1
          ? 0
          : Math.min(
              windowMins - 1,
              Math.floor((i * windowMins) / n),
            );
      const hour = Math.floor((WINDOW_START_MIN + offset) / 60);
      const minute = (WINDOW_START_MIN + offset) % 60;
      times.push(istWallTime(day, hour, minute));
    }
  }

  return times;
}

function gujaratPins(): PinRow[] {
  return locationCatalog
    .filter((l) => l.city === "Ahmedabad" || l.city === "Surat")
    .map((l) => ({
      city: l.city,
      locality: l.locality,
      pincode: l.pincode,
      lat: l.lat,
      lng: l.lng,
    }));
}

type Combo = {
  companyKey: string;
  title: (typeof titles)[number];
  pin: PinRow;
};

function buildCombos(pins: PinRow[], activeKeys: string[]): Combo[] {
  const combos: Combo[] = [];
  for (const companyKey of activeKeys) {
    for (const title of titles) {
      for (const pin of pins) {
        combos.push({ companyKey, title, pin });
      }
    }
  }
  // Stable order so re-runs map the same jobKey → same combo.
  combos.sort((a, b) => {
    const ak = `${a.pin.pincode}|${a.companyKey}|${a.title}`;
    const bk = `${b.pin.pincode}|${b.companyKey}|${b.title}`;
    return ak.localeCompare(bk);
  });

  if (combos.length >= TOTAL_JOBS) {
    return combos.slice(0, TOTAL_JOBS);
  }

  // Fewer unique rows than 200: cycle the pool with distinct jobKeys/slugs.
  const pool = [...combos];
  let i = 0;
  while (combos.length < TOTAL_JOBS && pool.length) {
    combos.push(pool[i % pool.length]);
    i += 1;
  }
  return combos.slice(0, TOTAL_JOBS);
}

async function main() {
  await connectDb();

  const pins = gujaratPins();
  if (pins.length < 1) {
    throw new Error("No Ahmedabad/Surat pins in locationCatalog");
  }

  const companies = await Company.find({
    key: { $in: [...companyKeys] },
    active: { $ne: false },
  });
  const byKey = new Map(companies.map((c) => [c.key, c]));
  const activeKeys = companyKeys.filter((k) => byKey.has(k));
  if (!activeKeys.length) {
    throw new Error("No active delivery companies found for seed keys");
  }
  for (const key of companyKeys) {
    if (!byKey.has(key)) {
      console.warn(`Skip company missing/inactive: ${key}`);
    }
  }

  const combos = buildCombos(pins, activeKeys);
  if (combos.length < TOTAL_JOBS) {
    throw new Error(
      `Could only build ${combos.length} combos; need ${TOTAL_JOBS}`,
    );
  }

  const startDay = firstScheduleDay();
  const activateTimes = buildActivateTimes(TOTAL_JOBS, startDay);
  if (activateTimes.length !== TOTAL_JOBS) {
    throw new Error(
      `Expected ${TOTAL_JOBS} activate times, got ${activateTimes.length}`,
    );
  }

  let upserted = 0;
  const dayCounts = new Map<string, number>();

  for (let index = 0; index < combos.length; index += 1) {
    const { companyKey, title, pin } = combos[index];
    const company = byKey.get(companyKey);
    if (!company) continue;

    const pay = salaryByTitle[title];
    const titleSlug = slugify(title);
    const companySlug = slugify(companyKey);
    const localitySlug = slugify(pin.locality);
    const seq = String(index + 1).padStart(3, "0");
    const slug = `${titleSlug}-${companySlug}-${localitySlug}-${pin.pincode}-${seq}`;
    const jobKey = `amd_surat_delivery_${seq}`;
    const activateAt = activateTimes[index];
    const activateDay = activateAt
      .toLocaleString("en-CA", {
        timeZone: "Asia/Kolkata",
        year: "numeric",
        month: "2-digit",
        day: "2-digit",
      })
      .slice(0, 10);
    dayCounts.set(activateDay, (dayCounts.get(activateDay) || 0) + 1);

    const payload = {
      jobKey,
      slug,
      title,
      company: company.name,
      companyId: company.key,
      initials: company.initials || company.name.slice(0, 2).toLowerCase(),
      color: company.color || "blue",
      category: "delivery",
      city: pin.city,
      locality: pin.locality,
      pincode: pin.pincode,
      lat: pin.lat + (index % 17) * 0.0001,
      lng: pin.lng + (index % 17) * 0.0001,
      distanceKm: 0,
      salaryMin: pay.min,
      salaryMax: pay.max,
      salaryType: "monthly" as const,
      incentiveMax: pay.incentive,
      openings: 15 + (index % 20),
      immediateJoining: true,
      vehicle: "Bike required" as const,
      verified: true,
      employmentType: employmentTypes[index % employmentTypes.length],
      shift: shifts[index % shifts.length],
      postedAt: activateDay,
      description: `${company.name} is hiring a ${title.toLowerCase()} in ${pin.locality}, ${pin.city}. Deliver orders across your local zone, keep the partner app updated, and earn with clear daily payouts.`,
      requirements: baseRequirements,
      status: "Pending approval" as const,
      showEverywhere: false,
      scheduledActivateAt: activateAt,
    };

    await Job.findOneAndUpdate(
      { $or: [{ jobKey }, { slug }] },
      payload,
      { upsert: true, new: true, setDefaultsOnInsert: true },
    );
    upserted += 1;
  }

  console.log(`Done. Upserted ${upserted} Ahmedabad/Surat delivery jobs.`);
  console.log(`Schedule start day (IST): ${startDay}`);
  console.log(
    `First activate: ${activateTimes[0]?.toISOString()} | Last: ${activateTimes[activateTimes.length - 1]?.toISOString()}`,
  );
  for (const [day, count] of [...dayCounts.entries()].sort()) {
    console.log(`  ${day}: ${count} jobs`);
  }
  process.exit(0);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
