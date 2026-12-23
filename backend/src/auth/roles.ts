export const staffRoles = ["admin", "hiring_manager", "partner", "recruiter"] as const;

export type StaffRole = (typeof staffRoles)[number];

export const managerRoles = ["hiring_manager", "partner"] as const;

export type ManagerRole = (typeof managerRoles)[number];

export const userRoles = [
  "candidate",
  "employer",
  "admin",
  "hiring_manager",
  "partner",
  "recruiter",
] as const;

export type UserRole = (typeof userRoles)[number];

export function isStaffRole(role: string | undefined | null): role is StaffRole {
  return !!role && (staffRoles as readonly string[]).includes(role);
}

export function isManagerRole(role: string | undefined | null): role is ManagerRole {
  return !!role && (managerRoles as readonly string[]).includes(role);
}

export const recruiterStatuses = ["Applied", "Contacted", "Interview"] as const;

/** Outreach statuses for sheet rows on All applications. */
export const sheetFollowUpStatuses = [
  "Applied",
  "Contacted",
  "Selected",
  "Rejected",
  "RNR",
  "No Bike",
  "No Pancard",
  "Interested",
  "Callback",
  "Switch off",
  "Out of Service",
  "Busy",
  "Location Issue",
  "Other",
] as const;

export type SheetFollowUpStatus = (typeof sheetFollowUpStatuses)[number];
