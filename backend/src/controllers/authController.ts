import type { Request, Response, NextFunction } from "express";
import { z } from "zod";
import { env, isAdminIdentifier } from "../config/env.js";
import { isStaffRole } from "../auth/roles.js";
import { User } from "../models/User.js";
import { PendingOtp } from "../models/PendingOtp.js";
import { serializeUser, signToken } from "../middleware/auth.js";
import { verifyPassword } from "../utils/password.js";
import {
  createOtpCode,
  createOtpSender,
  OtpSendError,
} from "../utils/otpSender.js";

const otpSender = createOtpSender();

const roleSchema = z.enum(["candidate", "employer", "admin"]);

const requestOtpSchema = z
  .object({
    mobile: z
      .string()
      .regex(/^[6-9]\d{9}$/)
      .optional(),
    email: z.string().email().optional(),
    role: roleSchema.default("candidate"),
    /** login = existing users only; signup stores OTP pending until verify. */
    intent: z.enum(["login", "signup"]).default("signup"),
  })
  .refine((v) => !!v.mobile || !!v.email, {
    message: "Provide a mobile number or email.",
  });

const checkMobileSchema = z.object({
  mobile: z.string().regex(/^[6-9]\d{9}$/),
});

/** Lookup whether a mobile already has an account (no OTP, no create). */
export async function checkMobile(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  try {
    const parsed = checkMobileSchema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: parsed.error.issues[0]?.message });
      return;
    }
    const { mobile } = parsed.data;
    const user = await User.findOne({ mobile }).select("role");
    if (!user) {
      res.json({ exists: false, canOtpLogin: false });
      return;
    }
    if (isStaffRole(user.role)) {
      res.json({ exists: true, canOtpLogin: false });
      return;
    }
    res.json({ exists: true, canOtpLogin: true });
  } catch (err) {
    next(err);
  }
}

const verifyOtpSchema = z
  .object({
    mobile: z.string().optional(),
    email: z.string().email().optional(),
    otp: z.string().min(4),
    role: roleSchema.default("candidate"),
    /** Required when creating a new account from a pending signup OTP. */
    name: z.string().trim().min(2).max(80).optional(),
    city: z.string().trim().min(2).max(120).optional(),
    pincode: z
      .string()
      .trim()
      .optional()
      .refine((v) => !v || /^[1-9]\d{5}$/.test(v), {
        message: "Enter a valid 6-digit pincode.",
      }),
  })
  .refine((v) => !!v.mobile || !!v.email, {
    message: "Provide a mobile number or email.",
  });

function resolveRole(
  requested: "candidate" | "employer" | "admin",
  mobile?: string,
  email?: string,
  existingRole?: string,
) {
  if (isStaffRole(existingRole)) return existingRole;
  if (requested === "admin") {
    if (!isAdminIdentifier(mobile, email)) {
      return null;
    }
    return "admin" as const;
  }
  return requested;
}

const loginSchema = z.object({
  email: z.string().email(),
  password: z.string().min(1).max(100),
});

export async function loginWithPassword(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  try {
    const parsed = loginSchema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: "Enter your email and password." });
      return;
    }
    const email = parsed.data.email.toLowerCase();
    const user = await User.findOne({ email }).select("+passwordHash");
    if (!user || !isStaffRole(user.role) || !user.passwordHash) {
      res.status(401).json({ error: "Invalid email or password." });
      return;
    }
    const ok = await verifyPassword(parsed.data.password, user.passwordHash);
    if (!ok) {
      res.status(401).json({ error: "Invalid email or password." });
      return;
    }
    const token = signToken(user);
    res.json({ token, user: serializeUser(user) });
  } catch (err) {
    next(err);
  }
}

export async function requestOtp(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  try {
    const parsed = requestOtpSchema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: parsed.error.issues[0]?.message });
      return;
    }
    const { mobile, email, role: requestedRole, intent } = parsed.data;
    if (!mobile) {
      res.status(400).json({
        error: "A mobile number is required to receive OTP via SMS.",
      });
      return;
    }
    const query = { mobile };
    let user = await User.findOne(query);
    if (user && isStaffRole(user.role)) {
      res.status(400).json({
        error: "This account signs in with email and password.",
      });
      return;
    }
    if (requestedRole === "admin") {
      res.status(400).json({
        error: "Staff accounts sign in with email and password.",
      });
      return;
    }
    const role = resolveRole(requestedRole, mobile, email);
    if (!role) {
      res.status(403).json({
        error: "This account is not allowed to sign in as admin.",
      });
      return;
    }
    const otp = createOtpCode();
    const otpExpires = new Date(Date.now() + 2 * 60 * 1000);

    if (!user) {
      if (intent === "login") {
        res.status(404).json({
          error: "No account found for this number. Sign up first.",
        });
        return;
      }
      // Signup for a new number: store OTP only — User is created on verify.
      if (role === "admin") {
        res.status(400).json({
          error: "Staff accounts sign in with email and password.",
        });
        return;
      }
      await PendingOtp.findOneAndUpdate(
        { mobile },
        { mobile, otp, otpExpires, role },
        { upsert: true, new: true },
      );
      try {
        await otpSender.send({ mobile, email, otp, role });
      } catch (sendErr) {
        await PendingOtp.deleteOne({ mobile });
        const detail =
          sendErr instanceof OtpSendError
            ? sendErr.message
            : sendErr instanceof Error
              ? sendErr.message
              : "Unknown SMS error";
        console.error(`[OTP] send failed for ${mobile}:`, detail);
        res.status(502).json({
          error: `Failed to send OTP: ${detail}`,
        });
        return;
      }
      res.json({
        ok: true,
        message: "Enter the 6-digit code to continue.",
      });
      return;
    }

    if (!isStaffRole(user.role)) {
      if (role === "employer") user.role = role;
      else if (role === "candidate" && user.role !== "employer")
        user.role = "candidate";
    }

    user.otp = otp;
    user.otpExpires = otpExpires;
    user.mobile = mobile;
    user.profile.mobile = mobile;
    if (email) {
      user.email = email.toLowerCase();
      user.profile.email = email.toLowerCase();
    }
    await user.save();

    try {
      await otpSender.send({
        mobile,
        email,
        otp,
        role: user.role,
      });
    } catch (sendErr) {
      user.otp = undefined;
      user.otpExpires = undefined;
      await user.save();
      const detail =
        sendErr instanceof OtpSendError
          ? sendErr.message
          : sendErr instanceof Error
            ? sendErr.message
            : "Unknown SMS error";
      console.error(`[OTP] send failed for ${mobile}:`, detail);
      res.status(502).json({
        error: `Failed to send OTP: ${detail}`,
      });
      return;
    }

    res.json({
      ok: true,
      message: "Enter the 6-digit code to continue.",
    });
  } catch (err) {
    next(err);
  }
}

export async function verifyOtp(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  try {
    const parsed = verifyOtpSchema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: parsed.error.issues[0]?.message });
      return;
    }
    const {
      mobile,
      email,
      otp,
      role: requestedRole,
      name,
      city,
      pincode,
    } = parsed.data;
    const query = mobile ? { mobile } : { email: email!.toLowerCase() };
    let user = await User.findOne(query);
    const matchesDefault = !!env.defaultOtp && otp === env.defaultOtp;

    if (!user) {
      if (!mobile) {
        res.status(400).json({ error: "Request an OTP first." });
        return;
      }
      const pending = await PendingOtp.findOne({ mobile });
      if (!pending?.otp || !pending.otpExpires) {
        res.status(400).json({ error: "Request an OTP first." });
        return;
      }
      if (pending.otpExpires.getTime() < Date.now()) {
        await PendingOtp.deleteOne({ mobile });
        res.status(400).json({ error: "OTP expired. Request a new one." });
        return;
      }
      if (otp !== pending.otp && !matchesDefault) {
        res.status(400).json({ error: "Invalid OTP." });
        return;
      }
      if (!name || name.trim().length < 2) {
        res.status(400).json({
          error: "Enter your name to finish signup.",
        });
        return;
      }
      if (!city || city.trim().length < 2) {
        res.status(400).json({
          error: "Enter your location to finish signup.",
        });
        return;
      }
      const role = resolveRole(requestedRole, mobile, email, pending.role);
      if (!role || role === "admin" || isStaffRole(role)) {
        res.status(400).json({
          error: "Staff accounts sign in with email and password.",
        });
        return;
      }
      const pin = pincode?.trim() || "";
      user = await User.create({
        mobile,
        role,
        name: name.trim(),
        profile: {
          mobile,
          name: name.trim(),
          city: city.trim(),
          pincode: pin,
        },
      });
      await PendingOtp.deleteOne({ mobile });
      const token = signToken(user);
      res.json({ token, user: serializeUser(user) });
      return;
    }

    if (!user.otp || !user.otpExpires) {
      res.status(400).json({ error: "Request an OTP first." });
      return;
    }
    if (user.otpExpires.getTime() < Date.now()) {
      res.status(400).json({ error: "OTP expired. Request a new one." });
      return;
    }
    if (otp !== user.otp && !matchesDefault) {
      res.status(400).json({ error: "Invalid OTP." });
      return;
    }

    if (isStaffRole(user.role)) {
      res.status(400).json({
        error: "This account signs in with email and password.",
      });
      return;
    }
    const role = resolveRole(requestedRole, mobile, email, user.role);
    if (!role || role === "admin") {
      res.status(400).json({
        error: "Staff accounts sign in with email and password.",
      });
      return;
    }

    user.otp = undefined;
    user.otpExpires = undefined;
    if (!isStaffRole(user.role)) user.role = role;
    await user.save();

    const token = signToken(user);
    res.json({ token, user: serializeUser(user) });
  } catch (err) {
    next(err);
  }
}

export async function me(req: Request, res: Response) {
  const user = (req as import("../middleware/auth.js").AuthRequest).user!;
  res.json({ user: serializeUser(user) });
}
