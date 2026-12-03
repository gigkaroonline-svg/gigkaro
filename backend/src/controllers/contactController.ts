import type { Request, Response, NextFunction } from "express";
import { z } from "zod";
import { env } from "../config/env.js";

const emptyToUndefined = (value: unknown) => {
  if (value == null) return undefined;
  if (typeof value === "string" && value.trim() === "") return undefined;
  return value;
};

const contactSchema = z
  .object({
    name: z.string().trim().min(2).max(80),
    email: z.preprocess(
      emptyToUndefined,
      z.string().trim().email().max(120).optional(),
    ),
    phone: z.preprocess(
      emptyToUndefined,
      z.string().trim().min(7).max(20).optional(),
    ),
    message: z.string().trim().min(10).max(4000),
    enquiryType: z.enum(["general", "employer_hiring"]).optional(),
    companyName: z.preprocess(
      emptyToUndefined,
      z.string().trim().max(120).optional(),
    ),
    city: z.preprocess(
      emptyToUndefined,
      z.string().trim().max(80).optional(),
    ),
    pincode: z.preprocess(
      emptyToUndefined,
      z.string().trim().max(80).optional(),
    ),
    roleCategory: z.preprocess(
      emptyToUndefined,
      z.string().trim().max(120).optional(),
    ),
    hiringVolume: z.preprocess(emptyToUndefined, z.union([
      z.string().trim().max(40),
      z.number(),
    ]).optional()),
    joiningDate: z.preprocess(
      emptyToUndefined,
      z.string().trim().max(40).optional(),
    ),
    sourcePage: z.preprocess(
      emptyToUndefined,
      z.string().trim().max(200).optional(),
    ),
  })
  .superRefine((value, ctx) => {
    if (!value.email && !value.phone) {
      ctx.addIssue({
        code: "custom",
        message: "Provide a business email or phone number.",
        path: ["email"],
      });
    }
  });

function buildEmployerMessage(data: z.infer<typeof contactSchema>) {
  const lines = [
    data.message,
    "",
    "--- Employer hiring details ---",
    data.companyName ? `Company: ${data.companyName}` : null,
    data.city ? `City: ${data.city}` : null,
    data.pincode ? `Pincode/area: ${data.pincode}` : null,
    data.roleCategory ? `Role category: ${data.roleCategory}` : null,
    data.hiringVolume != null && String(data.hiringVolume).trim()
      ? `Hiring volume: ${data.hiringVolume}`
      : null,
    data.joiningDate ? `Expected joining date: ${data.joiningDate}` : null,
    data.phone ? `Phone: ${data.phone}` : null,
    data.sourcePage ? `Source page: ${data.sourcePage}` : null,
  ].filter(Boolean);
  return lines.join("\n");
}

export async function submitContact(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  try {
    const parsed = contactSchema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({
        error: "Check your contact details and message, then try again.",
      });
      return;
    }

    const data = parsed.data;
    const name = data.name;
    const email = data.email || "";
    const phone = data.phone || "";
    const isEmployer = data.enquiryType === "employer_hiring";
    const message = isEmployer ? buildEmployerMessage(data) : data.message;
    const replyTo = email || undefined;
    const subject = isEmployer
      ? `GigKaro employer hiring from ${name}${data.companyName ? ` (${data.companyName})` : ""}`
      : `GigKaro contact from ${name}`;

    // FormSubmit expects an email address; phone-only enquiries use a tagged inbox address.
    const formEmail =
      email || `phone-enquiry+${phone.replace(/\D/g, "")}@gigkaro.in`;

    const origin = req.get("origin") || env.corsOrigin;
    const refererPath = isEmployer
      ? data.sourcePage || "/delivery-partner-hiring/"
      : "/contact/";
    const response = await fetch(
      `https://formsubmit.co/ajax/${encodeURIComponent(env.contactTo)}`,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          Origin: origin,
          Referer: `${origin.replace(/\/$/, "")}${refererPath.startsWith("/") ? refererPath : `/${refererPath}`}`,
        },
        body: JSON.stringify({
          name,
          email: formEmail,
          phone: phone || undefined,
          message,
          ...(replyTo ? { _replyto: replyTo } : {}),
          _subject: subject,
          _template: "table",
          _captcha: "false",
        }),
      },
    );

    const payload = (await response.json().catch(() => null)) as {
      success?: string | boolean;
      message?: string;
    } | null;
    const success = payload?.success === true || payload?.success === "true";
    const note = payload?.message || "";
    const pendingActivation = /activat/i.test(note);

    if (!response.ok || (!success && !pendingActivation)) {
      res.status(502).json({
        error: note || "Could not deliver your message.",
      });
      return;
    }

    res.json({
      ok: true,
      to: env.contactTo,
      pendingActivation,
    });
  } catch (err) {
    next(err);
  }
}
