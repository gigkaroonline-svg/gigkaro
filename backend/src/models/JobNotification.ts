import mongoose, { Schema, type InferSchemaType } from "mongoose";

const jobNotificationSchema = new Schema(
  {
    userId: {
      type: Schema.Types.ObjectId,
      ref: "User",
      required: true,
      index: true,
    },
    jobId: {
      type: Schema.Types.ObjectId,
      ref: "Job",
      required: true,
      index: true,
    },
    jobSlug: { type: String, required: true, default: "" },
    title: { type: String, required: true, default: "" },
    company: { type: String, default: "" },
    locality: { type: String, default: "" },
    city: { type: String, default: "" },
    pincode: { type: String, default: "" },
    distanceKm: { type: Number, default: 0 },
    type: {
      type: String,
      enum: ["nearby_job"],
      default: "nearby_job",
    },
    read: { type: Boolean, default: false, index: true },
  },
  { timestamps: true },
);

jobNotificationSchema.index({ userId: 1, jobId: 1 }, { unique: true });
jobNotificationSchema.index({ userId: 1, createdAt: -1 });

export type JobNotificationDoc = InferSchemaType<typeof jobNotificationSchema> & {
  _id: mongoose.Types.ObjectId;
};

export const JobNotification = mongoose.model(
  "JobNotification",
  jobNotificationSchema,
);
