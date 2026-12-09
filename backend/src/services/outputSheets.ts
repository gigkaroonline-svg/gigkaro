import mongoose from "mongoose";
import { Application } from "../models/Application.js";
import { PartnerLead } from "../models/PartnerLead.js";
import { OutputSheet } from "../models/OutputSheet.js";
import {
  OutputSheetAssignment,
  OutputSheetRouter,
} from "../models/OutputSheetRouter.js";
import { OUTPUT_SHEET_HEADERS } from "../data/outputSheetFields.js";
import {
  appendSheetRows,
  clearSheetsTokenCache,
  readSheet,
  sheetsConfigured,
  writeSheetRange,
} from "./sheets.js";

const APPEND_CHUNK = 200;
const SHEET_NO_BIKE_STATUS = "No Bike";
const ROUTER_KEY = "default";

function normalizeYesNo(value: string) {
  const key = String(value || "")
    .trim()
    .toLowerCase();
  if (key === "yes" || key === "y" || key === "true") return "Yes";
  if (key === "no" || key === "n" || key === "false") return "No";
  return String(value || "").trim();
}

function isNonBikeGigKaro(app: { bike?: string }) {
  return normalizeYesNo(app.bike || "") === "No";
}

function gigkaroExportId(id: string) {
  return `gk:${id}`;
}

function sheetExportId(key: string) {
  return `sh:${key}`;
}

function alreadyExported(exported: Set<string>, exportId: string) {
  if (exported.has(exportId)) return true;
  // Legacy GigKaro claims stored bare application ObjectIds.
  if (exportId.startsWith("gk:")) return exported.has(exportId.slice(3));
  return false;
}

function sheetGroupKey(sourceRef: string, clientName: string) {
  const suffix = `:${clientName}`;
  return sourceRef.endsWith(suffix) ? sourceRef.slice(0, -suffix.length) : sourceRef;
}

type OutputRow = {
  exportId: string;
  cells: string[];
};

type GigKaroApp = {
  _id: { toString(): string };
  name?: string;
  mobile?: string;
  pincode?: string;
  pan?: string;
  bike?: string;
  licence?: string;
  joining?: string;
  status?: string;
  createdAt?: Date;
  jobId?: unknown;
};

function rowForGigKaro(app: GigKaroApp): OutputRow {
  const job =
    app.jobId && typeof app.jobId === "object"
      ? (app.jobId as {
          title?: string;
          company?: string;
          city?: string;
          locality?: string;
        })
      : null;
  const id = app._id.toString();
  return {
    exportId: gigkaroExportId(id),
    cells: [
      "GigKaro",
      app.name || "",
      app.mobile || "",
      app.pincode || "",
      normalizeYesNo(app.pan || "") || app.pan || "",
      "No",
      normalizeYesNo(app.licence || "") || app.licence || "",
      app.joining || "",
      app.status || "",
      "",
      job?.title || "",
      job?.company || "",
      job?.city || "",
      job?.locality || "",
      app.createdAt ? new Date(app.createdAt).toISOString() : "",
      id,
    ],
  };
}

type SheetLead = {
  _id: { toString(): string };
  sourceRef: string;
  clientName: string;
  name?: string;
  phone?: string;
  city?: string;
  locality?: string;
  followUpStatus?: string;
  followUpComment?: string;
  createdAt?: Date;
};

function rowForSheetGroup(key: string, leads: SheetLead[]): OutputRow {
  const ordered = [...leads].sort((a, b) => String(a.clientName).localeCompare(String(b.clientName)));
  const first = ordered[0];
  return {
    exportId: sheetExportId(key),
    cells: [
      "Sheet",
      ordered.find((lead) => lead.name)?.name || first?.name || "",
      first?.phone || "",
      "",
      "",
      "No",
      "",
      "",
      first?.followUpStatus || SHEET_NO_BIKE_STATUS,
      ordered.find((lead) => lead.followUpComment)?.followUpComment ||
        first?.followUpComment ||
        "",
      "",
      ordered.map((lead) => lead.clientName).filter(Boolean).join(", "),
      first?.city || "",
      first?.locality || "",
      first?.createdAt ? new Date(first.createdAt).toISOString() : "",
      key,
    ],
  };
}

async function allExportedIds(): Promise<Set<string>> {
  const sources = await OutputSheet.find().select("exportedIds").lean();
  const exported = new Set<string>();
  for (const source of sources) {
    for (const id of source.exportedIds || []) exported.add(String(id));
  }
  return exported;
}

async function collectNonBikeRows(exported: Set<string>): Promise<OutputRow[]> {
  const rows: OutputRow[] = [];

  const apps = await Application.find()
    .sort({ createdAt: 1 })
    .populate("jobId", "title company city locality")
    .lean();
  for (const app of apps) {
    if (!isNonBikeGigKaro(app)) continue;
    const row = rowForGigKaro(app as GigKaroApp);
    if (alreadyExported(exported, row.exportId)) continue;
    rows.push(row);
  }

  const sheetLeads = (await PartnerLead.find({
    source: "gsheet",
    followUpStatus: SHEET_NO_BIKE_STATUS,
  })
    .sort({ createdAt: 1 })
    .lean()) as SheetLead[];

  const groups = new Map<string, SheetLead[]>();
  for (const lead of sheetLeads) {
    const key = sheetGroupKey(lead.sourceRef, lead.clientName);
    const list = groups.get(key) || [];
    list.push(lead);
    groups.set(key, list);
  }
  for (const [key, leads] of groups) {
    const row = rowForSheetGroup(key, leads);
    if (alreadyExported(exported, row.exportId)) continue;
    rows.push(row);
  }

  return rows;
}

async function listActiveOutputSheets() {
  return OutputSheet.find({ active: { $ne: false } }).sort({ createdAt: 1 });
}

/** Sticky round-robin: each exportId is assigned to exactly one active vendor sheet. */
async function assignSheetForExport(
  exportId: string,
  activeSheetIds: string[],
): Promise<string | null> {
  if (!activeSheetIds.length) return null;

  const existing = await OutputSheetAssignment.findOne({ exportId });
  if (existing?.sheetId) {
    const assigned = existing.sheetId.toString();
    if (activeSheetIds.includes(assigned)) return assigned;
  }

  const router = await OutputSheetRouter.findOneAndUpdate(
    { key: ROUTER_KEY },
    { $inc: { nextIndex: 1 }, $setOnInsert: { key: ROUTER_KEY } },
    { upsert: true, new: true },
  );
  const index = Math.max(0, (router.nextIndex || 1) - 1) % activeSheetIds.length;
  const sheetId = activeSheetIds[index];
  const sheetObjectId = new mongoose.Types.ObjectId(sheetId);

  // Reassign if the previous sheet was paused/deleted (unique exportId already exists).
  if (existing) {
    existing.sheetId = sheetObjectId as typeof existing.sheetId;
    await existing.save();
    return sheetId;
  }

  try {
    await OutputSheetAssignment.create({
      exportId,
      sheetId: sheetObjectId,
    });
    return sheetId;
  } catch (err) {
    const code = err && typeof err === "object" && "code" in err ? (err as { code?: number }).code : 0;
    if (code !== 11000) throw err;
    const raced = await OutputSheetAssignment.findOne({ exportId });
    if (raced?.sheetId && activeSheetIds.includes(raced.sheetId.toString())) {
      return raced.sheetId.toString();
    }
    await OutputSheetAssignment.updateOne(
      { exportId },
      { $set: { sheetId: sheetObjectId } },
    );
    return sheetId;
  }
}

async function rowsForSheet(
  sheetId: string,
  activeSheetIds: string[],
  pending: OutputRow[],
) {
  const forSheet: OutputRow[] = [];
  for (const row of pending) {
    const assigned = await assignSheetForExport(row.exportId, activeSheetIds);
    if (assigned === sheetId) forSheet.push(row);
  }
  return forSheet;
}

async function writeRowToSheet(
  source: { _id: { toString(): string }; spreadsheetId: string; tab: string },
  row: OutputRow,
) {
  let claimedIds: string[] = [];
  let wrote = false;
  try {
    claimedIds = await claimExportIds(source._id.toString(), [row.exportId]);
    if (!claimedIds.length) return false;

    await ensureHeaderRow(source.spreadsheetId, source.tab);
    await appendSheetRows(source.spreadsheetId, source.tab, [row.cells], "RAW");
    wrote = true;
    claimedIds = [];
    await markPushSuccess(source._id.toString(), 1);
    return true;
  } catch (err) {
    if (claimedIds.length && !wrote) {
      await releaseExportIds(source._id.toString(), claimedIds).catch(() => undefined);
    }
    const message = err instanceof Error ? err.message : "Could not write to that sheet.";
    await markPushError(source._id.toString(), message).catch(() => undefined);
    console.error("Output sheet push failed", message);
    return false;
  }
}

const LEGACY_OUTPUT_HEADERS = [
  "Name",
  "Mobile",
  "Pincode",
  "PAN available",
  "Bike",
  "Licence",
  "Joining",
  "Status",
  "Job title",
  "Company",
  "City",
  "Locality",
  "Applied at",
  "Application id",
] as const;

function headersMatch(first: string[], expected: readonly string[]) {
  return (
    first.length === expected.length &&
    expected.every((header, index) => first[index] === header)
  );
}

async function ensureHeaderRow(spreadsheetId: string, tab: string) {
  const headers = [...OUTPUT_SHEET_HEADERS];
  const existing = await readSheet(spreadsheetId, tab);
  const first = (existing[0] || []).map((cell) => String(cell || "").trim());
  if (
    first.length >= headers.length &&
    headers.every((header, index) => first[index] === header)
  ) {
    return;
  }

  // Blank tab, or upgrade from the previous GigKaro output header row.
  if (!existing.length || !first.some(Boolean) || headersMatch(first, LEGACY_OUTPUT_HEADERS)) {
    await writeSheetRange(spreadsheetId, tab, "A1", [headers], "RAW");
    return;
  }

  throw new Error(
    "That tab already has different headers. Use a blank tab, or clear row 1 so GigKaro can write its columns.",
  );
}

/** Claim export ids before writing so concurrent pushes do not double-append. */
async function claimExportIds(sourceId: string, ids: string[]) {
  if (!ids.length) return [] as string[];
  const claimed: string[] = [];
  for (const id of ids) {
    const updated = await OutputSheet.findOneAndUpdate(
      { _id: sourceId, exportedIds: { $ne: id } },
      { $addToSet: { exportedIds: id } },
      { new: true },
    );
    if (updated) claimed.push(id);
  }
  return claimed;
}

async function releaseExportIds(sourceId: string, ids: string[]) {
  if (!ids.length) return;
  await OutputSheet.updateOne({ _id: sourceId }, { $pullAll: { exportedIds: ids } });
}

async function markPushSuccess(sourceId: string, added: number) {
  await OutputSheet.updateOne(
    { _id: sourceId },
    {
      $inc: { rowsPushed: added },
      $set: { lastError: "", lastPushedAt: new Date() },
    },
  );
}

async function markPushError(sourceId: string, message: string) {
  await OutputSheet.updateOne(
    { _id: sourceId },
    { $set: { lastError: message, lastPushedAt: new Date() } },
  );
}

async function appendClaimedRows(
  sourceId: string,
  spreadsheetId: string,
  tab: string,
  rows: OutputRow[],
) {
  let written = 0;
  for (let index = 0; index < rows.length; index += APPEND_CHUNK) {
    const chunk = rows.slice(index, index + APPEND_CHUNK);
    try {
      await appendSheetRows(
        spreadsheetId,
        tab,
        chunk.map((row) => row.cells),
        "RAW",
      );
      written += chunk.length;
    } catch (err) {
      const remaining = rows.slice(index).map((row) => row.exportId);
      await releaseExportIds(sourceId, remaining);
      throw err;
    }
  }
  return written;
}

export async function pushOutputSheet(id: string) {
  clearSheetsTokenCache();
  const source = await OutputSheet.findById(id);
  if (!source) throw new Error("Output sheet not found.");
  if (!sheetsConfigured()) {
    await markPushError(source._id.toString(), "Google service account is not configured.");
    const saved = await OutputSheet.findById(source._id);
    return { source: saved || source, added: 0 };
  }

  let claimedIds: string[] = [];

  try {
    const active = await listActiveOutputSheets();
    const activeSheetIds = active.map((sheet) => sheet._id.toString());
    if (!activeSheetIds.includes(source._id.toString())) {
      throw new Error("That output sheet is paused.");
    }

    const exported = await allExportedIds();
    const pending = await collectNonBikeRows(exported);
    const forThisSheet = await rowsForSheet(
      source._id.toString(),
      activeSheetIds,
      pending,
    );

    await ensureHeaderRow(source.spreadsheetId, source.tab);

    const pendingIds = forThisSheet.map((row) => row.exportId);
    claimedIds = await claimExportIds(source._id.toString(), pendingIds);
    const claimedSet = new Set(claimedIds);
    const toWrite = forThisSheet.filter((row) => claimedSet.has(row.exportId));

    let added = 0;
    try {
      added = await appendClaimedRows(
        source._id.toString(),
        source.spreadsheetId,
        source.tab,
        toWrite,
      );
      claimedIds = [];
    } catch (err) {
      claimedIds = [];
      throw err;
    }

    await markPushSuccess(source._id.toString(), added);
    const fresh = await OutputSheet.findById(source._id);
    return { source: fresh || source, added };
  } catch (err) {
    if (claimedIds.length) {
      await releaseExportIds(source._id.toString(), claimedIds).catch(() => undefined);
    }
    const message = err instanceof Error ? err.message : "Could not write to that sheet.";
    await markPushError(source._id.toString(), message);
    throw err;
  }
}

export async function pushApplicationToOutputSheets(applicationId: string) {
  if (!sheetsConfigured() || !applicationId) return;
  clearSheetsTokenCache();
  const app = await Application.findById(applicationId)
    .populate("jobId", "title company city locality")
    .lean();
  if (!app || !isNonBikeGigKaro(app)) return;

  const row = rowForGigKaro(app as GigKaroApp);
  const exported = await allExportedIds();
  if (alreadyExported(exported, row.exportId)) return;

  const active = await listActiveOutputSheets();
  const activeSheetIds = active.map((sheet) => sheet._id.toString());
  const sheetId = await assignSheetForExport(row.exportId, activeSheetIds);
  if (!sheetId) return;

  const source = active.find((sheet) => sheet._id.toString() === sheetId);
  if (!source) return;
  await writeRowToSheet(source, row);
}

/** When a sheet candidate is marked No Bike, push that group to one vendor sheet. */
export async function pushSheetNoBikeToOutputSheets(groupKey: string) {
  if (!sheetsConfigured() || !groupKey) return;
  clearSheetsTokenCache();

  const escaped = groupKey.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  const leads = (await PartnerLead.find({
    source: "gsheet",
    sourceRef: { $regex: `^${escaped}(?::|$)` },
    followUpStatus: SHEET_NO_BIKE_STATUS,
  }).lean()) as SheetLead[];
  if (!leads.length) return;

  const row = rowForSheetGroup(groupKey, leads);
  const exported = await allExportedIds();
  if (alreadyExported(exported, row.exportId)) return;

  const active = await listActiveOutputSheets();
  const activeSheetIds = active.map((sheet) => sheet._id.toString());
  const sheetId = await assignSheetForExport(row.exportId, activeSheetIds);
  if (!sheetId) return;

  const source = active.find((sheet) => sheet._id.toString() === sheetId);
  if (!source) return;
  await writeRowToSheet(source, row);
}
