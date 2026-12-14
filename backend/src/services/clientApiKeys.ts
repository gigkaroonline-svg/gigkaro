import { createHash, randomBytes, timingSafeEqual } from "node:crypto";
import { env } from "../config/env.js";
import { ClientApiKey } from "../models/ClientApiKey.js";
import { keyHintFrom } from "./clientApiAccess.js";

function secretsEqual(provided: string, expected: string) {
  const a = Buffer.from(provided);
  const b = Buffer.from(expected);
  if (a.length !== b.length) return false;
  return timingSafeEqual(a, b);
}

export type ResolvedClientApiKey = {
  id: string;
  label: string;
  keyHint: string;
  source: "db" | "env";
  raw: string;
};

export function hashClientApiKey(raw: string) {
  return createHash("sha256").update(String(raw || "").trim()).digest("hex");
}

export function generateClientApiKey() {
  return `gk_output_${randomBytes(24).toString("hex")}`;
}

/** Match provided key against DB keys or legacy env key. */
export async function resolveClientApiKey(
  provided: string,
): Promise<ResolvedClientApiKey | null> {
  const raw = String(provided || "").trim();
  if (!raw) return null;

  const keyHash = hashClientApiKey(raw);
  const row = await ClientApiKey.findOne({ keyHash, active: true }).lean();
  if (row) {
    void ClientApiKey.updateOne(
      { _id: row._id },
      {
        $set: { lastUsedAt: new Date() },
        $inc: { requestCount: 1 },
      },
    ).catch(() => {});
    return {
      id: String(row._id),
      label: row.label,
      keyHint: row.keyHint || keyHintFrom(raw),
      source: "db",
      raw,
    };
  }

  const envKey = env.outputClientApiKey;
  if (envKey && secretsEqual(raw, envKey)) {
    return {
      id: "env",
      label: "Environment key",
      keyHint: keyHintFrom(raw),
      source: "env",
      raw,
    };
  }

  return null;
}

export async function hasAnyClientApiKeyConfigured() {
  if (env.outputClientApiKey) return true;
  const count = await ClientApiKey.countDocuments({ active: true });
  return count > 0;
}
