import type { Response, NextFunction } from "express";
import { env } from "../config/env.js";
import {
  logClientApiAccess,
  type OutputClientRequest,
} from "../services/clientApiAccess.js";
import {
  hasAnyClientApiKeyConfigured,
  resolveClientApiKey,
} from "../services/clientApiKeys.js";

const WINDOW_MS = 60_000;
const hitsByKey = new Map<string, number[]>();

function readProvidedKey(req: OutputClientRequest) {
  const headerKey = String(req.header("x-api-key") || "").trim();
  const bearer = String(req.header("authorization") || "");
  const bearerKey = bearer.toLowerCase().startsWith("bearer ")
    ? bearer.slice(7).trim()
    : "";
  return headerKey || bearerKey;
}

/** Require `X-Api-Key` (or Bearer) matching a DB key or OUTPUT_CLIENT_API_KEY. */
export async function requireOutputClientApiKey(
  req: OutputClientRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    const configured = await hasAnyClientApiKeyConfigured();
    if (!configured) {
      logClientApiAccess({
        req,
        statusCode: 503,
        error: "Output client API is not configured.",
      });
      res.status(503).json({ error: "Output client API is not configured." });
      return;
    }

    const provided = readProvidedKey(req);
    const resolved = await resolveClientApiKey(provided);
    if (!resolved) {
      logClientApiAccess({
        req,
        statusCode: 401,
        keyRaw: provided,
        error: "Invalid API key.",
      });
      res.status(401).json({ error: "Invalid API key." });
      return;
    }

    req.outputClientKey = resolved.raw;
    req.outputClientKeyMeta = {
      id: resolved.id,
      label: resolved.label,
      keyHint: resolved.keyHint,
      source: resolved.source,
    };
    next();
  } catch (err) {
    next(err);
  }
}

/** Rolling 60s window — default 60 requests/minute per API key. */
export function rateLimitOutputClientApi(
  req: OutputClientRequest,
  res: Response,
  next: NextFunction,
) {
  const bucket =
    req.outputClientKeyMeta?.id ||
    req.outputClientKey ||
    readProvidedKey(req) ||
    "anonymous";
  const limit = env.outputClientRateLimitPerMin;
  const now = Date.now();
  const recent = (hitsByKey.get(bucket) || []).filter(
    (at) => at > now - WINDOW_MS,
  );
  if (recent.length >= limit) {
    const retryAfterSec = Math.max(
      1,
      Math.ceil((recent[0] + WINDOW_MS - now) / 1000),
    );
    res.setHeader("Retry-After", String(retryAfterSec));
    res.setHeader("X-RateLimit-Limit", String(limit));
    res.setHeader("X-RateLimit-Remaining", "0");
    logClientApiAccess({
      req,
      statusCode: 429,
      error: "Too many requests.",
    });
    res.status(429).json({
      error: "Too many requests. Try again shortly.",
      limit,
      windowSeconds: 60,
      retryAfterSeconds: retryAfterSec,
    });
    return;
  }
  recent.push(now);
  hitsByKey.set(bucket, recent);
  res.setHeader("X-RateLimit-Limit", String(limit));
  res.setHeader(
    "X-RateLimit-Remaining",
    String(Math.max(0, limit - recent.length)),
  );
  next();
}
