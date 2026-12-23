import type { NextFunction, Response } from "express";
import type { AuthRequest } from "../middleware/auth.js";
import { normalizeIndianMobile } from "../data/vahanClients.js";
import {
  createAssignedLeads,
  leadCsvTemplate,
  listLeadAssignees,
  parseLeadCsv,
  resolveLeadAssignees,
} from "../services/leadIntake.js";

function statusOf(err: unknown) {
  return typeof err === "object" && err && "status" in err
    ? Number((err as { status?: number }).status) || 500
    : 500;
}

export async function listLeadIntakeAssignees(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    if (!req.user) {
      res.status(401).json({ error: "Authentication required." });
      return;
    }
    const search = String(req.query.q || "").trim();
    res.json({ users: await listLeadAssignees(req.user, search) });
  } catch (err) {
    next(err);
  }
}

export function downloadLeadCsvTemplate(
  _req: AuthRequest,
  res: Response,
) {
  res.setHeader("Content-Type", "text/csv; charset=utf-8");
  res.setHeader(
    "Content-Disposition",
    'attachment; filename="gigkaro-leads-template.csv"',
  );
  res.send(leadCsvTemplate());
}

export async function createSingleLead(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    if (!req.user) {
      res.status(401).json({ error: "Authentication required." });
      return;
    }
    const name = String(req.body?.name || "").trim();
    const city = String(req.body?.city || "").trim();
    const source = String(req.body?.source || "").trim();
    const phone = normalizeIndianMobile(String(req.body?.phone || ""));
    if (!name) {
      res.status(400).json({ error: "Enter a name." });
      return;
    }
    if (!phone) {
      res.status(400).json({ error: "Enter a valid Indian mobile number." });
      return;
    }
    if (!city) {
      res.status(400).json({ error: "Enter a location." });
      return;
    }
    if (!source) {
      res.status(400).json({ error: "Enter a source." });
      return;
    }
    const assignees = await resolveLeadAssignees(req.user, [
      String(req.body?.assigneeId || ""),
    ]);
    const result = await createAssignedLeads(
      [
        {
          name,
          phone,
          city,
          source,
          company: String(req.body?.company || "").trim(),
          locality: String(req.body?.locality || "").trim(),
        },
      ],
      assignees,
    );
    res.status(201).json(result);
  } catch (err) {
    const status = statusOf(err);
    if (status < 500) {
      res.status(status).json({
        error: err instanceof Error ? err.message : "Could not add that lead.",
      });
      return;
    }
    next(err);
  }
}

export async function createBulkLeads(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    if (!req.user) {
      res.status(401).json({ error: "Authentication required." });
      return;
    }
    if (!req.file?.buffer) {
      res.status(400).json({ error: "Upload a CSV file." });
      return;
    }
    const rawIds = req.body?.assigneeIds;
    const assigneeIds = Array.isArray(rawIds)
      ? rawIds.map(String)
      : String(rawIds || "")
          .split(",")
          .map((value) => value.trim())
          .filter(Boolean);
    const assignees = await resolveLeadAssignees(req.user, assigneeIds);
    const rows = parseLeadCsv(req.file.buffer);
    const result = await createAssignedLeads(rows, assignees);
    res.status(201).json(result);
  } catch (err) {
    const status = statusOf(err);
    if (status < 500) {
      res.status(status).json({
        error: err instanceof Error ? err.message : "Could not import those leads.",
      });
      return;
    }
    next(err);
  }
}
