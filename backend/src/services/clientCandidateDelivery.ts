import {
  CLIENT_CANDIDATE_STATUSES,
  ClientCandidateDelivery,
  type ClientCandidateStatus,
} from "../models/ClientCandidateDelivery.js";
import type { NonBikeOutputCandidate } from "./outputSheets.js";

export function isClientCandidateStatus(
  value: string,
): value is ClientCandidateStatus {
  return (CLIENT_CANDIDATE_STATUSES as readonly string[]).includes(value);
}

export async function deliveryMapForKey(keyId: string) {
  const rows = await ClientCandidateDelivery.find({ keyId })
    .select("exportId status sharedAt statusUpdatedAt note")
    .lean();
  return new Map(
    rows.map((row) => [
      row.exportId,
      {
        status: row.status as ClientCandidateStatus,
        sharedAt: row.sharedAt,
        statusUpdatedAt: row.statusUpdatedAt,
        note: row.note || "",
      },
    ]),
  );
}

export async function sharedExportIdsForKey(keyId: string) {
  const rows = await ClientCandidateDelivery.find({ keyId })
    .select("exportId")
    .lean();
  return new Set(rows.map((row) => row.exportId));
}

/** Mark candidates as shared with this key without downgrading onboard status. */
export async function markCandidatesSharedWithKey(input: {
  keyId: string;
  keyLabel: string;
  candidates: NonBikeOutputCandidate[];
}) {
  const { keyId, keyLabel, candidates } = input;
  if (!keyId || !candidates.length) return;

  const ops = candidates.map((row) => ({
    updateOne: {
      filter: { keyId, exportId: row.exportId },
      update: {
        $setOnInsert: {
          keyId,
          exportId: row.exportId,
          status: "shared",
          sharedAt: new Date(),
        },
        $set: {
          keyLabel,
          recordId: row.recordId,
          source: row.source,
          name: row.name,
          mobile: row.mobile,
          city: row.city,
          locality: row.locality,
        },
      },
      upsert: true,
    },
  }));

  await ClientCandidateDelivery.bulkWrite(ops, { ordered: false });
}

export async function updateCandidateStatusForKey(input: {
  keyId: string;
  keyLabel: string;
  exportId: string;
  status: ClientCandidateStatus;
  note?: string;
}) {
  const exportId = String(input.exportId || "").trim();
  if (!exportId) return null;

  const now = new Date();
  const $set: Record<string, unknown> = {
    keyLabel: input.keyLabel,
    status: input.status,
    statusUpdatedAt: now,
  };
  if (input.note !== undefined) {
    $set.note = String(input.note || "").slice(0, 300);
  }

  const row = await ClientCandidateDelivery.findOneAndUpdate(
    { keyId: input.keyId, exportId },
    {
      $set,
      $setOnInsert: {
        keyId: input.keyId,
        exportId,
        sharedAt: now,
        source: exportId.startsWith("sh:") ? "sheet" : "gigkaro",
      },
    },
    { upsert: true, new: true },
  );
  return row;
}
