import mongoose, { Schema } from "mongoose";

/** Short-lived OTP for numbers that do not have a User yet (signup). */
const pendingOtpSchema = new Schema(
  {
    mobile: { type: String, required: true, unique: true, index: true },
    otp: { type: String, required: true },
    otpExpires: { type: Date, required: true },
    role: {
      type: String,
      enum: ["candidate", "employer"],
      default: "candidate",
    },
  },
  { timestamps: true },
);

export const PendingOtp = mongoose.model("PendingOtp", pendingOtpSchema);
