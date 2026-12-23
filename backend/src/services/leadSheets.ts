import { LeadSheet } from "../models/LeadSheet.js";
import { SheetLead } from "../models/SheetLead.js";
import { normalizeIndianMobile } from "../data/vahanClients.js";
import { readSheet, sheetsConfigured } from "./sheets.js";

function cell(row: string[], headers: string[], header: string) {
  const index = headers.findIndex((item) => item.trim().toLowerCase() === header.trim().toLowerCase());
  return index >= 0 ? String(row[index] || "").trim() : "";
}

function normalizeEmail(value: string) {
  return value.trim().toLowerCase();
}

export async function syncLeadSheet(id: string) {
  const sheet = await LeadSheet.findById(id);
  if (!sheet) throw new Error("Sheet not found.");
  if (!sheetsConfigured()) {
    sheet.lastError = "Google service account is not configured.";
    await sheet.save();
    return { sheet, imported: 0 };
  }

  try {
    const rows = await readSheet(sheet.spreadsheetId, sheet.tab);
    const headers = (rows[0] || []).map((header) => String(header || ""));
    const phoneHeader = sheet.columns?.phone || "Number";
    const kept: string[] = [];
    let imported = 0;
    let skipped = 0;

    for (const [index, row] of rows.slice(1).entries()) {
      const phone = normalizeIndianMobile(cell(row, headers, phoneHeader));
      if (!phone) {
        if (row.some((value) => String(value || "").trim())) skipped += 1;
        continue;
      }
      const sourceRef = `${sheet.spreadsheetId}:${sheet.tab}:row:${index + 2}`;
      const managerEmail = cell(row, headers, sheet.columns?.manager || "Manager email");
      await SheetLead.findOneAndUpdate(
        { sheetId: sheet._id, sourceRef },
        {
          $set: {
            sheetId: sheet._id,
            sourceRef,
            rowNumber: index + 2,
            name: cell(row, headers, sheet.columns?.name || "Name"),
            phone,
            city: cell(row, headers, sheet.columns?.city || "location"),
            locality: cell(row, headers, "Locality"),
            company: cell(row, headers, "Company"),
            source: cell(row, headers, sheet.columns?.source || "Source"),
            managerEmail,
            managerKey: normalizeEmail(managerEmail),
          },
        },
        { upsert: true },
      );
      kept.push(sourceRef);
      imported += 1;
    }

    await SheetLead.deleteMany({
      sheetId: sheet._id,
      sourceRef: { $nin: kept },
    });

    sheet.rowsSeen = Math.max(0, rows.length - 1);
    sheet.rowsImported = imported;
    sheet.lastError = skipped
      ? `${skipped} row${skipped === 1 ? "" : "s"} skipped because the mobile number is missing or invalid.`
      : "";
    sheet.lastSyncedAt = new Date();
    await sheet.save();
    return { sheet, imported };
  } catch (err) {
    sheet.lastError = err instanceof Error ? err.message : "Could not read that sheet.";
    sheet.lastSyncedAt = new Date();
    await sheet.save();
    throw err;
  }
}
