import { z } from "zod";
import type { Response, NextFunction } from "express";
import type { AuthRequest } from "../middleware/auth.js";
import { ClientApiAccessLog } from "../models/ClientApiAccessLog.js";
import { ClientApiKey } from "../models/ClientApiKey.js";
import { ClientCandidateDelivery } from "../models/ClientCandidateDelivery.js";
import { env } from "../config/env.js";
import { listNonBikeOutputCandidates } from "../services/outputSheets.js";
import {
  generateClientApiKey,
  hashClientApiKey,
} from "../services/clientApiKeys.js";
import { keyHintFrom } from "../services/clientApiAccess.js";

function parseDayStart(raw: string | undefined, fallback: Date) {
  const value = String(raw || "").trim();
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return fallback;
  return new Date(`${value}T00:00:00.000Z`);
}

function parseDayEnd(raw: string | undefined, fallback: Date) {
  const value = String(raw || "").trim();
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return fallback;
  return new Date(`${value}T23:59:59.999Z`);
}

function isoDayUtc(date = new Date()) {
  return date.toISOString().slice(0, 10);
}

function daysAgoIso(days: number) {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() - days);
  return isoDayUtc(d);
}

async function serializeKeysWithRangeStats(fromDate: Date, toDate: Date) {
  const keys = await ClientApiKey.find().sort({ createdAt: -1 }).lean();
  const usage = await ClientApiAccessLog.aggregate<{
    _id: string;
    requests: number;
    ok: number;
    candidates: number;
  }>([
    {
      $match: {
        createdAt: { $gte: fromDate, $lte: toDate },
        keyId: { $nin: ["", null] },
      },
    },
    {
      $group: {
        _id: "$keyId",
        requests: { $sum: 1 },
        ok: {
          $sum: { $cond: [{ $eq: ["$statusCode", 200] }, 1, 0] },
        },
        candidates: {
          $sum: {
            $cond: [
              { $eq: ["$statusCode", 200] },
              { $ifNull: ["$candidateCount", 0] },
              0,
            ],
          },
        },
      },
    },
  ]);
  const byKey = new Map(usage.map((row) => [row._id, row]));

  const list = keys.map((row) => {
    const stats = byKey.get(String(row._id));
    return {
      id: String(row._id),
      label: row.label,
      keyHint: row.keyHint,
      active: row.active !== false,
      source: "db" as const,
      createdAt: row.createdAt,
      lastUsedAt: row.lastUsedAt,
      requestCount: row.requestCount || 0,
      rangeRequests: stats?.requests || 0,
      rangeOk: stats?.ok || 0,
      rangeCandidates: stats?.candidates || 0,
    };
  });

  if (env.outputClientApiKey) {
    const envStats = byKey.get("env");
    list.unshift({
      id: "env",
      label: "Environment key",
      keyHint: keyHintFrom(env.outputClientApiKey),
      active: true,
      source: "env" as const,
      createdAt: null as unknown as Date,
      lastUsedAt: null,
      requestCount: envStats?.requests || 0,
      rangeRequests: envStats?.requests || 0,
      rangeOk: envStats?.ok || 0,
      rangeCandidates: envStats?.candidates || 0,
    });
  }

  return list;
}

export async function clientApiTracking(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    const to = String(req.query.to || isoDayUtc()).slice(0, 10);
    const from = String(req.query.from || daysAgoIso(6)).slice(0, 10);
    const fromDate = parseDayStart(from, new Date(Date.now() - 6 * 86400_000));
    const toDate = parseDayEnd(to, new Date());
    const page = Math.max(1, Number(req.query.page) || 1);
    const limit = Math.min(100, Math.max(1, Number(req.query.limit) || 25));
    const skip = (page - 1) * limit;
    const deliveryPage = Math.max(1, Number(req.query.deliveryPage) || 1);
    const deliveryLimit = Math.min(
      100,
      Math.max(1, Number(req.query.deliveryLimit) || 25),
    );
    const deliverySkip = (deliveryPage - 1) * deliveryLimit;
    const keyId = String(req.query.keyId || "").trim();

    const filter: Record<string, unknown> = {
      createdAt: { $gte: fromDate, $lte: toDate },
    };
    if (keyId) filter.keyId = keyId;

    const deliveryMatch = keyId ? { keyId } : {};
    const [
      total,
      logs,
      statusGroups,
      okAgg,
      keys,
      poolAll,
      poolPending,
      deliveryStatusGroups,
      deliveries,
      deliveryTotal,
    ] = await Promise.all([
      ClientApiAccessLog.countDocuments(filter),
      ClientApiAccessLog.find(filter)
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .lean(),
      ClientApiAccessLog.aggregate<{ _id: number; count: number }>([
        { $match: filter },
        { $group: { _id: "$statusCode", count: { $sum: 1 } } },
      ]),
      ClientApiAccessLog.aggregate<{
        _id: null;
        requests: number;
        candidates: number;
      }>([
        { $match: { ...filter, statusCode: 200 } },
        {
          $group: {
            _id: null,
            requests: { $sum: 1 },
            candidates: { $sum: { $ifNull: ["$candidateCount", 0] } },
          },
        },
      ]),
      serializeKeysWithRangeStats(fromDate, toDate),
      listNonBikeOutputCandidates({ limit: 2000 }),
      listNonBikeOutputCandidates({ pendingOnly: true, limit: 2000 }),
      ClientCandidateDelivery.aggregate<{ _id: string; count: number }>([
        { $match: deliveryMatch },
        { $group: { _id: "$status", count: { $sum: 1 } } },
      ]),
      ClientCandidateDelivery.find(deliveryMatch)
        .sort({ statusUpdatedAt: -1, sharedAt: -1 })
        .skip(deliverySkip)
        .limit(deliveryLimit)
        .lean(),
      ClientCandidateDelivery.countDocuments(deliveryMatch),
    ]);

    const byStatus: Record<string, number> = {};
    for (const row of statusGroups) {
      byStatus[String(row._id)] = row.count;
    }

    const dbActive = keys.filter((k) => k.source === "db" && k.active).length;
    const candidateStatus: Record<string, number> = {
      shared: 0,
      onboarded: 0,
      not_onboarded: 0,
    };
    for (const row of deliveryStatusGroups) {
      candidateStatus[String(row._id)] = row.count;
    }

    const pages = Math.max(1, Math.ceil(total / limit));
    const deliveryPages = Math.max(1, Math.ceil(deliveryTotal / deliveryLimit));

    res.json({
      from,
      to,
      page,
      pages,
      limit,
      total,
      deliveryPage,
      deliveryPages,
      deliveryLimit,
      keyId: keyId || "",
      configured: dbActive > 0 || Boolean(env.outputClientApiKey),
      rateLimitPerMin: env.outputClientRateLimitPerMin,
      keys,
      summary: {
        requests: total,
        ok: byStatus["200"] || 0,
        unauthorized: byStatus["401"] || 0,
        rateLimited: byStatus["429"] || 0,
        otherErrors:
          total -
          (byStatus["200"] || 0) -
          (byStatus["401"] || 0) -
          (byStatus["429"] || 0),
        candidatesReturned: okAgg[0]?.candidates || 0,
      },
      pool: {
        total: poolAll.length,
        pending: poolPending.length,
        exported: Math.max(0, poolAll.length - poolPending.length),
      },
      candidateStatus,
      deliveryTotal,
      deliveries: deliveries.map((row) => ({
        id: String(row._id),
        keyId: row.keyId,
        keyLabel: row.keyLabel || "",
        exportId: row.exportId,
        recordId: row.recordId || "",
        source: row.source || "",
        name: row.name || "",
        mobile: row.mobile || "",
        city: row.city || "",
        locality: row.locality || "",
        status: row.status,
        sharedAt: row.sharedAt,
        statusUpdatedAt: row.statusUpdatedAt,
        note: row.note || "",
      })),
      byStatus,
      logs: logs.map((row) => ({
        id: String(row._id),
        createdAt: row.createdAt,
        path: row.path,
        method: row.method,
        statusCode: row.statusCode,
        keyId: row.keyId || "",
        keyLabel: row.keyLabel || "",
        keyHint: row.keyHint,
        ip: row.ip,
        userAgent: row.userAgent,
        since: row.since,
        limit: row.limit,
        pendingOnly: row.pendingOnly,
        candidateCount: row.candidateCount,
        error: row.error,
        durationMs: row.durationMs,
      })),
    });
  } catch (err) {
    next(err);
  }
}

const createKeySchema = z.object({
  label: z.string().trim().min(2).max(80),
});

export async function createClientApiKey(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    const parsed = createKeySchema.safeParse(req.body || {});
    if (!parsed.success) {
      res.status(400).json({ error: "Enter a label for this API key." });
      return;
    }

    const plaintext = generateClientApiKey();
    const row = await ClientApiKey.create({
      label: parsed.data.label,
      keyHash: hashClientApiKey(plaintext),
      keyHint: keyHintFrom(plaintext),
      active: true,
      createdByAdminId: req.userId || null,
    });

    res.status(201).json({
      key: {
        id: String(row._id),
        label: row.label,
        keyHint: row.keyHint,
        active: true,
        createdAt: row.createdAt,
      },
      /** Shown once — copy now; plaintext is not stored. */
      plaintext,
    });
  } catch (err) {
    next(err);
  }
}

const patchKeySchema = z.object({
  label: z.string().trim().min(2).max(80).optional(),
  active: z.boolean().optional(),
});

export async function patchClientApiKey(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    const id = String(req.params.id || "").trim();
    if (!id || id === "env") {
      res.status(400).json({ error: "Environment key cannot be edited here." });
      return;
    }
    const parsed = patchKeySchema.safeParse(req.body || {});
    if (!parsed.success) {
      res.status(400).json({ error: "Invalid key update." });
      return;
    }
    const updates: Record<string, unknown> = {};
    if (parsed.data.label !== undefined) updates.label = parsed.data.label;
    if (parsed.data.active !== undefined) updates.active = parsed.data.active;
    if (!Object.keys(updates).length) {
      res.status(400).json({ error: "Nothing to update." });
      return;
    }

    const row = await ClientApiKey.findByIdAndUpdate(
      id,
      { $set: updates },
      { new: true },
    );
    if (!row) {
      res.status(404).json({ error: "API key not found." });
      return;
    }

    res.json({
      key: {
        id: String(row._id),
        label: row.label,
        keyHint: row.keyHint,
        active: row.active !== false,
        createdAt: row.createdAt,
        lastUsedAt: row.lastUsedAt,
        requestCount: row.requestCount || 0,
      },
    });
  } catch (err) {
    next(err);
  }
}

export async function deleteClientApiKey(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    const id = String(req.params.id || "").trim();
    if (!id || id === "env") {
      res.status(400).json({ error: "Environment key cannot be deleted here." });
      return;
    }
    const row = await ClientApiKey.findByIdAndDelete(id);
    if (!row) {
      res.status(404).json({ error: "API key not found." });
      return;
    }
    res.json({ ok: true });
  } catch (err) {
    next(err);
  }
}
