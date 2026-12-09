import mongoose, { Schema, type InferSchemaType } from "mongoose";

const yesNoFilter = {
  type: String,
  enum: ["", "Yes", "No"],
  default: "",
};

const outputSheetSchema = new Schema(
  {
    name: { type: String, required: true },
    spreadsheetId: { type: String, required: true },
    tab: { type: String, required: true },
    /** Empty string = any. Yes/No filters which GigKaro applications are pushed. */
    filters: {
      bike: yesNoFilter,
      licence: yesNoFilter,
      pan: yesNoFilter,
    },
    active: { type: Boolean, default: true },
    lastError: { type: String, default: "" },
    lastPushedAt: { type: Date },
    rowsPushed: { type: Number, default: 0 },
    exportedIds: { type: [String], default: [] },
  },
  { timestamps: true },
);

outputSheetSchema.index({ spreadsheetId: 1, tab: 1 }, { unique: true });

export type OutputSheetDoc = InferSchemaType<typeof outputSheetSchema> & {
  _id: mongoose.Types.ObjectId;
};

export const OutputSheet = mongoose.model("OutputSheet", outputSheetSchema);
