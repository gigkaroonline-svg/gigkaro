import type { Response, NextFunction } from "express";
import { z } from "zod";
import { Application } from "../models/Application.js";
import { Job } from "../models/Job.js";
import { JobNotification } from "../models/JobNotification.js";
import { SavedJob } from "../models/SavedJob.js";
import { User } from "../models/User.js";
import type { AuthRequest } from "../middleware/auth.js";
import { serializeUser } from "../middleware/auth.js";
import { categoryGroupId } from "../data/taxonomy.js";
import { serializeJob } from "../utils/jobs.js";
import { sendApplicationWhatsApp } from "../utils/whatsapp.js";
import { enqueueApplicationCheck } from "../services/partnerCheck.js";

function needsWorkPreferences(category: string) {
  const group = categoryGroupId(String(category || ""));
  return group === "delivery" || group === "logistics";
}

const attributionBody = z
  .object({
    source: z.string().trim().max(120).optional().default(""),
    medium: z.string().trim().max(120).optional().default(""),
    campaign: z.string().trim().max(160).optional().default(""),
    referrer: z.string().trim().max(1000).optional().default(""),
    utmSource: z.string().trim().max(120).optional().default(""),
    utmMedium: z.string().trim().max(120).optional().default(""),
    utmCampaign: z.string().trim().max(160).optional().default(""),
    utmContent: z.string().trim().max(160).optional().default(""),
    utmTerm: z.string().trim().max(160).optional().default(""),
  })
  .optional();

const applicationBody = z.object({
  jobId: z.string().min(1),
  name: z.string().trim().min(2),
  mobile: z.string().regex(/^[6-9]\d{9}$/),
  gender: z.enum(["Male", "Female", "Other"]),
  pincode: z.string().regex(/^[1-9]\d{5}$/),
  bike: z.string().optional().default(""),
  licence: z.string().optional().default(""),
  pan: z.string().optional().default(""),
  attribution: attributionBody,
});

const profileBody = z.object({
  name: z.string().optional(),
  mobile: z.string().optional(),
  email: z.string().email().optional().or(z.literal("")),
  pincode: z.string().optional(),
  city: z.string().optional(),
  radius: z.string().optional(),
  category: z.string().optional(),
  employmentType: z.string().optional(),
  shift: z.string().optional(),
  vehicle: z.string().optional(),
  licence: z.string().optional(),
  bike: z.string().optional(),
  pan: z.string().optional(),
  joining: z.string().optional(),
  dob: z.string().optional(),
  gender: z.string().optional(),
  nearbyAlerts: z.boolean().optional(),
});

function serializeNotification(doc: {
  _id: { toString(): string };
  jobId: unknown;
  jobSlug: string;
  title: string;
  company: string;
  locality?: string;
  city?: string;
  pincode?: string;
  distanceKm?: number;
  type?: string;
  read?: boolean;
  createdAt?: Date;
}) {
  return {
    id: doc._id.toString(),
    jobId: String(doc.jobId),
    jobSlug: doc.jobSlug,
    title: doc.title,
    company: doc.company,
    locality: doc.locality || "",
    city: doc.city || "",
    pincode: doc.pincode || "",
    distanceKm: doc.distanceKm ?? 0,
    type: doc.type || "nearby_job",
    read: Boolean(doc.read),
    createdAt: doc.createdAt?.toISOString?.() ?? new Date().toISOString(),
  };
}

function serializeApplication(
  app: {
    _id: { toString(): string };
    jobId: unknown;
    name: string;
    mobile: string;
    gender?: string;
    pincode: string;
    bike: string;
    licence: string;
    pan?: string;
    joining: string;
    status: string;
    createdAt?: Date;
  },
  job?: ReturnType<typeof serializeJob> | null,
) {
  const jobId =
    typeof app.jobId === "object" &&
    app.jobId &&
    "_id" in (app.jobId as object)
      ? (app.jobId as { _id: { toString(): string } })._id.toString()
      : String(app.jobId);
  return {
    id: app._id.toString(),
    jobId,
    name: app.name,
    mobile: app.mobile,
    gender: app.gender || "",
    pincode: app.pincode,
    bike: app.bike,
    licence: app.licence,
    pan: app.pan || "",
    joining: app.joining,
    status: app.status,
    createdAt: app.createdAt?.toISOString?.() ?? new Date().toISOString(),
    job: job ?? undefined,
  };
}

export async function listApplications(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    const apps = await Application.find({ userId: req.userId })
      .sort({ createdAt: -1 })
      .populate("jobId");
    res.json({
      applications: apps.map((a) => {
        const populated = a.jobId as unknown as
          | (Parameters<typeof serializeJob>[0] & { status?: string })
          | null;
        const job =
          populated && typeof populated === "object" && "slug" in populated
            ? serializeJob(populated)
            : null;
        return serializeApplication(a, job);
      }),
    });
  } catch (err) {
    next(err);
  }
}

export async function createApplication(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    const parsed = applicationBody.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: parsed.error.issues[0]?.message });
      return;
    }
    const job = await Job.findById(parsed.data.jobId);
    if (!job || job.status !== "Active") {
      res.status(404).json({ error: "Job not available." });
      return;
    }

    const requireWorkPrefs = needsWorkPreferences(String(job.category || ""));
    if (
      requireWorkPrefs &&
      (!parsed.data.bike?.trim() ||
        !parsed.data.licence?.trim()
        // || !parsed.data.pan?.trim()  // PAN question disabled
      )
    ) {
      res.status(400).json({
        error: "Choose answers for bike and licence.",
      });
      return;
    }

    const existing = await Application.findOne({
      $or: [
        ...(req.userId
          ? [{ userId: req.userId, jobId: job._id }]
          : []),
        { mobile: parsed.data.mobile, jobId: job._id },
      ],
    });
    if (existing) {
      res.status(409).json({
        error: "You already applied to this job.",
        application: serializeApplication(existing, serializeJob(job)),
      });
      return;
    }

    try {
      // Authenticated apply: keep name / mobile / pincode from the user profile.
      // Only bike / licence / pan may change from the apply form.
      let name = parsed.data.name;
      let mobile = parsed.data.mobile;
      let pincode = parsed.data.pincode;
      if (req.userId) {
        const user = await User.findById(req.userId);
        if (user) {
          const profileName = user.profile?.name?.trim() || "";
          const profileMobile = user.profile?.mobile?.trim() || "";
          const profilePincode = user.profile?.pincode?.trim() || "";
          name = user.name?.trim() || profileName || name;
          mobile = user.mobile?.trim() || profileMobile || mobile;
          pincode = profilePincode || pincode;
        }
      }

      const attr = parsed.data.attribution || {};
      const bike = requireWorkPrefs ? parsed.data.bike : "";
      const licence = requireWorkPrefs ? parsed.data.licence : "";
      const pan = requireWorkPrefs ? parsed.data.pan : "";
      const app = await Application.create({
        name,
        mobile,
        gender: parsed.data.gender,
        pincode,
        bike,
        licence,
        pan,
        joining: "",
        ...(req.userId ? { userId: req.userId } : {}),
        jobId: job._id,
        status: "Applied",
        attribution: {
          source: attr.source || attr.utmSource || "",
          medium: attr.medium || attr.utmMedium || "",
          campaign: attr.campaign || attr.utmCampaign || "",
          referrer: attr.referrer || "",
          utmSource: attr.utmSource || "",
          utmMedium: attr.utmMedium || "",
          utmCampaign: attr.utmCampaign || "",
          utmContent: attr.utmContent || "",
          utmTerm: attr.utmTerm || "",
        },
      });

      if (req.userId && requireWorkPrefs) {
        await User.findByIdAndUpdate(req.userId, {
          $set: {
            "profile.bike": bike,
            "profile.licence": licence,
            "profile.pan": pan,
          },
        });
      }

      void sendApplicationWhatsApp({
        jobTitle: job.title,
        locality: job.locality || job.city,
        candidateName: name,
        candidateMobile: mobile,
      });
      void enqueueApplicationCheck(app, job).catch((err) => {
        console.error(
          "Could not queue partner check",
          err instanceof Error ? err.message : err,
        );
      });
      void import("../services/outputSheets.js")
        .then(({ pushApplicationToOutputSheets }) =>
          pushApplicationToOutputSheets(app._id.toString()),
        )
        .catch((err) => {
          console.error(
            "Could not push application to output sheets",
            err instanceof Error ? err.message : err,
          );
        });

      res.status(201).json({
        application: serializeApplication(app, serializeJob(job)),
      });
    } catch (err) {
      const code =
        err && typeof err === "object" && "code" in err
          ? (err as { code?: number }).code
          : undefined;
      if (code === 11000) {
        const existing = await Application.findOne({
          $or: [
            ...(req.userId
              ? [{ userId: req.userId, jobId: job._id }]
              : []),
            { mobile: parsed.data.mobile, jobId: job._id },
          ],
        });
        res.status(409).json({
          error: "You already applied to this job.",
          ...(existing
            ? {
                application: serializeApplication(
                  existing,
                  serializeJob(job),
                ),
              }
            : {}),
        });
        return;
      }
      throw err;
    }
  } catch (err) {
    next(err);
  }
}

export async function getApplication(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    const app = await Application.findOne({
      _id: req.params.id,
      userId: req.userId,
    }).populate("jobId");
    if (!app) {
      res.status(404).json({ error: "Application not found." });
      return;
    }
    const populated = app.jobId as unknown as
      | Parameters<typeof serializeJob>[0]
      | null;
    const job =
      populated && typeof populated === "object" && "slug" in populated
        ? serializeJob(populated)
        : null;
    res.json({ application: serializeApplication(app, job) });
  } catch (err) {
    next(err);
  }
}

export async function listSaved(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    const rows = await SavedJob.find({ userId: req.userId })
      .sort({ createdAt: -1 })
      .populate("jobId")
      .lean();
    const jobs = rows
      .map((r) => r.jobId as unknown)
      .filter((j): j is Parameters<typeof serializeJob>[0] => {
        return !!j && typeof j === "object" && j !== null && "slug" in j;
      })
      .map((j) => serializeJob(j));
    res.json({
      saved: rows.map((r) => {
        const j = r.jobId;
        const jobId =
          j && typeof j === "object" && "_id" in j
            ? String((j as { _id: unknown })._id)
            : String(j);
        return {
          id: String(r._id),
          jobId,
        };
      }),
      jobs,
    });
  } catch (err) {
    next(err);
  }
}

export async function saveJob(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    const job = await Job.findById(req.params.jobId);
    if (!job) {
      res.status(404).json({ error: "Job not found." });
      return;
    }
    await SavedJob.findOneAndUpdate(
      { userId: req.userId, jobId: job._id },
      { userId: req.userId, jobId: job._id },
      { upsert: true, new: true },
    );
    res.json({ ok: true, jobId: job._id.toString() });
  } catch (err) {
    next(err);
  }
}

export async function unsaveJob(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    await SavedJob.deleteOne({
      userId: req.userId,
      jobId: req.params.jobId,
    });
    res.json({ ok: true });
  } catch (err) {
    next(err);
  }
}

export async function getProfile(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    res.json({ user: serializeUser(req.user!) });
  } catch (err) {
    next(err);
  }
}

export async function updateProfile(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    const parsed = profileBody.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: parsed.error.issues[0]?.message });
      return;
    }
    const user = await User.findById(req.userId);
    if (!user) {
      res.status(404).json({ error: "User not found." });
      return;
    }
    const data = parsed.data;
    if (data.name !== undefined) {
      user.name = data.name;
      user.profile.name = data.name;
    }
    if (data.mobile !== undefined) {
      user.mobile = data.mobile;
      user.profile.mobile = data.mobile;
    }
    if (data.email !== undefined) {
      user.email = data.email || undefined;
      user.profile.email = data.email;
    }
    const profileKeys = [
      "pincode",
      "city",
      "radius",
      "category",
      "employmentType",
      "shift",
      "vehicle",
      "licence",
      "bike",
      "pan",
      "joining",
      "dob",
      "gender",
    ] as const;
    for (const key of profileKeys) {
      if (data[key] !== undefined) {
        (user.profile as unknown as Record<string, string>)[key] =
          data[key] as string;
      }
    }
    if (data.nearbyAlerts !== undefined) {
      user.profile.nearbyAlerts = data.nearbyAlerts;
    }
    await user.save();
    res.json({ user: serializeUser(user) });
  } catch (err) {
    next(err);
  }
}

export async function listNotifications(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    const limit = Math.min(
      50,
      Math.max(1, Number(req.query.limit || 30) || 30),
    );
    const [rows, unread] = await Promise.all([
      JobNotification.find({ userId: req.userId })
        .sort({ createdAt: -1 })
        .limit(limit),
      JobNotification.countDocuments({ userId: req.userId, read: false }),
    ]);
    res.json({
      notifications: rows.map(serializeNotification),
      unread,
    });
  } catch (err) {
    next(err);
  }
}

export async function markNotificationRead(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    const note = await JobNotification.findOneAndUpdate(
      { _id: req.params.id, userId: req.userId },
      { read: true },
      { new: true },
    );
    if (!note) {
      res.status(404).json({ error: "Notification not found." });
      return;
    }
    res.json({ notification: serializeNotification(note) });
  } catch (err) {
    next(err);
  }
}

export async function markAllNotificationsRead(
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) {
  try {
    await JobNotification.updateMany(
      { userId: req.userId, read: false },
      { read: true },
    );
    res.json({ ok: true });
  } catch (err) {
    next(err);
  }
}
