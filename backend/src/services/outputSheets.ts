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

function mongoFilterFor(filters: OutputFilters) {
  const query: Record<string, unknown> = {};
  if (filters.bike) {
    query.bike = { $in: yesNoVariants(filters.bike) };
  }
  if (filters.licence) {
    query.licence = { $in: yesNoVariants(filters.licence) };
  }
  if (filters.pan) {
    query.pan = { $in: yesNoVariants(filters.pan) };
  }
  return query;
}

function yesNoVariants(value: "Yes" | "No") {
  if (value === "Yes") return ["Yes", "yes", "YES", "Y", "y", "true", "True"];
  return ["No", "no", "NO", "N", "n", "false", "False"];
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

  // Empty sheet (or blank first row): write our headers.
  if (!existing.length || !first.some(Boolean)) {
    await writeSheetRange(spreadsheetId, tab, "A1", [headers]);
    return;
  }

  // Sheet already has other content — still append a header marker row so new
  // data is labeled, then continue. Prefer failing loudly if columns look wrong.
  const looksLikeOurSheet = headers.some((header) => first.includes(header));
  if (!looksLikeOurSheet) {
    throw new Error(
      "That tab already has different headers. Use a blank tab, or clear row 1 so GigKaro can write its columns.",
    );
  }
}

async function appendInChunks(spreadsheetId: string, tab: string, rows: string[][]) {
  for (let index = 0; index < rows.length; index += APPEND_CHUNK) {
    await appendSheetRows(spreadsheetId, tab, rows.slice(index, index + APPEND_CHUNK));
  }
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

export async function pushOutputSheet(id: string) {
  clearSheetsTokenCache();
  const source = await OutputSheet.findById(id);
  if (!source) throw new Error("Output sheet not found.");
  if (!sheetsConfigured()) {
    source.lastError = "Google service account is not configured.";
    await source.save();
    return { source, added: 0 };
  }

  const filters = filtersFromDoc(source);
  let claimedIds: string[] = [];

  try {
    const exported = new Set((source.exportedIds || []).map(String));
    const apps = await Application.find(mongoFilterFor(filters))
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
    const rows = toWrite.map((app) => rowForApplication(app as OutputApplication));

    if (rows.length) {
      await appendInChunks(source.spreadsheetId, source.tab, rows);
    }

    const fresh = await OutputSheet.findById(source._id);
    if (!fresh) return { source, added: rows.length };
    fresh.rowsPushed = (fresh.rowsPushed || 0) + rows.length;
    fresh.lastError = "";
    fresh.lastPushedAt = new Date();
    await fresh.save();
    return { source: fresh, added: rows.length };
  } catch (err) {
    if (claimedIds.length) {
      await releaseExportIds(source._id.toString(), claimedIds).catch(() => undefined);
    }
    source.lastError = err instanceof Error ? err.message : "Could not write to that sheet.";
    source.lastPushedAt = new Date();
    await source.save();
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
    try {
      const filters = filtersFromDoc(source);
      if (!matchesFilters(app, filters)) continue;

      claimedIds = await claimExportIds(source._id.toString(), [app._id.toString()]);
      if (!claimedIds.length) continue;

      await ensureHeaderRow(source.spreadsheetId, source.tab);
      await appendSheetRows(source.spreadsheetId, source.tab, [
        rowForApplication(app as OutputApplication),
      ]);

      const fresh = await OutputSheet.findById(source._id);
      if (!fresh) continue;
      fresh.rowsPushed = (fresh.rowsPushed || 0) + 1;
      fresh.lastError = "";
      fresh.lastPushedAt = new Date();
      await fresh.save();
    } catch (err) {
      if (claimedIds.length) {
        await releaseExportIds(source._id.toString(), claimedIds).catch(() => undefined);
      }
      source.lastError = err instanceof Error ? err.message : "Could not write to that sheet.";
      source.lastPushedAt = new Date();
      await source.save().catch(() => undefined);
      console.error(
        "Output sheet push failed",
        err instanceof Error ? err.message : err,
      );
    }
  }
}
