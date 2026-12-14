import mongoose, { Schema, type InferSchemaType } from "mongoose";

const clientApiAccessLogSchema = new Schema(
  {
    path: { type: String, required: true, index: true },
    method: { type: String, default: "GET" },
    statusCode: { type: Number, required: true, index: true },
    /** ClientApiKey _id, or "env" for legacy OUTPUT_CLIENT_API_KEY. */
    keyId: { type: String, default: "", index: true },
    keyLabel: { type: String, default: "" },
    /** Last 4 chars of the API key (never store the full key). */
    keyHint: { type: String, default: "" },
    ip: { type: String, default: "" },
    userAgent: { type: String, default: "" },
    since: { type: String, default: "" },
    limit: { type: Number, default: null },
    pendingOnly: { type: Boolean, default: false },
    candidateCount: { type: Number, default: null },
    error: { type: String, default: "" },
    durationMs: { type: Number, default: null },
  },
  { timestamps: { createdAt: true, updatedAt: false } },
);

clientApiAccessLogSchema.index({ createdAt: -1 });
clientApiAccessLogSchema.index({ statusCode: 1, createdAt: -1 });

export type ClientApiAccessLogDoc = InferSchemaType<
  typeof clientApiAccessLogSchema
> & {
  _id: mongoose.Types.ObjectId;
  createdAt: Date;
};

export const ClientApiAccessLog = mongoose.model(
  "ClientApiAccessLog",
  clientApiAccessLogSchema,
);
