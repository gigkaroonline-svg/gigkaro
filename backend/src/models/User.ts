import mongoose, { Schema, type InferSchemaType } from "mongoose";

const profileSchema = new Schema(
  {
    name: { type: String, default: "" },
    mobile: { type: String, default: "" },
    email: { type: String, default: "" },
    pincode: { type: String, default: "" },
    city: { type: String, default: "" },
    radius: { type: String, default: "" },
    category: { type: String, default: "" },
    employmentType: { type: String, default: "" },
    shift: { type: String, default: "" },
    vehicle: { type: String, default: "" },
    licence: { type: String, default: "" },
    bike: { type: String, default: "" },
    pan: { type: String, default: "" },
    joining: { type: String, default: "" },
    dob: { type: String, default: "" },
    gender: { type: String, default: "" },
    nearbyAlerts: { type: Boolean, default: false },
  },
  { _id: false },
);

const managerHistorySchema = new Schema(
  {
    managerId: { type: Schema.Types.ObjectId, ref: "User" },
    name: { type: String, default: "" },
    email: { type: String, default: "" },
    startedAt: { type: Date, default: Date.now },
    endedAt: { type: Date },
  },
  { _id: false },
);

const userSchema = new Schema(
  {
    role: {
      type: String,
      enum: ["candidate", "employer", "admin", "hiring_manager", "partner", "recruiter"],
      default: "candidate",
    },
    mobile: { type: String, sparse: true, unique: true },
    email: { type: String, sparse: true, unique: true, lowercase: true },
    passwordHash: { type: String, select: false },
    name: { type: String, default: "" },
    companyKeys: { type: [String], default: [] },
    managerId: { type: Schema.Types.ObjectId, ref: "User", index: true },
    managerHistory: { type: [managerHistorySchema], default: [] },
    otp: { type: String },
    otpExpires: { type: Date },
    profile: { type: profileSchema, default: () => ({}) },
  },
  { timestamps: true },
);

export type UserDoc = InferSchemaType<typeof userSchema> & {
  _id: mongoose.Types.ObjectId;
};

export const User = mongoose.model("User", userSchema);
