export const OUTPUT_YES_NO = ["Yes", "No"] as const;

export type OutputYesNo = (typeof OUTPUT_YES_NO)[number];

export type OutputFilterKey = "bike" | "licence" | "pan";

/** Kept for older output-sheet docs; pushes always target non-bike candidates. */
export const OUTPUT_FILTER_FIELDS = [
  { key: "bike" as const, label: "Bike", question: "Do you have a bike?" },
  { key: "licence" as const, label: "Licence", question: "Do you have a driving licence?" },
  { key: "pan" as const, label: "PAN available", question: "Do you have a PAN card?" },
];

export type OutputFilters = {
  bike: "" | OutputYesNo;
  licence: "" | OutputYesNo;
  pan: "" | OutputYesNo;
};

/** Non-bike output sheets always filter GigKaro apps to bike = No. */
export function defaultOutputFilters(): OutputFilters {
  return { bike: "No", licence: "", pan: "" };
}

export function normalizeOutputFilters(
  input?: Partial<Record<OutputFilterKey, string>> | null,
): OutputFilters {
  const next = defaultOutputFilters();
  for (const field of OUTPUT_FILTER_FIELDS) {
    const value = String(input?.[field.key] || "").trim();
    next[field.key] = value === "Yes" || value === "No" ? value : next[field.key];
  }
  // Output sheets are for non-bike candidates only.
  next.bike = "No";
  return next;
}

/** Fixed columns written to every non-bike output sheet. */
export const OUTPUT_SHEET_HEADERS = [
  "Source",
  "Name",
  "Mobile",
  "Pincode",
  "PAN available",
  "Bike",
  "Licence",
  "Joining",
  "Status",
  "Comment",
  "Job title",
  "Company",
  "City",
  "Locality",
  "Applied at",
  "Record id",
] as const;
