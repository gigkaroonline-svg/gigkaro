import type { Request, Response, NextFunction } from "express";
import { OUTPUT_SHEET_HEADERS } from "../data/outputSheetFields.js";
import { listNonBikeOutputCandidates } from "../services/outputSheets.js";

/**
 * Same non-bike candidate pool as admin Output sheets.
 * GET /api/client/output-candidates
 * Auth: X-Api-Key: <OUTPUT_CLIENT_API_KEY>
 *
 * Query:
 * - since: ISO date (optional) — only rows applied on/after this time
 * - limit: 1–2000 (default 500)
 * - pendingOnly: true — only rows not yet pushed to any output sheet
 */
export async function listOutputCandidates(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  try {
    const sinceRaw = String(req.query.since || "").trim();
    let since: Date | undefined;
    if (sinceRaw) {
      const parsed = new Date(sinceRaw);
      if (Number.isNaN(parsed.getTime())) {
        res.status(400).json({ error: "since must be a valid ISO date." });
        return;
      }
      since = parsed;
    }
    const pendingOnly =
      req.query.pendingOnly === "true" || req.query.pendingOnly === "1";
    const rawLimit = Number(req.query.limit);
    const limit =
      Number.isFinite(rawLimit) && rawLimit > 0 ? rawLimit : 500;

    const candidates = await listNonBikeOutputCandidates({
      since,
      pendingOnly,
      limit,
    });

    res.json({
      headers: [...OUTPUT_SHEET_HEADERS],
      count: candidates.length,
      candidates: candidates.map((row) => ({
        name: row.name,
        mobile: row.mobile,
        bike: row.bike,
        city: row.city,
        locality: row.locality,
        appliedAt: row.appliedAt,
        recordId: row.recordId,
        source: row.source,
        exportId: row.exportId,
      })),
    });
  } catch (err) {
    next(err);
  }
}
