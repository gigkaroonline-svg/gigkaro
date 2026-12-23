import { randomUUID } from "crypto";
import { isManagerRole } from "../auth/roles.js";
import { normalizeIndianMobile } from "../data/vahanClients.js";
import { SheetLead } from "../models/SheetLead.js";
import { User, type UserDoc } from "../models/User.js";

export const LEAD_CSV_HEADERS = [
  "Name",
  "Number",
  "location",
  "Source",
  "Company",
  "Locality",
] as const;
export const LEAD_CSV_MAX_ROWS = 300;

export type LeadIntakeRow = {
  name: string;
  phone: string;
  city: string;
  source: string;
  company?: string;
  locality?: string;
};

function requireLeadText(value: string, label: string, row?: number) {
  const text = value.trim();
  if (!text) {
    throw httpError(row ? `Row ${row} needs a ${label}.` : `Enter a ${label}.`);
  }
  return text;
}

export type LeadAssignee = {
  id: string;
  name: string;
  email: string;
  role: string;
};

function normalizeEmail(value: string) {
  return value.trim().toLowerCase();
}

function httpError(message: string, status = 400) {
  return Object.assign(new Error(message), { status });
}

function escapeRegex(value: string) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

export async function listLeadAssignees(
  user: UserDoc,
  search = "",
): Promise<LeadAssignee[]> {
  const scope: Record<string, unknown> = isManagerRole(user.role)
    ? {
        $or: [
          { _id: user._id },
          { role: "recruiter", managerId: user._id },
        ],
      }
    : { role: { $in: ["hiring_manager", "partner", "recruiter"] } };
  const query = search.trim();
  const filter: Record<string, unknown> = query
    ? {
        $and: [
          scope,
          {
            $or: [
              { name: new RegExp(escapeRegex(query), "i") },
              { email: new RegExp(escapeRegex(query), "i") },
            ],
          },
        ],
      }
    : scope;
  const users = await User.find(filter)
    .select("name email role")
    .sort({ name: 1, email: 1 })
    .limit(500);
  return users
    .filter((person) => person.email)
    .map((person) => ({
      id: person._id.toString(),
      name: person.name || "",
      email: person.email || "",
      role: person.role,
    }));
}

export async function resolveLeadAssignees(user: UserDoc, ids: string[]) {
  const unique = [...new Set(ids.map((id) => String(id || "").trim()).filter(Boolean))];
  if (!unique.length) throw httpError("Choose at least one team member.");
  const allowed = await listLeadAssignees(user);
  const byId = new Map(allowed.map((person) => [person.id, person]));
  const assignees = unique.map((id) => byId.get(id)).filter(Boolean) as LeadAssignee[];
  if (assignees.length !== unique.length) {
    throw httpError("Choose team members you can assign leads to.");
  }
  return assignees;
}

function parseCsv(text: string) {
  const input = text.replace(/^\uFEFF/, "");
  const rows: string[][] = [];
  let row: string[] = [];
  let cell = "";
  let quoted = false;

  for (let i = 0; i < input.length; i += 1) {
    const char = input[i];
    const next = input[i + 1];
    if (quoted) {
      if (char === '"' && next === '"') {
        cell += '"';
        i += 1;
      } else if (char === '"') {
        quoted = false;
      } else {
        cell += char;
      }
      continue;
    }
    if (char === '"') {
      quoted = true;
      continue;
    }
    if (char === ",") {
      row.push(cell);
      cell = "";
      continue;
    }
    if (char === "\n") {
      row.push(cell);
      rows.push(row);
      row = [];
      cell = "";
      continue;
    }
    if (char === "\r") continue;
    cell += char;
  }
  if (quoted) throw httpError("The CSV has an unclosed quote.");
  if (cell.length || row.length) {
    row.push(cell);
    rows.push(row);
  }
  return rows;
}

function headerKey(value: string) {
  return value.trim().toLowerCase();
}

export function parseLeadCsv(buffer: Buffer) {
  const rows = parseCsv(buffer.toString("utf8"));
  if (!rows.length) throw httpError("The CSV is empty.");
  const headers = rows[0].map((value) => value.trim());
  const expected = LEAD_CSV_HEADERS.map(headerKey);
  const actual = headers.map(headerKey);
  if (
    actual.length !== expected.length ||
    actual.some((value, index) => value !== expected[index])
  ) {
    throw httpError(
      `Use the CSV template with columns ${LEAD_CSV_HEADERS.join(", ")}.`,
    );
  }

  const leads: LeadIntakeRow[] = [];
  for (const [index, row] of rows.slice(1).entries()) {
    const values = LEAD_CSV_HEADERS.map((_, column) => String(row[column] || "").trim());
    if (values.every((value) => !value) && row.every((value) => !String(value || "").trim())) {
      continue;
    }
    if (row.length > LEAD_CSV_HEADERS.length && row.slice(LEAD_CSV_HEADERS.length).some((value) => String(value || "").trim())) {
      throw httpError(`Row ${index + 2} has extra columns. Use the CSV template.`);
    }
    const phone = normalizeIndianMobile(values[1]);
    if (!phone) {
      throw httpError(`Row ${index + 2} needs a valid Indian mobile number.`);
    }
    leads.push({
      name: requireLeadText(values[0], "name", index + 2),
      phone,
      city: requireLeadText(values[2], "location", index + 2),
      source: requireLeadText(values[3], "source", index + 2),
      company: values[4],
      locality: values[5],
    });
  }

  if (!leads.length) throw httpError("The CSV has no lead rows.");
  if (leads.length > LEAD_CSV_MAX_ROWS) {
    throw httpError(`Upload at most ${LEAD_CSV_MAX_ROWS} leads at a time.`);
  }
  return leads;
}

function assignmentPlan(count: number, assignees: LeadAssignee[]) {
  return assignees.map((assignee, index) => {
    const base = Math.floor(count / assignees.length);
    const extra = index < count % assignees.length ? 1 : 0;
    return { ...assignee, count: base + extra };
  });
}

export async function createAssignedLeads(
  rows: LeadIntakeRow[],
  assignees: LeadAssignee[],
) {
  const docs = rows.map((row, index) => {
    const assignee = assignees[index % assignees.length];
    return {
      sourceRef: `manual:${randomUUID()}`,
      rowNumber: index + 1,
      name: row.name,
      phone: row.phone,
      city: row.city,
      locality: row.locality || "",
      company: row.company || "",
      source: row.source,
      managerEmail: assignee.email,
      managerKey: normalizeEmail(assignee.email),
    };
  });
  const created = await SheetLead.insertMany(docs);
  return {
    imported: created.length,
    assignments: assignmentPlan(created.length, assignees),
    leads: created.map((lead, index) => ({
      id: lead._id.toString(),
      name: lead.name || "",
      phone: lead.phone,
      city: lead.city || "",
      locality: lead.locality || "",
      company: lead.company || "",
      source: lead.source || "",
      assignee: assignees[index % assignees.length],
    })),
  };
}

export function leadCsvTemplate() {
  return `${LEAD_CSV_HEADERS.join(",")}\n`;
}
