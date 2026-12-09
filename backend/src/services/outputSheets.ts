import { Application } from "../models/Application.js";
import { OutputSheet, type OutputSheetDoc } from "../models/OutputSheet.js";
import {
  OUTPUT_SHEET_HEADERS,
  normalizeOutputFilters,
  type OutputFilters,
} from "../data/outputSheetFields.js";
import {
  appendSheetRows,
  clearSheetsTokenCache,
  readSheet,
  sheetsConfigured,
  writeSheetRange,
} from "./sheets.js";

const APPEND_CHUNK = 200;

function filtersFromDoc(source: OutputSheetDoc | { filters?: unknown }): OutputFilters {
  const raw = (source.filters || {}) as Partial<Record<keyof OutputFilters, string>>;
  return normalizeOutputFilters(raw);
}

function normalizeYesNo(value: string) {
  const key = String(value || "")
    .trim()
    .toLowerCase();
  if (key === "yes" || key === "y" || key === "true") return "Yes";
  if (key === "no" || key === "n" || key === "false") return "No";
  return String(value || "").trim();
}

function matchesFilters(
  app: { bike?: string; licence?: string; pan?: string },
  filters: OutputFilters,
) {
  if (filters.bike && normalizeYesNo(app.bike || "") !== filters.bike) return false;
  if (filters.licence && normalizeYesNo(app.licence || "") !== filters.licence) return false;
  if (filters.pan && normalizeYesNo(app.pan || "") !== filters.pan) return false;
  return true;
}

type OutputApplication = {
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

function rowForApplication(app: OutputApplication): string[] {
  const job =
    app.jobId && typeof app.jobId === "object"
      ? (app.jobId as {
          title?: string;
          company?: string;
          city?: string;
          locality?: string;
        })
      : null;
  return [
    app.name || "",
    app.mobile || "",
    app.pincode || "",
    normalizeYesNo(app.pan || "") || app.pan || "",
    normalizeYesNo(app.bike || "") || app.bike || "",
    normalizeYesNo(app.licence || "") || app.licence || "",
    app.joining || "",
    app.status || "",
    job?.title || "",
    job?.company || "",
    job?.city || "",
    job?.locality || "",
    app.createdAt ? new Date(app.createdAt).toISOString() : "",
    app._id.toString(),
  ];
}

async function ensureHeaderRow(spreadsheetId: string, tab: string) {
  const headers = [...OUTPUT_SHEET_HEADERS];
  const existing = await readSheet(spreadsheetId, tab);
  const first = (existing[0] || []).map((cell) => String(cell || "").trim());
  const matches =
    first.length >= headers.length &&
    headers.every((header, index) => first[index] === header);
  if (matches) return;

  if (!existing.length || !first.some(Boolean)) {
    await writeSheetRange(spreadsheetId, tab, "A1", [headers], "RAW");
    return;
  }

  throw new Error(
    "That tab already has different headers. Use a blank tab, or clear row 1 so GigKaro can write its columns.",
  );
}

/** Claim application ids before writing so concurrent pushes do not double-append. */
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

/**
 * Claim → append per chunk. Only release ids that were not written.
 * Already-written chunks keep their claims so retries do not duplicate them.
 */
async function appendClaimedRows(
  sourceId: string,
  spreadsheetId: string,
  tab: string,
  apps: OutputApplication[],
) {
  let written = 0;
  const unwritten: string[] = [];
  for (let index = 0; index < apps.length; index += APPEND_CHUNK) {
    const chunk = apps.slice(index, index + APPEND_CHUNK);
    const chunkIds = chunk.map((app) => app._id.toString());
    try {
      await appendSheetRows(
        spreadsheetId,
        tab,
        chunk.map((app) => rowForApplication(app)),
        "RAW",
      );
      written += chunk.length;
    } catch (err) {
      unwritten.push(...chunkIds);
      // Release only this chunk and any later unattempted ids.
      const remaining = apps.slice(index).map((app) => app._id.toString());
      await releaseExportIds(sourceId, remaining);
      throw err;
    }
  }
  void unwritten;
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

  const filters = filtersFromDoc(source);
  let claimedIds: string[] = [];

  try {
    const exported = new Set((source.exportedIds || []).map(String));
    // Normalize Yes/No in memory so spaced/odd values match auto-push.
    const apps = await Application.find()
      .sort({ createdAt: 1 })
      .populate("jobId", "title company city locality")
      .lean();
    const pending = apps.filter(
      (app) => !exported.has(app._id.toString()) && matchesFilters(app, filters),
    );

    await ensureHeaderRow(source.spreadsheetId, source.tab);

    const pendingIds = pending.map((app) => app._id.toString());
    claimedIds = await claimExportIds(source._id.toString(), pendingIds);
    const claimedSet = new Set(claimedIds);
    const toWrite = pending.filter((app) => claimedSet.has(app._id.toString()));

    let added = 0;
    try {
      added = await appendClaimedRows(
        source._id.toString(),
        source.spreadsheetId,
        source.tab,
        toWrite as OutputApplication[],
      );
      // appendClaimedRows owns claim release for failed/remaining chunks.
      claimedIds = [];
    } catch (err) {
      claimedIds = [];
      throw err;
    }

    await markPushSuccess(source._id.toString(), added);
    const fresh = await OutputSheet.findById(source._id);
    return { source: fresh || source, added };
  } catch (err) {
    // Release only when failure happened before/during claim (no append yet).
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
  if (!app) return;

  const sources = await OutputSheet.find({ active: true });
  for (const source of sources) {
    let claimedIds: string[] = [];
    let wrote = false;
    try {
      const filters = filtersFromDoc(source);
      if (!matchesFilters(app, filters)) continue;

      claimedIds = await claimExportIds(source._id.toString(), [app._id.toString()]);
      if (!claimedIds.length) continue;

      await ensureHeaderRow(source.spreadsheetId, source.tab);
      await appendSheetRows(
        source.spreadsheetId,
        source.tab,
        [rowForApplication(app as OutputApplication)],
        "RAW",
      );
      wrote = true;
      claimedIds = [];
      await markPushSuccess(source._id.toString(), 1);
    } catch (err) {
      if (claimedIds.length && !wrote) {
        await releaseExportIds(source._id.toString(), claimedIds).catch(() => undefined);
      }
      const message = err instanceof Error ? err.message : "Could not write to that sheet.";
      await markPushError(source._id.toString(), message).catch(() => undefined);
      console.error("Output sheet push failed", message);
    }
  }
}
