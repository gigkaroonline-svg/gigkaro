import type { Request } from "express";
import { ClientApiAccessLog } from "../models/ClientApiAccessLog.js";

export type OutputClientRequest = Request & {
  outputClientKey?: string;
  outputClientKeyMeta?: {
    id: string;
    label: string;
    keyHint: string;
    source: "db" | "env";
  };
};

export function keyHintFrom(raw: string) {
  const key = String(raw || "").trim();
  if (!key) return "";
  return key.length <= 4 ? "****" : `…${key.slice(-4)}`;
}

export function clientIp(req: Request) {
  const forwarded = String(req.headers["x-forwarded-for"] || "")
    .split(",")[0]
    .trim();
  return forwarded || req.ip || req.socket.remoteAddress || "";
}

type LogInput = {
  req: Request;
  statusCode: number;
  path?: string;
  since?: string;
  limit?: number | null;
  pendingOnly?: boolean;
  candidateCount?: number | null;
  error?: string;
  durationMs?: number | null;
  keyRaw?: string;
  keyId?: string;
  keyLabel?: string;
  keyHint?: string;
};

/** Fire-and-forget access log for the client output-candidates API. */
export function logClientApiAccess(input: LogInput) {
  const {
    req,
    statusCode,
    path = req.originalUrl?.split("?")[0] || req.path || "",
    since = "",
    limit = null,
    pendingOnly = false,
    candidateCount = null,
    error = "",
    durationMs = null,
    keyRaw,
  } = input;

  const meta = (req as OutputClientRequest).outputClientKeyMeta;
  const provided =
    keyRaw ||
    (req as OutputClientRequest).outputClientKey ||
    String(req.header("x-api-key") || "").trim() ||
    (String(req.header("authorization") || "")
      .toLowerCase()
      .startsWith("bearer ")
      ? String(req.header("authorization") || "").slice(7).trim()
      : "");

  void ClientApiAccessLog.create({
    path,
    method: req.method || "GET",
    statusCode,
    keyId: input.keyId || meta?.id || "",
    keyLabel: input.keyLabel || meta?.label || "",
    keyHint: input.keyHint || meta?.keyHint || keyHintFrom(provided),
    ip: clientIp(req),
    userAgent: String(req.header("user-agent") || "").slice(0, 300),
    since,
    limit,
    pendingOnly,
    candidateCount,
    error: String(error || "").slice(0, 300),
    durationMs,
  }).catch((err) => {
    console.error(
      "[client-api] access log failed",
      err instanceof Error ? err.message : err,
    );
  });
}
