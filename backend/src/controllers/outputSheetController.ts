import type { Response, NextFunction } from "express";
import { z } from "zod";
import { OutputSheet } from "../models/OutputSheet.js";
import {
  OUTPUT_FILTER_FIELDS,
  OUTPUT_YES_NO,
  defaultOutputFilters,
  normalizeOutputFilters,
} from "../data/outputSheetFields.js";
import { pushOutputSheet } from "../services/outputSheets.js";
import { sheetsConfigured } from "../services/sheets.js";
import type { AuthRequest } from "../middleware/auth.js";

const yesNoOrEmpty = z.union([z.literal(""), z.literal("Yes"), z.literal("No")]);

const filtersSchema = z
  .object({
    bike: yesNoOrEmpty.optional(),
    licence: yesNoOrEmpty.optional(),
    pan: yesNoOrEmpty.optional(),
  })
  .optional();

const sheetObject = z.object({
  name: z.string().trim().min(1).max(80),
  spreadsheetId: z.string().trim().min(8).max(200),
  tab: z.string().trim().min(1).max(80),
  filters: filtersSchema,
  active: z.boolean().optional(),
});

function serializeOutputSheet(source: {
  _id: { toString(): string };
  name: string;
  spreadsheetId: string;
  tab: string;
  filters?: { bike?: string; licence?: string; pan?: string } | null;
  active?: boolean;
  lastError?: string;
  lastPushedAt?: Date | null;
  rowsPushed?: number;
  exportedIds?: string[];
}) {
  const filters = normalizeOutputFilters(source.filters || defaultOutputFilters());
  return {
    id: source._id.toString(),
    name: source.name,
    spreadsheetId: source.spreadsheetId,
    tab: source.tab,
    filters,
    active: source.active !== false,
    lastError: source.lastError || "",
    lastPushedAt: source.lastPushedAt?.toISOString?.() || null,
    rowsPushed: source.rowsPushed || 0,
    exportedCount: (source.exportedIds || []).length,
    sheetsConfigured: sheetsConfigured(),
  };
}

function filterSummary(filters: { bike: string; licence: string; pan: string }) {
  return OUTPUT_FILTER_FIELDS.map((field) => {
    const value = filters[field.key];
    return `${field.label}: ${value || "Any"}`;
  }).join(" · ");
}

export async function listOutputSheets(_req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const sources = await OutputSheet.find().sort({ createdAt: -1 }).limit(50);
    res.json({
      sheetsConfigured: sheetsConfigured(),
      filterOptions: OUTPUT_FILTER_FIELDS.map((field) => ({
        key: field.key,
        label: field.label,
        question: field.question,
        choices: [...OUTPUT_YES_NO],
      })),
      sheets: sources.map((source) => ({
        ...serializeOutputSheet(source),
        filterSummary: filterSummary(
          normalizeOutputFilters(source.filters || defaultOutputFilters()),
        ),
      })),
    });
  } catch (err) {
    next(err);
  }
}

export async function createOutputSheet(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const parsed = sheetObject.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: parsed.error.issues[0]?.message || "Enter the sheet details." });
      return;
    }
    const filters = normalizeOutputFilters(parsed.data.filters || defaultOutputFilters());
    const source = await OutputSheet.create({
      name: parsed.data.name,
      spreadsheetId: parsed.data.spreadsheetId,
      tab: parsed.data.tab,
      filters,
      active: parsed.data.active !== false,
    });
    res.status(201).json({ sheet: serializeOutputSheet(source) });
  } catch (err) {
    const code = err && typeof err === "object" && "code" in err ? (err as { code?: number }).code : 0;
    if (code === 11000) {
      res.status(409).json({ error: "That spreadsheet tab is already connected as an output sheet." });
      return;
    }
    next(err);
  }
}

export async function patchOutputSheet(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const parsed = sheetObject.partial().safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: parsed.error.issues[0]?.message || "Enter the sheet details." });
      return;
    }
    const existing = await OutputSheet.findById(req.params.id);
    if (!existing) {
      res.status(404).json({ error: "Output sheet not found." });
      return;
    }
    const update: Record<string, unknown> = { ...parsed.data };
    if (parsed.data.filters) {
      update.filters = normalizeOutputFilters({
        ...normalizeOutputFilters(existing.filters || defaultOutputFilters()),
        ...parsed.data.filters,
      });
    }
    const source = await OutputSheet.findByIdAndUpdate(req.params.id, update, { new: true });
    if (!source) {
      res.status(404).json({ error: "Output sheet not found." });
      return;
    }
    res.json({ sheet: serializeOutputSheet(source) });
  } catch (err) {
    const code = err && typeof err === "object" && "code" in err ? (err as { code?: number }).code : 0;
    if (code === 11000) {
      res.status(409).json({ error: "That spreadsheet tab is already connected as an output sheet." });
      return;
    }
    next(err);
  }
}

export async function deleteOutputSheet(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const source = await OutputSheet.findByIdAndDelete(req.params.id);
    if (!source) {
      res.status(404).json({ error: "Output sheet not found." });
      return;
    }
    res.json({ ok: true });
  } catch (err) {
    next(err);
  }
}

export async function pushOutputSheetHandler(
  req: AuthRequest,
  res: Response,
  _next: NextFunction,
) {
  try {
    const result = await pushOutputSheet(String(req.params.id));
    res.json({ sheet: serializeOutputSheet(result.source), added: result.added });
  } catch (err) {
    const message = err instanceof Error ? err.message : "Could not push to that sheet.";
    if (message === "Output sheet not found.") {
      res.status(404).json({ error: message });
      return;
    }
    res.status(400).json({ error: message });
  }
}
