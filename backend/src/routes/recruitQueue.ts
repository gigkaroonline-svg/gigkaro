import { Router, type NextFunction, type Response } from "express";
import mongoose, { Schema } from "mongoose";
import { requireAuth, type AuthRequest } from "../middleware/auth.js";
import { LeadSheet } from "../models/LeadSheet.js";
import { SheetLead } from "../models/SheetLead.js";

/**
 * Shape the EarlyJobs recruit app already reads. Queue rows come from
 * sheetleads and are limited to the signed-in manager's email.
 */
export const recruitQueueRouter = Router();
recruitQueueRouter.use(requireAuth);

const OPEN_STATUSES = new Set(["waiting", "inProgress", "callbackScheduled"]);

const recruitCallSchema = new Schema(
  {
    queueKey: { type: String, unique: true, sparse: true },
    leadId: { type: Schema.Types.ObjectId, index: true },
    applicationId: { type: Schema.Types.ObjectId, index: true },
    status: { type: String, required: true, default: "waiting" },
    disposition: { type: String, default: "" },
    note: { type: String, default: "" },
    attemptCount: { type: Number, default: 0 },
    nextAttemptAt: { type: Date },
    callbackReason: { type: String, default: "" },
    callbackCleared: { type: Boolean, default: false },
  },
  { timestamps: true, collection: "recruit_calls" },
);

const RecruitCall =
  mongoose.models.RecruitCall || mongoose.model("RecruitCall", recruitCallSchema);

const recruitCallLogSchema = new Schema(
  {
    clientCallId: { type: String, index: true },
    recruiterId: { type: Schema.Types.ObjectId, index: true },
    leadId: { type: Schema.Types.ObjectId, index: true },
    candidateName: { type: String, default: "" },
    phone: { type: String, default: "" },
    jobTitle: { type: String, default: "" },
    companyName: { type: String, default: "" },
    source: { type: String, default: "" },
    startedAt: { type: Date, required: true, index: true },
    endedAt: { type: Date, required: true },
    connectedAt: { type: Date },
    lineOutcome: { type: String, default: "connected" },
    disposition: { type: String, default: "" },
    note: { type: String, default: "" },
    dialedNumber: { type: String, default: "" },
    incoming: { type: Boolean, default: false },
  },
  { timestamps: true, collection: "recruit_call_logs" },
);
recruitCallLogSchema.index({ recruiterId: 1, clientCallId: 1 }, { unique: true, sparse: true });

const RecruitCallLog =
  mongoose.models.RecruitCallLog || mongoose.model("RecruitCallLog", recruitCallLogSchema);

async function ensureRecruitCallIndexes() {
  try {
    const indexes = await RecruitCall.collection.indexes();
    const legacy = indexes.find((idx) => idx.name === "applicationId_1" && idx.unique);
    if (legacy) await RecruitCall.collection.dropIndex("applicationId_1");
  } catch {
    // Collection may not exist yet.
  }
  await RecruitCall.syncIndexes();
  await RecruitCallLog.syncIndexes();
}

const emptyShifts = { data: { shifts: [] } };

const CALL_STATUSES = [
  "interested",
  "notInterested",
  "notReachable",
  "ringingNotReachable",
  "callbackRequested",
  "schedule",
  "inProgression",
  "notRelevant",
  "wrongNumber",
  "dnd",
  "switchedOff",
  "salaryIssue",
  "locationIssue",
  "alreadyEmployed",
  "interviewScheduled",
  "interviewCompleted",
  "joined",
  "notJoined",
];

const LINE_OUTCOMES = new Set(["connected", "busy", "noAnswer", "failed", "unreachable", "cancelled"]);
const UNREACHABLE_DISPOSITIONS = new Set(["notReachable", "ringingNotReachable", "switchedOff"]);

type ActivityCall = {
  id: string;
  recruiterId: string;
  clientCallId: string;
  queueItemId: string | null;
  leadId: string | null;
  candidateName: string;
  phone: string;
  jobTitle: string;
  companyName: string;
  source: string;
  startedAt: Date;
  endedAt: Date;
  connectedAt: Date | null;
  lineOutcome: string;
  disposition: string;
  note: string;
  dialedNumber: string;
  incoming: boolean;
};

type LeadRow = {
  _id: mongoose.Types.ObjectId;
  sheetId?: mongoose.Types.ObjectId;
  name?: string;
  phone?: string;
  city?: string;
  locality?: string;
  company?: string;
  source?: string;
  managerEmail?: string;
  createdAt?: Date;
  updatedAt?: Date;
};

function queueKeyFor(lead: LeadRow) {
  return `sheet:${String(lead._id)}`;
}

function loggedInEmail(user?: AuthRequest["user"]) {
  return String(user?.email || user?.profile?.email || "")
    .trim()
    .toLowerCase();
}

/** Admins see every sheet row. Everyone else sees rows assigned to their login email. */
function managerScope(user?: AuthRequest["user"]) {
  if (user?.role === "admin") return null;
  const email = loggedInEmail(user);
  if (!email) return { _id: { $exists: false } };
  const escaped = email.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  return {
    $or: [{ managerKey: email }, { managerEmail: { $regex: `^${escaped}$`, $options: "i" } }],
  };
}

const CLOSING_DISPOSITIONS = new Set([
  "interested",
  "notInterested",
  "wrongNumber",
  "inProgression",
  "notRelevant",
  "dnd",
  "interviewCompleted",
  "joined",
  "notJoined",
  "salaryIssue",
  "locationIssue",
  "alreadyEmployed",
]);

const CALLBACK_DISPOSITIONS = new Set(["callbackRequested", "schedule", "interviewScheduled"]);

/** Not Reachable and similar results stay on the live queue for another attempt. */
function statusForDisposition(disposition: string) {
  if (CLOSING_DISPOSITIONS.has(disposition)) return "completed";
  if (CALLBACK_DISPOSITIONS.has(disposition)) return "callbackScheduled";
  return "waiting";
}

function parseWhen(value: unknown) {
  const raw = String(value || "").trim();
  if (!raw) return null;
  const date = new Date(raw);
  return Number.isNaN(date.getTime()) ? null : date;
}

function parsePeriod(query: AuthRequest["query"]) {
  const from = parseWhen(query.from);
  const to = parseWhen(query.to);
  if (!from || !to || to.getTime() <= from.getTime()) return null;
  if (to.getTime() - from.getTime() > 370 * 24 * 60 * 60 * 1000) return null;
  return { from, to };
}

function lineOutcomeOf(raw: unknown, disposition = "") {
  const value = String(raw || "").trim();
  if (LINE_OUTCOMES.has(value)) return value;
  if (UNREACHABLE_DISPOSITIONS.has(disposition)) return "unreachable";
  if (disposition === "wrongNumber") return "failed";
  if (disposition) return "connected";
  return "noAnswer";
}

function hourInKolkata(date: Date) {
  const hour = new Intl.DateTimeFormat("en-US", {
    timeZone: "Asia/Kolkata",
    hour: "2-digit",
    hourCycle: "h23",
  })
    .formatToParts(date)
    .find((part) => part.type === "hour")?.value;
  return Number(hour ?? 0);
}

function uniqueDispositionNames(calls: ActivityCall[], disposition: string) {
  const seen = new Set<string>();
  const names: string[] = [];
  for (const call of calls) {
    if (call.disposition !== disposition) continue;
    const key = call.phone || call.candidateName || "";
    if (!key || seen.has(key)) continue;
    seen.add(key);
    names.push(call.candidateName || "Candidate");
  }
  return names;
}

function toCallItem(call: ActivityCall) {
  return {
    id: call.id,
    recruiterId: call.recruiterId,
    clientCallId: call.clientCallId,
    queueItemId: call.queueItemId,
    candidateName: call.candidateName,
    phone: call.phone,
    jobTitle: call.jobTitle || null,
    companyName: call.companyName || null,
    source: call.source || null,
    startedAt: call.startedAt.toISOString(),
    endedAt: call.endedAt.toISOString(),
    connectedAt: call.connectedAt ? call.connectedAt.toISOString() : null,
    lineOutcome: call.lineOutcome,
    disposition: call.disposition || null,
    note: call.note || null,
    dialedNumber: call.dialedNumber || null,
    incoming: call.incoming === true,
  };
}

function summarizeCalls(calls: ActivityCall[]) {
  let talkMs = 0;
  let connected = 0;
  const byHour = new Map<number, { attempts: number; connected: number }>();
  const byOutcome = new Map<string, number>();
  const byStatus = new Map<string, number>(CALL_STATUSES.map((status) => [status, 0]));
  for (const outcome of LINE_OUTCOMES) byOutcome.set(outcome, 0);
  for (const call of calls) {
    const outcome = LINE_OUTCOMES.has(call.lineOutcome) ? call.lineOutcome : "connected";
    byOutcome.set(outcome, (byOutcome.get(outcome) ?? 0) + 1);
    const hour = hourInKolkata(call.startedAt);
    const bucket = byHour.get(hour) ?? { attempts: 0, connected: 0 };
    bucket.attempts += 1;
    if (outcome === "connected") {
      connected += 1;
      bucket.connected += 1;
      if (call.connectedAt) {
        const delta = call.endedAt.getTime() - call.connectedAt.getTime();
        if (delta > 0) talkMs += delta;
      }
    }
    byHour.set(hour, bucket);
    if (call.disposition && byStatus.has(call.disposition)) {
      byStatus.set(call.disposition, (byStatus.get(call.disposition) ?? 0) + 1);
    }
  }

  let firstHour = 8;
  let lastHour = 19;
  for (const hour of byHour.keys()) {
    if (hour < firstHour) firstHour = hour;
    if (hour > lastHour) lastHour = hour;
  }
  const hours = [];
  for (let hour = firstHour; hour <= lastHour; hour += 1) {
    const bucket = byHour.get(hour);
    hours.push({
      hour,
      attempts: bucket?.attempts ?? 0,
      connected: bucket?.connected ?? 0,
    });
  }
  const first = calls[0];
  const last = calls[calls.length - 1];
  return {
    attempts: calls.length,
    connected,
    talkSeconds: Math.round(talkMs / 1000),
    sessionSeconds: 0,
    firstCallAt: first?.startedAt.toISOString() ?? null,
    lastCallAt: last?.startedAt.toISOString() ?? null,
    firstCallName: first?.candidateName ?? null,
    lastCallName: last?.candidateName ?? null,
    interestedNames: uniqueDispositionNames(calls, "interested"),
    interviewNames: uniqueDispositionNames(calls, "interviewScheduled"),
    joiningNames: uniqueDispositionNames(calls, "joined"),
    hours,
    outcomes: [...byOutcome.entries()].map(([outcome, count]) => ({ outcome, count })),
    statuses: [...byStatus.entries()].map(([status, count]) => ({ status, count })),
  };
}

async function scopedLeads(user?: AuthRequest["user"]) {
  const scope = managerScope(user);
  return (await SheetLead.find(scope || {}).lean()) as LeadRow[];
}

async function sheetNamesFor(leads: LeadRow[]) {
  const sheetIds = [...new Set(leads.map((lead) => String(lead.sheetId || "")).filter(Boolean))];
  const sheets = sheetIds.length
    ? await LeadSheet.find({ _id: { $in: sheetIds } }).select("name").lean()
    : [];
  return new Map(sheets.map((sheet) => [String(sheet._id), String(sheet.name || "")]));
}

function leadPlace(lead: LeadRow) {
  return [lead.locality, lead.city]
    .map((value) => String(value || "").trim())
    .filter(Boolean)
    .join(", ");
}

function leadCallFields(lead: LeadRow, sheetName: string) {
  const source = String(lead.source || "").trim();
  const company = String(lead.company || "").trim();
  return {
    candidateName: String(lead.name || "").trim(),
    phone: String(lead.phone || ""),
    jobTitle: source || "Sheet lead",
    companyName: company || sheetName || source,
    source,
  };
}

async function activityCalls(
  user: AuthRequest["user"],
  from?: Date | null,
  to?: Date | null,
) {
  await ensureRecruitCallIndexes();
  const leads = await scopedLeads(user);
  const leadById = new Map(leads.map((lead) => [String(lead._id), lead]));
  const sheetNameById = await sheetNamesFor(leads);
  const leadIds = leads.map((lead) => lead._id);
  const ranged = Boolean(from && to);
  const recruiterId = user?._id;

  const logFilter: Record<string, unknown> = {
    $or: [
      ...(recruiterId ? [{ recruiterId }] : []),
      ...(leadIds.length ? [{ leadId: { $in: leadIds } }] : []),
    ],
    ...(ranged ? { startedAt: { $gte: from, $lt: to } } : {}),
  };
  if (!Array.isArray(logFilter.$or) || logFilter.$or.length === 0) {
    logFilter.$or = [{ _id: { $exists: false } }];
  }

  const logs = await RecruitCallLog.find(logFilter).sort({ startedAt: 1 }).lean();
  const calls: ActivityCall[] = [];
  const loggedLeadIds = new Set<string>();
  for (const log of logs) {
    const lead = log.leadId ? leadById.get(String(log.leadId)) : undefined;
    const sheetName = lead ? sheetNameById.get(String(lead.sheetId || "")) || "" : "";
    const fallback = lead ? leadCallFields(lead, sheetName) : null;
    const candidateName = String(log.candidateName || fallback?.candidateName || "").trim();
    if (!candidateName) continue;
    if (log.leadId) loggedLeadIds.add(String(log.leadId));
    calls.push({
      id: String(log._id),
      recruiterId: String(log.recruiterId || recruiterId || ""),
      clientCallId: String(log.clientCallId || ""),
      queueItemId: log.leadId ? String(log.leadId) : null,
      leadId: log.leadId ? String(log.leadId) : null,
      candidateName,
      phone: String(log.phone || fallback?.phone || ""),
      jobTitle: String(log.jobTitle || fallback?.jobTitle || ""),
      companyName: String(log.companyName || fallback?.companyName || ""),
      source: String(log.source || fallback?.source || ""),
      startedAt: new Date(log.startedAt),
      endedAt: new Date(log.endedAt || log.startedAt),
      connectedAt: log.connectedAt ? new Date(log.connectedAt) : null,
      lineOutcome: lineOutcomeOf(log.lineOutcome, String(log.disposition || "")),
      disposition: String(log.disposition || ""),
      note: String(log.note || ""),
      dialedNumber: String(log.dialedNumber || log.phone || ""),
      incoming: log.incoming === true,
    });
  }

  const queueCalls = leadIds.length
    ? await RecruitCall.find({
        leadId: { $in: leadIds },
        attemptCount: { $gt: 0 },
        ...(ranged ? { updatedAt: { $gte: from, $lt: to } } : {}),
      }).lean()
    : [];
  for (const queueCall of queueCalls) {
    const leadId = String(queueCall.leadId || "");
    if (!leadId || loggedLeadIds.has(leadId)) continue;
    const lead = leadById.get(leadId);
    if (!lead) continue;
    const fields = leadCallFields(lead, sheetNameById.get(String(lead.sheetId || "")) || "");
    if (!fields.candidateName) continue;
    const startedAt = new Date(queueCall.updatedAt || queueCall.createdAt || Date.now());
    const disposition = String(queueCall.disposition || "");
    calls.push({
      id: String(queueCall._id),
      recruiterId: String(recruiterId || ""),
      clientCallId: `legacy:${leadId}`,
      queueItemId: leadId,
      leadId,
      ...fields,
      startedAt,
      endedAt: startedAt,
      connectedAt: null,
      lineOutcome: lineOutcomeOf("", disposition),
      disposition,
      note: String(queueCall.note || ""),
      dialedNumber: fields.phone,
      incoming: false,
    });
  }

  calls.sort((a, b) => a.startedAt.getTime() - b.startedAt.getTime());
  return calls;
}

async function rememberCallLog(input: {
  recruiterId: mongoose.Types.ObjectId;
  clientCallId: string;
  leadId?: mongoose.Types.ObjectId | null;
  candidateName: string;
  phone: string;
  jobTitle?: string;
  companyName?: string;
  source?: string;
  startedAt: Date;
  endedAt: Date;
  connectedAt?: Date | null;
  lineOutcome: string;
  disposition?: string;
  note?: string;
  dialedNumber?: string;
  incoming?: boolean;
  callId?: string;
}) {
  const payload = {
    recruiterId: input.recruiterId,
    clientCallId: input.clientCallId,
    leadId: input.leadId || undefined,
    candidateName: input.candidateName,
    phone: input.phone,
    jobTitle: input.jobTitle || "",
    companyName: input.companyName || "",
    source: input.source || "",
    startedAt: input.startedAt,
    endedAt: input.endedAt,
    connectedAt: input.connectedAt || undefined,
    lineOutcome: lineOutcomeOf(input.lineOutcome, input.disposition || ""),
    disposition: input.disposition || "",
    note: input.note || "",
    dialedNumber: input.dialedNumber || input.phone,
    incoming: input.incoming === true,
  };
  if (input.callId && mongoose.isValidObjectId(input.callId)) {
    const updated = await RecruitCallLog.findOneAndUpdate(
      { _id: input.callId, recruiterId: input.recruiterId },
      { $set: payload },
      { new: true },
    );
    if (updated) return updated;
  }
  return RecruitCallLog.findOneAndUpdate(
    { recruiterId: input.recruiterId, clientCallId: input.clientCallId },
    { $set: payload },
    { upsert: true, new: true },
  );
}

recruitQueueRouter.get("/stats", async (req: AuthRequest, res, next) => {
  try {
    const period = parsePeriod(req.query);
    if (!period) {
      res.status(400).json({ message: "A valid period is required." });
      return;
    }
    const calls = await activityCalls(req.user, period.from, period.to);
    res.json({ status: "success", data: summarizeCalls(calls) });
  } catch (err) {
    next(err);
  }
});

recruitQueueRouter.get("/calls", async (req: AuthRequest, res, next) => {
  try {
    const from = parseWhen(req.query.from);
    const to = parseWhen(req.query.to);
    const ranged = Boolean(from && to && to.getTime() > from.getTime());
    const paged = req.query.page !== undefined && String(req.query.page) !== "";
    const page = paged ? Math.max(1, Number(req.query.page) || 1) : 1;
    const limit = paged ? Math.min(50, Math.max(1, Number(req.query.limit) || 20)) : 20;
    const search = String(req.query.q || "").trim().toLowerCase();
    const digits = search.replace(/\D/g, "");
    const tab = String(req.query.tab || "all");
    const all = (await activityCalls(req.user, ranged ? from : null, ranged ? to : null))
      .slice()
      .reverse();
    const matchesSearch = (call: ActivityCall) => {
      if (!search) return true;
      const haystack = [call.candidateName, call.jobTitle, call.companyName, call.disposition, call.note, call.phone]
        .join(" ")
        .toLowerCase();
      return haystack.includes(search) || (digits.length > 0 && call.phone.includes(digits));
    };
    const searched = all.filter(matchesSearch);
    const incoming = searched.filter((call) => call.incoming);
    const outgoing = searched.filter((call) => !call.incoming);
    const missed = searched.filter((call) => call.lineOutcome === "noAnswer");
    const shown =
      tab === "incoming" ? incoming : tab === "outgoing" ? outgoing : tab === "missed" ? missed : searched;
    const start = (page - 1) * limit;
    const items = shown.slice(start, start + limit).map(toCallItem);
    res.json({
      status: "success",
      data: {
        items,
        page,
        limit,
        total: shown.length,
        hasMore: start + items.length < shown.length,
        counts: {
          all: searched.length,
          incoming: incoming.length,
          outgoing: outgoing.length,
          missed: missed.length,
        },
      },
    });
  } catch (err) {
    next(err);
  }
});

recruitQueueRouter.post("/calls", async (req: AuthRequest, res, next) => {
  try {
    if (!req.user?._id) {
      res.status(401).json({ error: "Authentication required." });
      return;
    }
    const candidateName = String(req.body?.candidateName || "").trim();
    const phone = String(req.body?.phone || req.body?.dialedNumber || "").trim();
    const startedAt = parseWhen(req.body?.startedAt);
    const endedAt = parseWhen(req.body?.endedAt) || startedAt;
    if (!candidateName || !phone || !startedAt || !endedAt) {
      res.status(400).json({ message: "Call details are incomplete." });
      return;
    }
    const digits = phone.replace(/\D/g, "").slice(-10);
    const scope = managerScope(req.user);
    const lead = digits
      ? ((await SheetLead.findOne({
          $and: [{ phone: digits }, ...(scope ? [scope] : [])],
        }).lean()) as LeadRow | null)
      : null;
    const sheetName = lead ? await sheetNameFor(lead) : "";
    const fields = lead ? leadCallFields(lead, sheetName) : null;
    const clientCallId = String(req.body?.clientCallId || "").trim() || `call:${Date.now()}`;
    const saved = await rememberCallLog({
      recruiterId: req.user._id,
      clientCallId,
      leadId: lead?._id || null,
      candidateName: candidateName || fields?.candidateName || "Unknown number",
      phone: phone || fields?.phone || "",
      jobTitle: String(req.body?.jobTitle || fields?.jobTitle || ""),
      companyName: String(req.body?.companyName || fields?.companyName || ""),
      source: String(req.body?.source || fields?.source || ""),
      startedAt,
      endedAt,
      connectedAt: parseWhen(req.body?.connectedAt),
      lineOutcome: String(req.body?.lineOutcome || ""),
      disposition: String(req.body?.disposition || ""),
      note: String(req.body?.note || ""),
      dialedNumber: String(req.body?.dialedNumber || phone),
      incoming: req.body?.incoming === true,
    });
    res.json({ status: "success", data: { id: String(saved?._id || "") } });
  } catch (err) {
    next(err);
  }
});

recruitQueueRouter.post("/calls/:id/status", async (req: AuthRequest, res, next) => {
  try {
    const id = String(req.params.id || "");
    const disposition = String(req.body?.disposition || "").trim();
    if (!disposition) {
      res.status(400).json({ message: "Choose a call outcome." });
      return;
    }
    const note = String(req.body?.note || "").trim();
    const companyName = String(req.body?.companyName || "").trim();
    const source = String(req.body?.source || "").trim();
    if (mongoose.isValidObjectId(id)) {
      const log = await RecruitCallLog.findOne({
        _id: id,
        $or: [
          { recruiterId: req.user?._id },
          ...(req.user?.role === "admin" ? [{}] : []),
        ],
      });
      if (log) {
        log.disposition = disposition;
        if (note) log.note = note;
        if (companyName) log.companyName = companyName;
        if (source) log.source = source;
        await log.save();
        if (log.leadId) {
          await RecruitCall.updateOne(
            { leadId: log.leadId },
            {
              $set: {
                disposition,
                ...(note ? { note } : {}),
                status: statusForDisposition(disposition),
              },
            },
          );
        }
        res.json({ status: "success" });
        return;
      }
      const queueCall = (await RecruitCall.findById(id).lean()) as
        | { _id: mongoose.Types.ObjectId; leadId?: mongoose.Types.ObjectId }
        | null;
      if (queueCall?.leadId) {
        const lead = await scopedLead(req, String(queueCall.leadId));
        if (lead) {
          await RecruitCall.updateOne(
            { _id: queueCall._id },
            {
              $set: {
                disposition,
                ...(note ? { note } : {}),
                status: statusForDisposition(disposition),
              },
            },
          );
          res.json({ status: "success" });
          return;
        }
      }
    }
    res.status(404).json({ message: "Call not found." });
  } catch (err) {
    next(err);
  }
});

async function scopedLead(req: AuthRequest, id: string) {
  if (!mongoose.isValidObjectId(id)) return null;
  const scope = managerScope(req.user);
  return (await SheetLead.findOne({
    $and: [{ _id: id }, ...(scope ? [scope] : [])],
  }).lean()) as LeadRow | null;
}

async function sheetNameFor(lead: LeadRow) {
  if (!lead.sheetId) return "";
  const sheet = await LeadSheet.findById(lead.sheetId).select("name").lean();
  return String(sheet?.name || "");
}

function callbackItem(
  lead: LeadRow,
  call: {
    nextAttemptAt?: Date;
    updatedAt?: Date;
    callbackReason?: string;
    note?: string;
    disposition?: string;
    callbackCleared?: boolean;
    status?: string;
  },
  sheetName: string,
  assigneeId: string,
) {
  const due = call.nextAttemptAt || call.updatedAt || new Date();
  const source = String(lead.source || "").trim();
  return {
    id: String(lead._id),
    assignedToUserId: assigneeId,
    assigneeName: "",
    candidateName: String(lead.name || "").trim(),
    phone: String(lead.phone || ""),
    jobTitle: source || "Sheet lead",
    companyName: String(lead.company || "").trim() || sheetName || source,
    dueAt: new Date(due).toISOString(),
    reason: String(call.callbackReason || call.note || "Callback").trim() || "Callback",
    status: call.status === "completed" ? "completed" : "open",
    lastDisposition: call.disposition || "callbackRequested",
    overdueIndicatorCleared: call.callbackCleared === true,
    history: [],
  };
}

recruitQueueRouter.get("/callbacks", async (req: AuthRequest, res, next) => {
  try {
    const scope = managerScope(req.user);
    const leads = (await SheetLead.find(scope || {}).lean()) as LeadRow[];
    const leadById = new Map(leads.map((lead) => [String(lead._id), lead]));
    const calls = await RecruitCall.find({
      leadId: { $in: leads.map((lead) => lead._id) },
      status: "callbackScheduled",
    }).lean();
    const sheetIds = [
      ...new Set(leads.map((lead) => String(lead.sheetId || "")).filter(Boolean)),
    ];
    const sheets = sheetIds.length
      ? await LeadSheet.find({ _id: { $in: sheetIds } }).select("name").lean()
      : [];
    const sheetNameById = new Map(sheets.map((sheet) => [String(sheet._id), String(sheet.name || "")]));
    const items = calls
      .map((call) => {
        const lead = leadById.get(String(call.leadId || ""));
        if (!lead) return null;
        return callbackItem(
          lead,
          call,
          sheetNameById.get(String(lead.sheetId || "")) || "",
          String(req.user?._id || ""),
        );
      })
      .filter((item): item is NonNullable<typeof item> => Boolean(item?.candidateName));
    res.json({ data: { items } });
  } catch (err) {
    next(err);
  }
});

recruitQueueRouter.get("/jobs/assigned", (_req, res) => {
  res.json({ data: { jobs: [] } });
});

recruitQueueRouter.get("/team", (_req, res) => {
  res.json({ data: { people: [] } });
});

recruitQueueRouter.get("/work/team", (_req, res) => {
  res.json({ data: { items: [] } });
});

recruitQueueRouter.get("/work", (_req, res) => {
  res.json(emptyShifts);
});

for (const action of ["start", "end", "heartbeat", "pause", "break", "resume", "activity", "phase"]) {
  recruitQueueRouter.post(`/work/${action}`, (_req, res) => {
    res.json(emptyShifts);
  });
}

recruitQueueRouter.get("/", async (req: AuthRequest, res, next) => {
  try {
    const search = String(req.query.search || "").trim();
    const clauses: Record<string, unknown>[] = [];
    const scope = managerScope(req.user);
    if (scope) clauses.push(scope);
    if (search) {
      const pattern = new RegExp(search.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"), "i");
      clauses.push({
        $or: [
          { name: pattern },
          { phone: pattern },
          { city: pattern },
          { locality: pattern },
          { company: pattern },
          { source: pattern },
          { managerEmail: pattern },
        ],
      });
    }
    const filter = clauses.length ? { $and: clauses } : {};

    await ensureRecruitCallIndexes();
    const leads = (await SheetLead.find(filter).sort({ createdAt: -1 }).lean()) as LeadRow[];
    const sheetIds = [
      ...new Set(leads.map((lead) => String(lead.sheetId || "")).filter(Boolean)),
    ];
    const sheets = sheetIds.length
      ? await LeadSheet.find({ _id: { $in: sheetIds } }).select("name").lean()
      : [];
    const sheetNameById = new Map(sheets.map((sheet) => [String(sheet._id), String(sheet.name || "")]));
    const leadIds = leads.map((lead) => lead._id);
    const calls = await RecruitCall.find({
      $or: [
        { queueKey: { $in: leads.map((lead) => queueKeyFor(lead)) } },
        { leadId: { $in: leadIds } },
      ],
    }).lean();
    const callByQueueKey = new Map<string, (typeof calls)[number]>();
    const callByLeadId = new Map<string, (typeof calls)[number]>();
    for (const call of calls) {
      if (call.queueKey) callByQueueKey.set(String(call.queueKey), call);
      if (call.leadId) callByLeadId.set(String(call.leadId), call);
    }
    const metric = String(req.query.metric || "pending");

    const items = leads
      .map((lead) => {
        const queueKey = queueKeyFor(lead);
        const call = callByQueueKey.get(queueKey) || callByLeadId.get(String(lead._id));
        const source = String(lead.source || "").trim();
        const sheetName = sheetNameById.get(String(lead.sheetId || "")) || "";
        const appliedAt = lead.createdAt
          ? new Date(lead.createdAt).toISOString()
          : new Date().toISOString();
        const updatedAt = call?.updatedAt
          ? new Date(call.updatedAt).toISOString()
          : lead.updatedAt
            ? new Date(lead.updatedAt).toISOString()
            : appliedAt;
        return {
          id: String(lead._id),
          candidateName: String(lead.name || "").trim(),
          phone: String(lead.phone || ""),
          city: leadPlace(lead),
          candidateTitle: source,
          jobTitle: source || "Sheet lead",
          companyName: String(lead.company || "").trim() || sheetName || source,
          category: "newApplications",
          status: call?.status || "waiting",
          lastDisposition: call?.disposition || null,
          note: call?.note || null,
          appliedAt,
          updatedAt,
          nextAttemptAt: call?.nextAttemptAt ? new Date(call.nextAttemptAt).toISOString() : null,
          priority: 3,
          attemptCount: call?.attemptCount || 0,
          sourceType: "sheet",
        };
      })
      .filter((item) => item.candidateName.trim().length > 0);

    const pending = items.filter((item) => OPEN_STATUSES.has(item.status));
    const completed = items.filter((item) => item.status === "completed");
    const callbacks = items.filter((item) => item.status === "callbackScheduled");
    const shown =
      metric === "completed"
        ? completed
        : metric === "callbacks"
          ? callbacks
          : pending;

    res.json({
      data: {
        summary: {
          pending: pending.length,
          completedToday: completed.length,
          callbacksDue: callbacks.length,
          priorityLeads: 0,
          categoryCounts: [{ category: "newApplications", count: pending.length }],
        },
        items: shown,
        page: 1,
        total: shown.length,
        hasMore: false,
      },
    });
  } catch (err) {
    next(err);
  }
});

recruitQueueRouter.post("/:id/outcome", async (req: AuthRequest, res, next) => {
  try {
    if (!mongoose.isValidObjectId(req.params.id)) {
      res.status(404).json({ message: "This lead was not found." });
      return;
    }
    await ensureRecruitCallIndexes();
    const scope = managerScope(req.user);
    const lead = (await SheetLead.findOne({
      $and: [{ _id: req.params.id }, ...(scope ? [scope] : [])],
    }).lean()) as LeadRow | null;
    if (!lead) {
      res.status(404).json({ message: "This lead was not found." });
      return;
    }
    const disposition = String(req.body?.disposition || "").trim();
    const note = String(req.body?.note || "").trim();
    const nextAttemptAt = parseWhen(req.body?.nextAttemptAt);
    const revise = req.body?.revise === true;
    const status = statusForDisposition(disposition);
    const queueKey = queueKeyFor(lead);
    await RecruitCall.findOneAndUpdate(
      {
        $or: [{ queueKey }, { leadId: lead._id }],
      },
      {
        $set: {
          queueKey,
          leadId: lead._id,
          status,
          disposition,
          note,
          callbackReason: status === "callbackScheduled" ? note || "Callback" : "",
          callbackCleared: false,
          ...(nextAttemptAt ? { nextAttemptAt } : {}),
        },
        ...(revise ? {} : { $inc: { attemptCount: 1 } }),
        ...(nextAttemptAt ? {} : { $unset: { nextAttemptAt: 1 } }),
      },
      { upsert: true },
    );
    if (req.user?._id) {
      const startedAt = parseWhen(req.body?.startedAt) || new Date();
      const endedAt = parseWhen(req.body?.endedAt) || startedAt;
      const sheetName = await sheetNameFor(lead);
      const fields = leadCallFields(lead, sheetName);
      const clientCallId =
        String(req.body?.clientCallId || req.body?.callId || "").trim() ||
        `outcome:${String(lead._id)}:${startedAt.toISOString()}`;
      await rememberCallLog({
        recruiterId: req.user._id,
        clientCallId,
        leadId: lead._id,
        candidateName: fields.candidateName,
        phone: String(req.body?.dialedNumber || fields.phone),
        jobTitle: fields.jobTitle,
        companyName: fields.companyName,
        source: fields.source,
        startedAt,
        endedAt,
        connectedAt: parseWhen(req.body?.connectedAt),
        lineOutcome: String(req.body?.lineOutcome || ""),
        disposition,
        note,
        dialedNumber: String(req.body?.dialedNumber || fields.phone),
        incoming: req.body?.incoming === true,
        callId: String(req.body?.callId || ""),
      });
    }
    res.json({ status: "success" });
  } catch (err) {
    next(err);
  }
});

async function saveCallback(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
  leadId: string,
) {
  try {
    await ensureRecruitCallIndexes();
    const lead = await scopedLead(req, leadId);
    if (!lead) {
      res.status(404).json({ message: "This lead was not found." });
      return;
    }
    const dueAt = parseWhen(req.body?.dueAt);
    if (!dueAt) {
      res.status(400).json({ message: "Choose a callback time." });
      return;
    }
    const reason = String(req.body?.reason || req.body?.note || "Callback").trim() || "Callback";
    const queueKey = queueKeyFor(lead);
    await RecruitCall.findOneAndUpdate(
      { $or: [{ queueKey }, { leadId: lead._id }] },
      {
        $set: {
          queueKey,
          leadId: lead._id,
          status: "callbackScheduled",
          disposition: "callbackRequested",
          nextAttemptAt: dueAt,
          callbackReason: reason,
          callbackCleared: false,
        },
      },
      { upsert: true },
    );
    const sheetName = await sheetNameFor(lead);
    const call = await RecruitCall.findOne({ leadId: lead._id }).lean();
    res.json({
      status: "success",
      data: {
        item: callbackItem(lead, call || { nextAttemptAt: dueAt, callbackReason: reason }, sheetName, String(req.user?._id || "")),
      },
    });
  } catch (err) {
    next(err);
  }
}

recruitQueueRouter.post("/callbacks", async (req: AuthRequest, res, next) => {
  try {
    const phone = String(req.body?.phone || "").replace(/\D/g, "").slice(-10);
    const scope = managerScope(req.user);
    const lead = phone
      ? ((await SheetLead.findOne({
          $and: [{ phone }, ...(scope ? [scope] : [])],
        }).lean()) as LeadRow | null)
      : null;
    if (!lead) {
      res.status(404).json({ message: "This lead was not found." });
      return;
    }
    await saveCallback(req, res, next, String(lead._id));
  } catch (err) {
    next(err);
  }
});

recruitQueueRouter.post("/callbacks/clear", async (req: AuthRequest, res, next) => {
  try {
    const ids = Array.isArray(req.body?.ids) ? req.body.ids.map((id: unknown) => String(id)) : [];
    const scope = managerScope(req.user);
    const leads = (await SheetLead.find({
      $and: [{ _id: { $in: ids.filter((id) => mongoose.isValidObjectId(id)) } }, ...(scope ? [scope] : [])],
    }).lean()) as LeadRow[];
    if (leads.length) {
      await RecruitCall.updateMany(
        { leadId: { $in: leads.map((lead) => lead._id) } },
        { $set: { callbackCleared: true } },
      );
    }
    res.json({ status: "success" });
  } catch (err) {
    next(err);
  }
});

recruitQueueRouter.post("/:id/callback", (req: AuthRequest, res, next) => {
  void saveCallback(req, res, next, String(req.params.id));
});

recruitQueueRouter.post("/:id/callback/reschedule", (req: AuthRequest, res, next) => {
  void saveCallback(req, res, next, String(req.params.id));
});

recruitQueueRouter.post("/:id/callback/cancel", async (req: AuthRequest, res, next) => {
  try {
    const lead = await scopedLead(req, String(req.params.id));
    if (!lead) {
      res.status(404).json({ message: "This lead was not found." });
      return;
    }
    await RecruitCall.updateOne(
      { leadId: lead._id },
      { $set: { status: "waiting", callbackCleared: true }, $unset: { nextAttemptAt: 1 } },
    );
    res.json({ status: "success" });
  } catch (err) {
    next(err);
  }
});

recruitQueueRouter.use((_req, res) => {
  res.json({ status: "success" });
});
