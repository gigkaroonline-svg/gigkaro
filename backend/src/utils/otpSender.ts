import { env } from "../config/env.js";

export type OtpSendInput = {
  mobile?: string;
  email?: string;
  otp: string;
  role: string;
};

/**
 * OTP delivery port — mobile app uses POST /auth/request-otp → verify-otp;
 * only this sender changes when the SMS provider changes.
 */
export interface OtpSender {
  send(input: OtpSendInput): Promise<void>;
}

export class OtpSendError extends Error {
  constructor(message: string) {
    super(message);
    this.name = "OtpSendError";
  }
}

const OTP_MESSAGE = (otp: string) =>
  `Your OTP is ${otp}. It is valid for 2 minutes. Please do not share it with anyone. www.earlyjobs.ai`;

/** Gupshup Enterprise SMS (SendMessage). */
export class GupshupOtpSender implements OtpSender {
  async send(input: OtpSendInput): Promise<void> {
    if (!input.mobile) {
      throw new OtpSendError("A mobile number is required to send OTP via SMS.");
    }
    if (!env.smsGupshupUserId || !env.smsGupshupPassword) {
      throw new OtpSendError(
        "SMS is not configured. Set SMS_GUPSHUP_USERID and SMS_GUPSHUP_PASSWORD.",
      );
    }

    const params = new URLSearchParams({
      method: "SendMessage",
      userid: env.smsGupshupUserId,
      password: env.smsGupshupPassword,
      send_to: `91${input.mobile}`,
      msg: OTP_MESSAGE(input.otp),
      msg_type: "TEXT",
      auth_scheme: "plain",
      v: "1.1",
      format: "text",
    });

    let response: Response;
    try {
      response = await fetch(`${env.smsGupshupUrl}?${params.toString()}`, {
        method: "GET",
      });
    } catch (err) {
      const detail = err instanceof Error ? err.message : "network error";
      throw new OtpSendError(`Could not reach Gupshup SMS API (${detail}).`);
    }

    const body = (await response.text()).trim();
    if (!response.ok) {
      throw new OtpSendError(
        `Gupshup HTTP ${response.status}: ${body || "empty response"}`,
      );
    }

    // Success: "success | 91XXXXXXXXXX | <txnId>-<msgId>"
    // Failure: "error | <code> | <message>"
    const lower = body.toLowerCase();
    if (!lower.startsWith("success")) {
      throw new OtpSendError(body || "Gupshup rejected the SMS request.");
    }

    console.log(`[OTP:gupshup] sent to=91${input.mobile} role=${input.role}`);
  }
}

export function createOtpSender(): OtpSender {
  return new GupshupOtpSender();
}

/** Always generate a random 6-digit OTP (no fixed DEV_OTP). */
export function createOtpCode(): string {
  return String(Math.floor(100000 + Math.random() * 900000));
}
