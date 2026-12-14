import mongoose, { Schema, type InferSchemaType } from "mongoose";

export const CLIENT_CANDIDATE_STATUSES = [
  "shared",
  "onboarded",
  "not_onboarded",
] as const;

export type ClientCandidateStatus = (typeof CLIENT_CANDIDATE_STATUSES)[number];

const clientCandidateDeliverySchema = new Schema(
  {
    keyId: { type: String, required: true, index: true },
    keyLabel: { type: String, default: "" },
    exportId: { type: String, required: true, index: true },
    recordId: { type: String, default: "" },
    source: { type: String, enum: ["gigkaro", "sheet", ""], default: "" },
    name: { type: String, default: "" },
    mobile: { type: String, default: "", index: true },
    city: { type: String, default: "" },
    locality: { type: String, default: "" },
    status: {
      type: String,
      enum: CLIENT_CANDIDATE_STATUSES,
      default: "shared",
      index: true,
    },
    sharedAt: { type: Date, default: Date.now },
    statusUpdatedAt: { type: Date, default: null },
    note: { type: String, default: "" },
  },
  { timestamps: true },
);

clientCandidateDeliverySchema.index({ keyId: 1, exportId: 1 }, { unique: true });
clientCandidateDeliverySchema.index({ keyId: 1, status: 1, updatedAt: -1 });

export type ClientCandidateDeliveryDoc = InferSchemaType<
  typeof clientCandidateDeliverySchema
> & {
  _id: mongoose.Types.ObjectId;
};

export const ClientCandidateDelivery = mongoose.model(
  "ClientCandidateDelivery",
  clientCandidateDeliverySchema,
);
