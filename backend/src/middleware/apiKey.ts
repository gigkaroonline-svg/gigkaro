import { timingSafeEqual } from "node:crypto";
import type { Request, Response, NextFunction } from "express";
import { env } from "../config/env.js";

const WINDOW_MS = 60_000;
const hitsByKey = new Map<string, number[]>();

function readProvidedKey(req: Request) {
  const headerKey = String(req.header("x-api-key") || "").trim();
  const bearer = String(req.header("authorization") || "");
  const bearerKey = bearer.toLowerCase().startsWith("bearer ")
    ? bearer.slice(7).trim()
    : "";
  return headerKey || bearerKey;
}

function apiKeysMatch(provided: string, expected: string) {
  const a = Buffer.from(provided);
  const b = Buffer.from(expected);
  if (a.length !== b.length) return false;
  return timingSafeEqual(a, b);
}

/** Require `X-Api-Key` (or Bearer) matching OUTPUT_CLIENT_API_KEY. */
export function requireOutputClientApiKey(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  const expected = env.outputClientApiKey;
  if (!expected) {
    res.status(503).json({ error: "Output client API is not configured." });
    return;
  }
  const provided = readProvidedKey(req);
  if (!provided || !apiKeysMatch(provided, expected)) {
    res.status(401).json({ error: "Invalid API key." });
    return;
  }
  (req as Request & { outputClientKey?: string }).outputClientKey = provided;
  next();
}

/** Rolling 60s window — default 60 requests/minute per API key. */
export function rateLimitOutputClientApi(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  const key =
    (req as Request & { outputClientKey?: string }).outputClientKey ||
    readProvidedKey(req) ||
    "anonymous";
  const limit = env.outputClientRateLimitPerMin;
  const now = Date.now();
  const recent = (hitsByKey.get(key) || []).filter((at) => at > now - WINDOW_MS);
  if (recent.length >= limit) {
    const retryAfterSec = Math.max(
      1,
      Math.ceil((recent[0] + WINDOW_MS - now) / 1000),
    );
    res.setHeader("Retry-After", String(retryAfterSec));
    res.setHeader("X-RateLimit-Limit", String(limit));
    res.setHeader("X-RateLimit-Remaining", "0");
    res.status(429).json({
      error: "Too many requests. Try again shortly.",
      limit,
      windowSeconds: 60,
      retryAfterSeconds: retryAfterSec,
    });
    return;
  }
  recent.push(now);
  hitsByKey.set(key, recent);
  res.setHeader("X-RateLimit-Limit", String(limit));
  res.setHeader("X-RateLimit-Remaining", String(Math.max(0, limit - recent.length)));
  next();
}
