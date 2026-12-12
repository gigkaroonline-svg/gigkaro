import { Application } from "../models/Application.js";
import { PartnerCheckSettings } from "../models/PartnerCheckSettings.js";
import { PartnerLead, type PartnerLeadDoc } from "../models/PartnerLead.js";
import { SheetSource } from "../models/SheetSource.js";
import {
  normalizeIndianMobile,
  vahanCityName,
  vahanClientName,
} from "../data/vahanClients.js";
import { readSheet, sheetsConfigured } from "./sheets.js";
import {
  partnerLocations,
  riderDetails,
  submitReferral,
  vahanConfigured,
} from "./vahan.js";

const DAY_MS = 24 * 60 * 60 * 1000;
const WAIT_MS = 30 * 60 * 1000;
const RIDER_CHECK_MINUTES = [5, 15, 30, 60];

export async function configuredCheckCompanies() {
  const settings = await PartnerCheckSettings.findOne({ key: "default" }).lean();
  const names: string[] = [];
  for (const value of settings?.companies || []) {
    const official = vahanClientName(value);
    if (official && !names.includes(official)) names.push(official);
  }
  return names.slice(0, 5);
}

async function checkTargets(fallback: string | null) {
  const configured = await configuredCheckCompanies();
  if (configured.length) return configured;
  return fallback ? [fallback] : [];
}

type LeadStatus = PartnerLeadDoc["status"];

function submitStatusLabel(value?: string) {
  if (value === "unique") return "Unique";
  if (value === "not_unique") return "Already referred";
  return "—";
}

function pollStatusLabel(status: LeadStatus) {
  if (status === "unique") return "Unique";
  if (status === "not_unique") return "Already referred";
  if (status === "queued" || status === "waiting") return "Pending";
  if (status === "needs_locality") return "Needs locality";
  if (status === "failed") return "Check failed";
  return "—";
}

function applicationView(lead: {
  status: LeadStatus;
  clientName: string;
  partnerStatus?: string;
  submitStatus?: string;
  lastError?: string;
}) {
  const submit = submitStatusLabel(lead.submitStatus);
  const poll = pollStatusLabel(lead.status);
  const detail =
    lead.status === "failed" && lead.lastError
      ? lead.lastError
      : `Submit: ${submit} · Poll: ${poll}`;
  return {
    status: lead.status,
    clientName: lead.clientName,
    detail,
    checkedAt: new Date(),
  };
}

async function mirrorLead(lead: PartnerLeadDoc) {
  if (!lead.applicationIds?.length) return;
  await Application.updateMany(
    { _id: { $in: lead.applicationIds } },
    { $set: { partnerCheck: applicationView(lead) } },
  );
}

export function normalizeRecruiterKey(value: string) {
  return String(value || "")
    .trim()
    .toLowerCase()
    .replace(/\s+/g, " ");
}

export function normalizeManagerKey(value: string) {
  return String(value || "").trim().toLowerCase();
}

async function applyLeadMeta(
  lead: PartnerLeadDoc,
  input: {
    applicationId?: { toString(): string };
    name: string;
    companyKey: string;
    city: string;
    locality: string;
    recruiterName: string;
    recruiterKey: string;
    managerEmail?: string;
    managerKey?: string;
    syncRecruiter?: boolean;
    status?: LeadStatus;
    lastError?: string;
    priority?: number;
  },
) {
  let dirty = false;
  if (input.name && lead.name !== input.name) {
    lead.name = input.name;
    dirty = true;
  }
  if (input.companyKey && lead.companyKey !== input.companyKey) {
    lead.companyKey = input.companyKey;
    dirty = true;
  }
  if (input.city && lead.city !== input.city) {
    lead.city = input.city;
    dirty = true;
  }
  if (input.locality && lead.locality !== input.locality) {
    lead.locality = input.locality;
    dirty = true;
  }
  if (input.syncRecruiter) {
    if (lead.recruiterName !== input.recruiterName || lead.recruiterKey !== input.recruiterKey) {
      lead.recruiterName = input.recruiterName;
      lead.recruiterKey = input.recruiterKey;
      dirty = true;
    }
    const managerEmail = String(input.managerEmail || "").trim();
    const managerKey = input.managerKey || normalizeManagerKey(managerEmail);
    if (lead.managerEmail !== managerEmail || lead.managerKey !== managerKey) {
      lead.managerEmail = managerEmail;
      lead.managerKey = managerKey;
      dirty = true;
    }
  } else if (
    input.recruiterName &&
    (lead.recruiterName !== input.recruiterName || lead.recruiterKey !== input.recruiterKey)
  ) {
    lead.recruiterName = input.recruiterName;
    lead.recruiterKey = input.recruiterKey;
    dirty = true;
  }
  if (input.priority && lead.priority !== input.priority) {
    lead.priority = input.priority;
    dirty = true;
  }
  if (
    input.status &&
    lead.status === "failed" &&
    (input.status === "queued" || input.status === "needs_locality")
  ) {
    lead.status = input.status;
    lead.attempts = 0;
    lead.partnerStatus = "";
    lead.lastError = input.lastError || "";
    lead.set("nextCheckAt", null);
    dirty = true;
  } else if (
    input.lastError !== undefined &&
    lead.status === "needs_locality" &&
    lead.lastError !== input.lastError
  ) {
    lead.lastError = input.lastError || "";
    dirty = true;
  }
  if (dirty) await lead.save();
  if (input.applicationId) {
    await PartnerLead.updateOne(
      { _id: lead._id },
      { $addToSet: { applicationIds: input.applicationId } },
    );
    lead.applicationIds = [...(lead.applicationIds || []), input.applicationId as never];
  }
  await mirrorLead(lead);
  return lead;
}

async function rememberLead(input: {
  source: "gigkaro" | "gsheet";
  sourceRef: string;
  applicationId?: { toString(): string };
  name: string;
  phone: string;
  companyKey: string;
  clientName: string;
  city: string;
  locality: string;
  recruiterName?: string;
  managerEmail?: string;
  status: LeadStatus;
  lastError?: string;
  priority?: number;
}) {
  const since = new Date(Date.now() - 60 * DAY_MS);
  const recruiterName = String(input.recruiterName || "").trim();
  const recruiterKey = normalizeRecruiterKey(recruiterName);
  const managerEmail = String(input.managerEmail || "").trim();
  const managerKey = normalizeManagerKey(managerEmail);
  const meta = {
    applicationId: input.applicationId,
    name: input.name,
    companyKey: input.companyKey,
    city: input.city,
    locality: input.locality,
    recruiterName,
    recruiterKey,
    managerEmail,
    managerKey,
    syncRecruiter: input.source === "gsheet",
    status: input.status,
    lastError: input.lastError,
    priority: input.priority,
  };

  // Exact sheet/gigkaro row key — always keep a document for this sourceRef.
  let lead = await PartnerLead.findOne({ source: input.source, sourceRef: input.sourceRef });
  if (lead) return applyLeadMeta(lead, meta);

  const sibling = await PartnerLead.findOne({
    phone: input.phone,
    clientName: input.clientName,
    createdAt: { $gte: since },
    status: { $ne: "failed" },
  }).sort({ createdAt: -1 });

  // GigKaro applications share one same-source lead per phone+company so Vahan is not re-run.
  if (sibling && input.source === "gigkaro" && sibling.source === "gigkaro") {
    return applyLeadMeta(sibling, meta);
  }

  // Keep a distinct source+sourceRef document. Copy settled/in-flight sibling results
  // so we do not submit the same rider twice across GigKaro vs sheet.
  let status: LeadStatus = input.status;
  let partnerStatus = "";
  let submitStatus = "";
  let lastError = input.lastError || "";
  let attempts = 0;
  let recommendationHistoryId = "";
  let scheduledInterviewId = "";
  let partnerUserId = "";
  let nextCheckAt: Date | undefined;
  let checkedAt: Date | undefined;
  if (sibling) {
    if (sibling.status === "unique" || sibling.status === "not_unique") {
      status = sibling.status;
      partnerStatus = sibling.partnerStatus || "";
      submitStatus = sibling.submitStatus || "";
      checkedAt = sibling.checkedAt || undefined;
      lastError = "";
    } else if (sibling.status === "waiting") {
      status = "waiting";
      partnerStatus = sibling.partnerStatus || "";
      submitStatus = sibling.submitStatus || "";
      recommendationHistoryId = sibling.recommendationHistoryId || "";
      scheduledInterviewId = sibling.scheduledInterviewId || "";
      partnerUserId = sibling.partnerUserId || "";
      attempts = sibling.attempts || 0;
      nextCheckAt = sibling.nextCheckAt || undefined;
      checkedAt = sibling.checkedAt || undefined;
      lastError = sibling.lastError || "";
    } else if (sibling.status === "queued") {
      // Defer behind the older queued sibling; submitLead also guards against doubles.
      status = "queued";
      nextCheckAt = sibling.nextCheckAt || new Date(Date.now() + WAIT_MS);
      lastError = "";
    } else if (sibling.status === "needs_locality" && !input.city) {
      status = "needs_locality";
      lastError = sibling.lastError || lastError;
    }
  }

  try {
    lead = await PartnerLead.create({
      source: input.source,
      sourceRef: input.sourceRef,
      applicationIds: input.applicationId ? [input.applicationId] : [],
      name: input.name,
      phone: input.phone,
      companyKey: input.companyKey,
      clientName: input.clientName,
      city: input.city,
      locality: input.locality,
      recruiterName,
      recruiterKey,
      managerEmail,
      managerKey,
      status,
      partnerStatus,
      submitStatus,
      recommendationHistoryId,
      scheduledInterviewId,
      partnerUserId,
      lastError,
      attempts,
      priority: input.priority || 1,
      nextCheckAt,
      checkedAt,
    });
    await mirrorLead(lead);
    return lead;
  } catch (err) {
    const code = err && typeof err === "object" && "code" in err ? (err as { code?: number }).code : 0;
    if (code !== 11000) throw err;
    const saved = await PartnerLead.findOne({ source: input.source, sourceRef: input.sourceRef });
    if (!saved) return null;
    return applyLeadMeta(saved, meta);
  }
}

export async function enqueueApplicationCheck(
  app: { _id: { toString(): string }; name: string; mobile: string },
  job: { company?: string; companyId?: string; city?: string; locality?: string },
) {
  const targets = await checkTargets(vahanClientName(job.company, job.companyId));
  if (!targets.length) return;
  const phone = normalizeIndianMobile(app.mobile);
  if (!phone) {
    await Application.updateOne(
      { _id: app._id },
      {
        $set: {
          partnerCheck: {
            status: "failed",
            clientName: targets[0],
            detail: "Phone must be a 10-digit mobile starting with 6, 7, 8 or 9.",
            checkedAt: new Date(),
          },
        },
      },
    );
    return;
  }
  const city = vahanCityName(job.city);
  for (const [index, clientName] of targets.entries()) {
    await rememberLead({
      source: "gigkaro",
      sourceRef: `${app._id.toString()}:${clientName}`,
      applicationId: app._id,
      name: app.name,
      phone,
      companyKey: job.companyId || "",
      clientName,
      city: city || "",
      locality: job.locality || "",
      status: city ? "queued" : "needs_locality",
      lastError: city ? "" : `City "${job.city || ""}" is not in the partner city list.`,
      priority: index + 1,
    });
  }
}

async function defer(lead: PartnerLeadDoc, minutes: number, error: string) {
  lead.attempts = (lead.attempts || 0) + 1;
  lead.lastError = error;
  if (lead.attempts >= 5 && lead.status === "queued") {
    lead.status = "failed";
  } else {
    lead.nextCheckAt = new Date(Date.now() + minutes * 60 * 1000);
  }
  await lead.save();
  await mirrorLead(lead);
}

async function resolveLocality(lead: PartnerLeadDoc) {
  if (!lead.city) {
    lead.status = "needs_locality";
    lead.lastError = "Choose a partner city before this rider can be checked.";
    lead.nextCheckAt = new Date(Date.now() + WAIT_MS);
    await lead.save();
    await mirrorLead(lead);
    return false;
  }
  const locations = await partnerLocations(lead.city, lead.clientName);
  const locality = locations[0]?.trim();
  if (locality) {
    lead.locality = locality;
    lead.lastError = "";
    if (lead.status === "needs_locality") lead.status = "queued";
    return true;
  }
  lead.status = "needs_locality";
  lead.lastError = `No partner localities for ${lead.clientName} in ${lead.city}.`;
  lead.nextCheckAt = new Date(Date.now() + WAIT_MS);
  await lead.save();
  await mirrorLead(lead);
  return false;
}

async function submitLead(lead: PartnerLeadDoc) {
  const ready = await resolveLocality(lead);
  if (!ready || lead.status === "needs_locality") return;

  const since = new Date(Date.now() - 60 * DAY_MS);
  const peer = await PartnerLead.findOne({
    _id: { $ne: lead._id },
    phone: lead.phone,
    clientName: lead.clientName,
    createdAt: { $gte: since },
    status: { $in: ["queued", "waiting", "unique", "not_unique"] },
  }).sort({ createdAt: 1 });
  if (peer) {
    if (peer.status === "unique" || peer.status === "not_unique") {
      lead.status = peer.status;
      lead.partnerStatus = peer.partnerStatus || "";
      lead.submitStatus = peer.submitStatus || lead.submitStatus || "";
      lead.lastError = "";
      lead.checkedAt = peer.checkedAt || new Date();
      lead.set("nextCheckAt", null);
      await lead.save();
      await mirrorLead(lead);
      return;
    }
    if (peer.status === "waiting") {
      lead.status = "waiting";
      lead.partnerStatus = peer.partnerStatus || "";
      lead.submitStatus = peer.submitStatus || lead.submitStatus || "";
      lead.recommendationHistoryId = peer.recommendationHistoryId || "";
      lead.scheduledInterviewId = peer.scheduledInterviewId || "";
      lead.partnerUserId = peer.partnerUserId || "";
      lead.attempts = peer.attempts || 0;
      lead.checkedAt = peer.checkedAt || lead.checkedAt;
      lead.nextCheckAt = peer.nextCheckAt || new Date(Date.now() + WAIT_MS);
      lead.lastError = peer.lastError || "";
      await lead.save();
      await mirrorLead(lead);
      return;
    }
    // Older queued peer owns the submit — retry after it moves to waiting/settled.
    if (peer.createdAt && lead.createdAt && peer.createdAt <= lead.createdAt) {
      lead.nextCheckAt = peer.nextCheckAt || new Date(Date.now() + WAIT_MS);
      await lead.save();
      return;
    }
  }

  const result = await submitReferral({
    name: lead.name || "Rider",
    phone: lead.phone,
    clientName: lead.clientName,
    city: lead.city,
    locality: lead.locality,
  });
  // Keep submit uniqueness for UI, but still poll riderDetails for the final poll status.
  if (typeof result.uniquenessStatus === "boolean") {
    lead.submitStatus = result.uniquenessStatus ? "unique" : "not_unique";
  }
  lead.recommendationHistoryId = result.recommendationHistoryId;
  lead.scheduledInterviewId = result.scheduledInterviewId;
  lead.partnerUserId = result.partnerUserId;
  lead.partnerStatus = "";
  lead.lastError = "";
  lead.status = "waiting";
  lead.attempts = 0;
  lead.checkedAt = new Date();
  lead.nextCheckAt = new Date(lead.checkedAt.getTime() + RIDER_CHECK_MINUTES[0] * 60 * 1000);
  await lead.save();
  await mirrorLead(lead);
}

function nextRiderCheck(lead: PartnerLeadDoc) {
  const minute = RIDER_CHECK_MINUTES[lead.attempts || 0];
  if (minute == null || !lead.checkedAt) return null;
  return new Date(lead.checkedAt.getTime() + minute * 60 * 1000);
}

async function settleLead(lead: PartnerLeadDoc) {
  const row = await riderDetails(lead.phone, lead.clientName);
  const raw = String(row?.status || "").trim();
  if (!raw) {
    lead.attempts = (lead.attempts || 0) + 1;
    lead.lastError = "Pending uniqueness from partner.";
    const due = nextRiderCheck(lead);
    if (!due) {
      lead.status = "failed";
      lead.lastError = "Partner uniqueness stayed pending.";
      lead.nextCheckAt = undefined;
    } else {
      lead.nextCheckAt = due;
    }
    await lead.save();
    await mirrorLead(lead);
    return;
  }
  // Final status only from /mitra/oauth/riderDetails (e.g. status: "unique").
  const normalized = raw.toLowerCase();
  lead.partnerStatus = raw;
  lead.status = normalized === "unique" ? "unique" : "not_unique";
  lead.lastError = "";
  lead.checkedAt = new Date();
  lead.nextCheckAt = undefined;
  await lead.save();
  await mirrorLead(lead);
}

async function processLeads() {
  const leads = await PartnerLead.find({
    status: { $in: ["queued", "waiting", "needs_locality"] },
    $or: [{ nextCheckAt: null }, { nextCheckAt: { $lte: new Date() } }],
  })
    .sort({ priority: 1, createdAt: 1 })
    .limit(8);
  for (const lead of leads) {
    try {
      if (lead.status === "waiting") await settleLead(lead);
      else await submitLead(lead);
    } catch (err) {
      if (err instanceof Error && err.name === "VahanRateLimit") return;
      const message = err instanceof Error ? err.message : "Partner check failed.";
      if (lead.status === "waiting") {
        lead.lastError = message;
        if ((lead.attempts || 0) >= RIDER_CHECK_MINUTES.length) {
          lead.status = "failed";
          lead.nextCheckAt = undefined;
        } else {
          lead.nextCheckAt = new Date(Date.now() + 60 * 1000);
        }
        await lead.save();
        await mirrorLead(lead);
        continue;
      }
      await defer(lead, 5, message);
    }
  }
}

function cell(row: string[], headers: string[], header: string) {
  const index = headers.findIndex((item) => item.trim().toLowerCase() === header.trim().toLowerCase());
  return index >= 0 ? String(row[index] || "").trim() : "";
}

export function sheetMatchToken(value: string) {
  const trimmed = value.trim().toLowerCase().replace(/,/g, "");
  return /^\d+\.0+$/.test(trimmed) ? trimmed.replace(/\.0+$/, "") : trimmed;
}

function escapeRegex(value: string) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

export function sheetRowKey(row: string[], headers: string[], phoneHeader: string) {
  const digits = cell(row, headers, phoneHeader).replace(/\D/g, "");
  if (digits) return `phone:${digits}`;
  const rest = row.map((value) => String(value || "").trim()).filter(Boolean);
  return rest.length ? `row:${rest.join("|").toLowerCase()}` : "";
}

function baselineKeysFor(rows: string[][], headers: string[], phoneHeader: string) {
  const keys = new Set<string>();
  for (const row of rows) {
    const key = sheetRowKey(row, headers, phoneHeader);
    if (key) keys.add(key);
  }
  return [...keys];
}

export async function captureSheetBaseline(id: string) {
  const source = await SheetSource.findById(id);
  if (!source || !source.skipExistingRows || source.baselineCaptured) return source;
  if (!sheetsConfigured()) return source;
  const rows = await readSheet(source.spreadsheetId, source.tab);
  const headers = (rows[0] || []).map((header) => String(header || ""));
  source.baselineKeys = baselineKeysFor(rows.slice(1), headers, source.columns?.phone || "Phone");
  source.baselineCaptured = true;
  source.rowsSeen = Math.max(0, rows.length - 1);
  source.lastError = "";
  source.lastSyncedAt = new Date();
  await source.save();
  return source;
}

export async function syncSheetSource(id: string) {
  const source = await SheetSource.findById(id);
  if (!source) throw new Error("Sheet not found.");
  if (!sheetsConfigured()) {
    source.lastError = "Google service account is not configured.";
    await source.save();
    return { source, added: 0 };
  }
  try {
    const rows = await readSheet(source.spreadsheetId, source.tab);
    const headers = (rows[0] || []).map((header) => String(header || ""));
    const phoneHeader = source.columns?.phone || "Phone";
    if (source.skipExistingRows && !source.baselineCaptured) {
      source.baselineKeys = baselineKeysFor(rows.slice(1), headers, phoneHeader);
      source.baselineCaptured = true;
      source.rowsSeen = Math.max(0, rows.length - 1);
      source.lastError = "";
      source.lastSyncedAt = new Date();
      await source.save();
      return { source, added: 0 };
    }
    const baseline = source.skipExistingRows ? new Set(source.baselineKeys || []) : null;
    const configured = await configuredCheckCompanies();
    const matchColumn = source.matchColumn?.trim() || "";
    const allowed = new Set((source.matchValues || []).map(sheetMatchToken).filter(Boolean));
    const useFilter = Boolean(matchColumn && allowed.size);
    const matchedPhones = new Set<string>();
    let added = 0;
    for (const row of rows.slice(1)) {
      const key = sheetRowKey(row, headers, phoneHeader);
      if (baseline?.has(key)) continue;
      if (useFilter && !allowed.has(sheetMatchToken(cell(row, headers, matchColumn)))) continue;
      const company = cell(row, headers, source.columns?.company || "Company");
      const named = vahanClientName(company);
      const targets: string[] = configured.length ? configured : named ? [named] : [];
      const phone = normalizeIndianMobile(cell(row, headers, source.columns?.phone || "Phone"));
      if (!targets.length || !phone) continue;
      matchedPhones.add(phone);
      const cityName = cell(row, headers, source.columns?.city || "City");
      const city = vahanCityName(cityName);
      const recruiterName = cell(
        row,
        headers,
        source.columns?.recruiter || "Recruiter",
      );
      const managerEmail = cell(
        row,
        headers,
        source.columns?.manager || "Manager email",
      );
      for (const [index, clientName] of targets.entries()) {
        const saved = await rememberLead({
          source: "gsheet",
          sourceRef: `${source.spreadsheetId}:${source.tab}:${phone}:${clientName}`,
          name: cell(row, headers, source.columns?.name || "Name"),
          phone,
          companyKey: company,
          clientName,
          city: city || "",
          locality: cell(row, headers, source.columns?.locality || "Locality"),
          recruiterName,
          managerEmail,
          status: city ? "queued" : "needs_locality",
          lastError: city ? "" : `City "${cityName}" is not in the partner city list.`,
          priority: index + 1,
        });
        if (saved) added += 1;
      }
    }
    if (useFilter && matchedPhones.size) {
      await PartnerLead.deleteMany({
        source: "gsheet",
        sourceRef: {
          $regex: `^${escapeRegex(source.spreadsheetId)}:${escapeRegex(source.tab)}:`,
        },
        phone: { $nin: [...matchedPhones] },
      });
    }
    source.rowsSeen = Math.max(0, rows.length - 1);
    source.lastError = "";
    source.lastSyncedAt = new Date();
    await source.save();
    return { source, added };
  } catch (err) {
    source.lastError = err instanceof Error ? err.message : "Could not read that sheet.";
    source.lastSyncedAt = new Date();
    await source.save();
    throw err;
  }
}

async function syncActiveSheets() {
  if (!sheetsConfigured()) return;
  const sources = await SheetSource.find({ active: true }).select("_id");
  for (const source of sources) {
    try {
      await syncSheetSource(source._id.toString());
    } catch (err) {
      console.error(
        "Sheet sync failed",
        err instanceof Error ? err.message : err,
      );
    }
  }
}

let running = false;
let lastSheetSync = 0;
let warned = false;

export function startPartnerChecks() {
  const tick = async () => {
    if (running) return;
    running = true;
    try {
      if (Date.now() - lastSheetSync > 2 * 60 * 1000) {
        lastSheetSync = Date.now();
        await syncActiveSheets();
      }
      if (!vahanConfigured()) {
        if (!warned) {
          console.log("Partner uniqueness checks are off until Vahan credentials are set.");
          warned = true;
        }
        return;
      }
      await processLeads();
    } catch (err) {
      console.error("Partner check failed", err instanceof Error ? err.message : err);
    } finally {
      running = false;
    }
  };
  void tick();
  setInterval(() => void tick(), 20_000);
}

export async function retryLeadLocality(
  applicationId: string,
  input: { locality: string; city?: string },
) {
  const lead = await PartnerLead.findOne({ applicationIds: applicationId }).sort({ createdAt: -1 });
  if (!lead) return null;
  const city = input.city ? vahanCityName(input.city) : lead.city || null;
  if (input.city && !city) {
    const error = new Error("That city is not in the partner city list.");
    error.name = "BadCity";
    throw error;
  }
  if (city) lead.city = city;
  lead.locality = input.locality.trim();
  lead.status = lead.city ? "queued" : "needs_locality";
  lead.lastError = lead.city ? "" : "Choose a partner city before this rider can be checked.";
  lead.attempts = 0;
  lead.set("nextCheckAt", null);
  await lead.save();
  await mirrorLead(lead);
  return lead;
}

function resolveReassignCity(inputCity: string | undefined, fallbackCity: string) {
  const selectedCity = inputCity?.trim() ? vahanCityName(inputCity) : null;
  if (inputCity?.trim() && !selectedCity) {
    const error = new Error("That city is not in the partner city list.");
    error.name = "BadCity";
    throw error;
  }
  return selectedCity || fallbackCity || "";
}

async function renumberPartnerPriorities(
  leads: PartnerLeadDoc[],
  primaryClientName: string,
) {
  const ordered = [...leads].sort((left, right) => {
    if (left.clientName === primaryClientName) return -1;
    if (right.clientName === primaryClientName) return 1;
    return (left.priority || 99) - (right.priority || 99);
  });
  for (const [index, lead] of ordered.entries()) {
    const nextPriority = index + 1;
    if (lead.priority === nextPriority) continue;
    lead.priority = nextPriority;
    await lead.save();
  }
}

async function queueReassignedLead(input: {
  source: "gigkaro" | "gsheet";
  sourceRef: string;
  existingLeads: PartnerLeadDoc[];
  applicationId?: { toString(): string };
  name: string;
  phone: string;
  companyKey?: string;
  clientName: string;
  city: string;
  locality: string;
  recruiterName?: string;
}) {
  const recruiterName = String(input.recruiterName || "").trim();
  const recruiterKey = normalizeRecruiterKey(recruiterName);
  let lead = await PartnerLead.findOne({
    source: input.source,
    sourceRef: input.sourceRef,
  });
  if (!lead) {
    lead = await PartnerLead.findOne({
      source: input.source,
      phone: input.phone,
      clientName: input.clientName,
      createdAt: { $gte: new Date(Date.now() - 60 * DAY_MS) },
    }).sort({ createdAt: -1 });
  }

  if (lead) {
    lead.sourceRef = input.sourceRef;
    lead.priority = 1;
    if (input.city) lead.city = input.city;
    if (input.locality) lead.locality = input.locality;
    lead.name = input.name || lead.name;
    lead.phone = input.phone;
    if (input.source === "gsheet") {
      lead.recruiterName = recruiterName;
      lead.recruiterKey = recruiterKey;
    }
    lead.status = lead.city ? "queued" : "needs_locality";
    lead.lastError = lead.city
      ? ""
      : "Choose a partner city before this rider can be checked.";
    lead.partnerStatus = "";
    lead.attempts = 0;
    lead.set("nextCheckAt", null);
    await lead.save();
    if (input.applicationId) {
      await PartnerLead.updateOne(
        { _id: lead._id },
        { $addToSet: { applicationIds: input.applicationId } },
      );
    }
    const group = [
      lead,
      ...input.existingLeads.filter(
        (item) => item._id.toString() !== lead!._id.toString(),
      ),
    ];
    await renumberPartnerPriorities(group, input.clientName);
    await mirrorLead(lead);
    return lead;
  }

  const created = await rememberLead({
    source: input.source,
    sourceRef: input.sourceRef,
    applicationId: input.applicationId,
    name: input.name,
    phone: input.phone,
    companyKey: input.companyKey || "",
    clientName: input.clientName,
    city: input.city,
    locality: input.locality,
    recruiterName,
    status: input.city ? "queued" : "needs_locality",
    lastError: input.city ? "" : "Choose a partner city before this rider can be checked.",
    priority: 1,
  });
  if (created) {
    const group = [
      created,
      ...input.existingLeads.filter(
        (item) => item._id.toString() !== created._id.toString(),
      ),
    ];
    await renumberPartnerPriorities(group, input.clientName);
  }
  return created;
}

export async function reassignApplicationPartner(
  applicationId: string,
  input: { clientName: string; city?: string },
) {
  const clientName = vahanClientName(input.clientName);
  if (!clientName) {
    const error = new Error("Choose a partner company from the Vahan list.");
    error.name = "BadClient";
    throw error;
  }

  const app = await Application.findById(applicationId).populate("jobId");
  if (!app) return null;

  const phone = normalizeIndianMobile(app.mobile);
  if (!phone) {
    const error = new Error("Phone must be a 10-digit mobile starting with 6, 7, 8 or 9.");
    error.name = "BadPhone";
    throw error;
  }

  const jobRaw = app.jobId as unknown as {
    city?: string;
    locality?: string;
    companyId?: string;
  } | null;
  const existingLeads = await PartnerLead.find({
    source: "gigkaro",
    applicationIds: app._id,
  }).sort({ priority: 1 });
  const prior = existingLeads.find((lead) => lead.city) || existingLeads[0];
  const city = resolveReassignCity(
    input.city,
    prior?.city || vahanCityName(jobRaw?.city) || "",
  );
  const locality = prior?.locality || jobRaw?.locality || "";

  return queueReassignedLead({
    source: "gigkaro",
    sourceRef: `${app._id.toString()}:${clientName}`,
    existingLeads,
    applicationId: app._id,
    name: app.name,
    phone,
    companyKey: jobRaw?.companyId || "",
    clientName,
    city,
    locality,
  });
}

export async function reassignSheetPartner(
  groupKey: string,
  input: { clientName: string; city?: string },
) {
  const clientName = vahanClientName(input.clientName);
  if (!clientName) {
    const error = new Error("Choose a partner company from the Vahan list.");
    error.name = "BadClient";
    throw error;
  }

  const key = groupKey.trim();
  if (!key) return null;

  const existingLeads = await PartnerLead.find({
    source: "gsheet",
    sourceRef: new RegExp(`^${escapeRegex(key)}:`),
  }).sort({ priority: 1 });
  const prior = existingLeads.find((lead) => lead.city) || existingLeads[0];
  if (!prior) return null;

  const phone = normalizeIndianMobile(prior.phone) || prior.phone;
  if (!phone) {
    const error = new Error("Phone must be a 10-digit mobile starting with 6, 7, 8 or 9.");
    error.name = "BadPhone";
    throw error;
  }

  const city = resolveReassignCity(input.city, prior.city || "");
  const locality = prior.locality || "";

  return queueReassignedLead({
    source: "gsheet",
    sourceRef: `${key}:${clientName}`,
    existingLeads,
    name: prior.name || "",
    phone,
    companyKey: prior.companyKey || "",
    clientName,
    city,
    locality,
    recruiterName: prior.recruiterName || "",
  });
}

export async function reassignPartnerLead(input: {
  source: "gigkaro" | "sheet";
  id: string;
  clientName: string;
  city?: string;
}) {
  if (input.source === "sheet") {
    return reassignSheetPartner(input.id, input);
  }
  return reassignApplicationPartner(input.id, input);
}
