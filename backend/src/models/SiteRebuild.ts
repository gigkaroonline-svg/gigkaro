import mongoose, { Schema } from "mongoose";

/** Shared across backend instances so rebuilds are throttled globally. */
const siteRebuildSchema = new Schema(
  {
    key: { type: String, required: true, unique: true },
    lastTriggeredAt: { type: Date, default: null },
    lastAttemptAt: { type: Date, default: null },
    lastError: { type: String, default: "" },
  },
  { timestamps: true },
);

export const SiteRebuild = mongoose.model("SiteRebuild", siteRebuildSchema);
