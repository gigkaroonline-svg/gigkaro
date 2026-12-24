import mongoose, { Schema, type InferSchemaType } from "mongoose";

const sheetLeadSchema = new Schema(
  {
    sheetId: { type: Schema.Types.ObjectId, ref: "LeadSheet", index: true },
    sourceRef: { type: String, required: true },
    rowNumber: { type: Number, required: true },
    name: { type: String, default: "" },
    phone: { type: String, required: true, index: true },
    city: { type: String, default: "" },
    locality: { type: String, default: "" },
    company: { type: String, default: "" },
    source: { type: String, default: "" },
    managerEmail: { type: String, default: "" },
    managerKey: { type: String, default: "", index: true },
  },
  { timestamps: true },
);

sheetLeadSchema.index({ sheetId: 1, sourceRef: 1 }, { unique: true });

export type SheetLeadDoc = InferSchemaType<typeof sheetLeadSchema> & {
  _id: mongoose.Types.ObjectId;
};

export const SheetLead = mongoose.model("SheetLead", sheetLeadSchema);
