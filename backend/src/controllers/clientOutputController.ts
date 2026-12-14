import { z } from "zod";
import type { Response, NextFunction } from "express";
import { OUTPUT_SHEET_HEADERS } from "../data/outputSheetFields.js";
import { listNonBikeOutputCandidates } from "../services/outputSheets.js";
import {
  logClientApiAccess,
  type OutputClientRequest,
} from "../services/clientApiAccess.js";
import {
  deliveryMapForKey,
  isClientCandidateStatus,
  markCandidatesSharedWithKey,
  sharedExportIdsForKey,
  updateCandidateStatusForKey,
} from "../services/clientCandidateDelivery.js";

/**
 * Same non-bike candidate pool as admin Output sheets.
 * GET /api/client/output-candidates
 *
 * Query:
 * - since: ISO date (optional)
 * - limit: 1–2000 (default 500)
 * - pendingOnly: true — only candidates not yet shared with THIS API key
 *   (same people can still be shared with other keys)
 */
export async function listOutputCandidates(
  req: OutputClientRequest,
  res: Response,
  next: NextFunction,
) {
  const started = Date.now();
  try {
    const meta = req.outputClientKeyMeta;
    if (!meta?.id) {
      logClientApiAccess({
        req,
        statusCode: 401,
        error: "Invalid API key.",
        durationMs: Date.now() - started,
      });
      res.status(401).json({ error: "Invalid API key." });
      return;
    }

    const sinceRaw = String(req.query.since || "").trim();
    let since: Date | undefined;
    if (sinceRaw) {
      const parsed = new Date(sinceRaw);
      if (Number.isNaN(parsed.getTime())) {
        logClientApiAccess({
          req,
          statusCode: 400,
          since: sinceRaw,
          error: "since must be a valid ISO date.",
          durationMs: Date.now() - started,
        });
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

    // Full pool (not tied to Google output-sheet export). No pre-cap here —
    // pendingOnly must filter against every candidate, then we apply `limit`.
    let candidates = await listNonBikeOutputCandidates({
      since,
      pendingOnly: false,
    });

    if (pendingOnly) {
      const alreadyShared = await sharedExportIdsForKey(meta.id);
      candidates = candidates.filter((row) => !alreadyShared.has(row.exportId));
    }

    const capped = Math.min(2000, Math.max(1, limit));
    candidates = candidates.slice(0, capped);

    if (candidates.length) {
      await markCandidatesSharedWithKey({
        keyId: meta.id,
        keyLabel: meta.label,
        candidates,
      });
    }

    const deliveryMap = await deliveryMapForKey(meta.id);

    logClientApiAccess({
      req,
      statusCode: 200,
      since: sinceRaw,
      limit,
      pendingOnly,
      candidateCount: candidates.length,
      durationMs: Date.now() - started,
    });

    res.json({
      headers: [...OUTPUT_SHEET_HEADERS, "Vendor status"],
      count: candidates.length,
      key: { id: meta.id, label: meta.label },
      candidates: candidates.map((row) => {
        const delivery = deliveryMap.get(row.exportId);
        return {
          name: row.name,
          mobile: row.mobile,
          bike: row.bike,
          city: row.city,
          locality: row.locality,
          appliedAt: row.appliedAt,
          recordId: row.recordId,
          source: row.source,
          exportId: row.exportId,
          /** Per this API key only — other vendors have their own status. */
          vendorStatus: delivery?.status || "shared",
        };
      }),
    });
  } catch (err) {
    logClientApiAccess({
      req,
      statusCode: 500,
      error: err instanceof Error ? err.message : "Server error",
      durationMs: Date.now() - started,
    });
    next(err);
  }
}

const statusUpdateSchema = z.object({
  exportId: z.string().trim().min(1),
  status: z.enum(["onboarded", "not_onboarded", "shared"]),
  note: z.string().trim().max(300).optional(),
});

const statusBatchSchema = z.object({
  updates: z.array(statusUpdateSchema).min(1).max(200),
});

/**
 * PATCH /api/client/output-candidates/status
 * Body: { exportId, status } or { updates: [{ exportId, status }] }
 * status: onboarded | not_onboarded | shared
 */
export async function patchOutputCandidateStatus(
  req: OutputClientRequest,
  res: Response,
  next: NextFunction,
) {
  const started = Date.now();
  try {
    const meta = req.outputClientKeyMeta;
    if (!meta?.id) {
      logClientApiAccess({
        req,
        statusCode: 401,
        path: "/api/client/output-candidates/status",
        error: "Invalid API key.",
        durationMs: Date.now() - started,
      });
      res.status(401).json({ error: "Invalid API key." });
      return;
    }

    const body = req.body || {};
    const batch = Array.isArray(body.updates)
      ? statusBatchSchema.safeParse(body)
      : statusUpdateSchema.safeParse(body);

    if (!batch.success) {
      logClientApiAccess({
        req,
        statusCode: 400,
        path: "/api/client/output-candidates/status",
        error: "Invalid status payload.",
        durationMs: Date.now() - started,
      });
      res.status(400).json({
        error:
          'Send { "exportId": "gk:…", "status": "onboarded" | "not_onboarded" } or { "updates": [...] }.',
      });
      return;
    }

    const updates = "updates" in batch.data ? batch.data.updates : [batch.data];
    const results = [];
    for (const item of updates) {
      if (!isClientCandidateStatus(item.status)) continue;
      const row = await updateCandidateStatusForKey({
        keyId: meta.id,
        keyLabel: meta.label,
        exportId: item.exportId,
        status: item.status,
        note: item.note,
      });
      results.push({
        exportId: item.exportId,
        status: row?.status || item.status,
        statusUpdatedAt: row?.statusUpdatedAt || null,
      });
    }

    logClientApiAccess({
      req,
      statusCode: 200,
      path: "/api/client/output-candidates/status",
      candidateCount: results.length,
      durationMs: Date.now() - started,
    });

    res.json({
      key: { id: meta.id, label: meta.label },
      updated: results.length,
      results,
    });
  } catch (err) {
    logClientApiAccess({
      req,
      statusCode: 500,
      path: "/api/client/output-candidates/status",
      error: err instanceof Error ? err.message : "Server error",
      durationMs: Date.now() - started,
    });
    next(err);
  }
}
