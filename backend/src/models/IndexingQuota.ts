import mongoose, { Schema } from "mongoose";

/** One row per Google quota day (resets at midnight Pacific). */
const indexingQuotaSchema = new Schema(
  {
    day: { type: String, required: true, unique: true, index: true },
    used: { type: Number, default: 0 },
    exhaustedAt: { type: Date, default: null },
  },
  { timestamps: true },
);

export const IndexingQuota = mongoose.model("IndexingQuota", indexingQuotaSchema);
