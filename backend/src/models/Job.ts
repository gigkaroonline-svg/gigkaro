import mongoose, { Schema, type InferSchemaType } from "mongoose";

const jobSchema = new Schema(
  {
    jobKey: { type: String, required: true, unique: true },
    slug: { type: String, required: true, unique: true },
    /** Prior public slugs kept so old /job/... URLs still resolve after renames. */
    previousSlugs: { type: [String], default: [], index: true },
    title: { type: String, required: true },
    company: { type: String, required: true },
    companyId: { type: String, required: true },
    initials: { type: String, required: true },
    color: { type: String, required: true },
    category: { type: String, required: true, index: true },
    city: { type: String, required: true },
    locality: { type: String, required: true },
    pincode: { type: String, required: true, index: true },
    lat: { type: Number, required: true },
    lng: { type: Number, required: true },
    distanceKm: { type: Number, default: 0 },
    salaryMin: { type: Number, required: true },
    salaryMax: { type: Number, required: true },
    salaryType: { type: String, default: "monthly" },
    incentiveMax: { type: Number, default: 0 },
    openings: { type: Number, default: 1 },
    immediateJoining: { type: Boolean, default: false },
    vehicle: {
      type: String,
      enum: ["Bike required", "EV accepted", "No vehicle required"],
      required: true,
    },
    verified: { type: Boolean, default: true },
    employmentType: {
      type: String,
      enum: ["Full-time", "Part-time", "Flexible"],
      required: true,
    },
    shift: {
      type: String,
      enum: ["Morning", "Evening", "Night", "Flexible"],
      required: true,
    },
    postedAt: {
      type: String,
      default: () => new Date().toISOString().slice(0, 10),
    },
    description: { type: String, required: true },
    requirements: { type: [String], default: [] },
    status: {
      type: String,
      enum: ["Active", "Paused", "Rejected", "Pending approval", "Expired"],
      default: "Active",
      index: true,
    },
    /** When set, publish scheduler flips Pending → Active at/after this time (IST window). */
    scheduledActivateAt: { type: Date, default: null, index: true },
    /** When set, expiry scheduler flips Active → Expired at/after this time. */
    scheduledExpireAt: { type: Date, default: null, index: true },
    /** When the publish scheduler made this job Active. */
    publishedAt: { type: Date, default: null },
    /** When true, job appears for any location/pincode search. */
    showEverywhere: { type: Boolean, default: false, index: true },
    /** Last Google Indexing API notify for the canonical job URL. */
    lastIndexedAt: { type: Date, default: null, index: true },
    lastIndexStatus: {
      type: String,
      enum: ["ok", "failed", "skipped", "deferred", "waiting-build"],
      default: undefined,
    },
    lastIndexError: { type: String, default: "" },
    employerId: { type: Schema.Types.ObjectId, ref: "User" },
    postedByAdminId: { type: Schema.Types.ObjectId, ref: "User" },
  },
  { timestamps: true },
);

export type JobDoc = InferSchemaType<typeof jobSchema> & {
  _id: mongoose.Types.ObjectId;
};

export const Job = mongoose.model("Job", jobSchema);
