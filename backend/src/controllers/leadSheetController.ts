import type { Response, NextFunction } from "express";
import { z } from "zod";
import { LeadSheet } from "../models/LeadSheet.js";
import { SheetLead } from "../models/SheetLead.js";
import type { AuthRequest } from "../middleware/auth.js";
import { syncLeadSheet } from "../services/leadSheets.js";
import { sheetsConfigured } from "../services/sheets.js";

const defaultColumns = {
  name: "Name",
  phone: "Number",
  city: "location",
  source: "Source",
  manager: "Manager email",
};

const sheetBody = z.object({
  name: z.string().trim().min(1).max(80),
  spreadsheetId: z.string().trim().min(8).max(200),
  tab: z.string().trim().min(1).max(80),
  columns: z
    .object({
      name: z.string().trim().min(1).max(80).optional(),
      phone: z.string().trim().min(1).max(80).optional(),
      city: z.string().trim().min(1).max(80).optional(),
      source: z.string().trim().min(1).max(80).optional(),
      manager: z.string().trim().min(1).max(80).optional(),
    })
    .optional(),
});

function serializeSheet(sheet: {
  _id: { toString(): string };
  name: string;
  spreadsheetId: string;
  tab: string;
  columns?: {
    name?: string;
    phone?: string;
    city?: string;
    source?: string;
    manager?: string;
  } | null;
  active?: boolean;
  lastError?: string;
  lastSyncedAt?: Date | null;
  rowsSeen?: number;
  rowsImported?: number;
}) {
  return {
    id: sheet._id.toString(),
    name: sheet.name,
    spreadsheetId: sheet.spreadsheetId,
    tab: sheet.tab,
    columns: {
      name: sheet.columns?.name || defaultColumns.name,
      phone: sheet.columns?.phone || defaultColumns.phone,
      city: sheet.columns?.city || defaultColumns.city,
      source: sheet.columns?.source || defaultColumns.source,
      manager: sheet.columns?.manager || defaultColumns.manager,
    },
    active: sheet.active !== false,
    lastError: sheet.lastError || "",
    lastSyncedAt: sheet.lastSyncedAt?.toISOString?.() || null,
    rowsSeen: sheet.rowsSeen || 0,
    rowsImported: sheet.rowsImported || 0,
    sheetsConfigured: sheetsConfigured(),
  };
}

function serializeLead(lead: {
  _id: { toString(): string };
  sheetId?: { toString(): string } | null;
  rowNumber: number;
  name?: string;
  phone: string;
  city?: string;
  source?: string;
  managerEmail?: string;
  createdAt?: Date;
}) {
  return {
    id: lead._id.toString(),
    sheetId: lead.sheetId.toString(),
    rowNumber: lead.rowNumber,
    name: lead.name || "",
    phone: lead.phone,
    city: lead.city || "",
    source: lead.source || "",
    managerEmail: lead.managerEmail || "",
    createdAt: lead.createdAt?.toISOString?.() || null,
  };
}

export async function listLeadSheets(_req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const sheets = await LeadSheet.find().sort({ createdAt: -1 }).limit(50);
    const leads = await SheetLead.find({ sheetId: { $in: sheets.map((sheet) => sheet._id) } })
      .sort({ rowNumber: 1, createdAt: 1 })
      .lean();
    res.json({
      sheetsConfigured: sheetsConfigured(),
      sheets: sheets.map((sheet) => serializeSheet(sheet)),
      rows: leads.map((lead) => serializeLead(lead)),
    });
  } catch (err) {
    next(err);
  }
}

export async function createLeadSheet(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const parsed = sheetBody.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: parsed.error.issues[0]?.message || "Enter the sheet details." });
      return;
    }
    const sheet = await LeadSheet.create(parsed.data);
    try {
      await syncLeadSheet(sheet._id.toString());
    } catch (err) {
      sheet.lastError = err instanceof Error ? err.message : "Could not read that sheet.";
      await sheet.save();
    }
    const saved = await LeadSheet.findById(sheet._id);
    const rows = await SheetLead.find({ sheetId: sheet._id }).sort({ rowNumber: 1 }).lean();
    res.status(201).json({
      sheet: serializeSheet(saved || sheet),
      rows: rows.map((lead) => serializeLead(lead)),
    });
  } catch (err) {
    const code = err && typeof err === "object" && "code" in err ? (err as { code?: number }).code : 0;
    if (code === 11000) {
      res.status(409).json({ error: "That spreadsheet tab is already connected." });
      return;
    }
    next(err);
  }
}

export async function patchLeadSheet(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const parsed = sheetBody.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: parsed.error.issues[0]?.message || "Check the sheet details." });
      return;
    }
    const sheet = await LeadSheet.findByIdAndUpdate(req.params.id, parsed.data, { new: true });
    if (!sheet) {
      res.status(404).json({ error: "Sheet not found." });
      return;
    }
    res.json({ sheet: serializeSheet(sheet) });
  } catch (err) {
    next(err);
  }
}

export async function deleteLeadSheet(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const sheet = await LeadSheet.findByIdAndDelete(req.params.id);
    if (!sheet) {
      res.status(404).json({ error: "Sheet not found." });
      return;
    }
    await SheetLead.deleteMany({ sheetId: sheet._id });
    res.json({ ok: true });
  } catch (err) {
    next(err);
  }
}

export async function syncLeadSheetHandler(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const result = await syncLeadSheet(String(req.params.id));
    const rows = await SheetLead.find({ sheetId: result.sheet._id }).sort({ rowNumber: 1 }).lean();
    res.json({
      sheet: serializeSheet(result.sheet),
      imported: result.imported,
      rows: rows.map((lead) => serializeLead(lead)),
    });
  } catch (err) {
    const message = err instanceof Error ? err.message : "Could not sync that sheet.";
    if (message === "Sheet not found.") {
      res.status(404).json({ error: message });
      return;
    }
    res.status(400).json({ error: message });
  }
}
