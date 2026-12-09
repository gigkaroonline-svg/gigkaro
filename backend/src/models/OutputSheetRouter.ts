import mongoose, { Schema, type InferSchemaType } from "mongoose";

/** Round-robin pointer so each non-bike row is assigned to one vendor sheet. */
const outputSheetRouterSchema = new Schema(
  {
    key: { type: String, required: true, unique: true, default: "default" },
    nextIndex: { type: Number, default: 0 },
  },
  { timestamps: true },
);

export type OutputSheetRouterDoc = InferSchemaType<typeof outputSheetRouterSchema> & {
  _id: mongoose.Types.ObjectId;
};

export const OutputSheetRouter = mongoose.model(
  "OutputSheetRouter",
  outputSheetRouterSchema,
);

const outputSheetAssignmentSchema = new Schema(
  {
    exportId: { type: String, required: true, unique: true, index: true },
    sheetId: { type: Schema.Types.ObjectId, ref: "OutputSheet", required: true, index: true },
  },
  { timestamps: true },
);

export type OutputSheetAssignmentDoc = InferSchemaType<
  typeof outputSheetAssignmentSchema
> & {
  _id: mongoose.Types.ObjectId;
};

export const OutputSheetAssignment = mongoose.model(
  "OutputSheetAssignment",
  outputSheetAssignmentSchema,
);
