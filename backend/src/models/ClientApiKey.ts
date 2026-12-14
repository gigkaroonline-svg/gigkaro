import mongoose, { Schema, type InferSchemaType } from "mongoose";

const clientApiKeySchema = new Schema(
  {
    label: { type: String, required: true, trim: true },
    /** SHA-256 hex of the full API key — never store plaintext. */
    keyHash: { type: String, required: true, unique: true, index: true },
    /** Last 4 chars for display. */
    keyHint: { type: String, required: true },
    active: { type: Boolean, default: true, index: true },
    createdByAdminId: { type: Schema.Types.ObjectId, ref: "User", default: null },
    lastUsedAt: { type: Date, default: null },
    requestCount: { type: Number, default: 0 },
  },
  { timestamps: true },
);

clientApiKeySchema.index({ active: 1, createdAt: -1 });

export type ClientApiKeyDoc = InferSchemaType<typeof clientApiKeySchema> & {
  _id: mongoose.Types.ObjectId;
};

export const ClientApiKey = mongoose.model("ClientApiKey", clientApiKeySchema);
