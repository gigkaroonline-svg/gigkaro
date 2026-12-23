import mongoose, { Schema, type InferSchemaType } from "mongoose";

const leadSheetSchema = new Schema(
  {
    name: { type: String, required: true },
    spreadsheetId: { type: String, required: true },
    tab: { type: String, required: true },
    columns: {
      name: { type: String, default: "Name" },
      phone: { type: String, default: "Number" },
      city: { type: String, default: "location" },
      source: { type: String, default: "Source" },
      manager: { type: String, default: "Manager email" },
    },
    active: { type: Boolean, default: true },
    lastError: { type: String, default: "" },
    lastSyncedAt: { type: Date },
    rowsSeen: { type: Number, default: 0 },
    rowsImported: { type: Number, default: 0 },
  },
  { timestamps: true },
);

leadSheetSchema.index({ spreadsheetId: 1, tab: 1 }, { unique: true });

export type LeadSheetDoc = InferSchemaType<typeof leadSheetSchema> & {
  _id: mongoose.Types.ObjectId;
};

export const LeadSheet = mongoose.model("LeadSheet", leadSheetSchema);
