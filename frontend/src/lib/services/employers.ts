import { employers } from "@/data/employers";
import { getJobs } from "./jobs";
import type { PostedJob } from "@/types";
export const getEmployers = () => employers;
export function getEmployerJobs() {
  const demoIds = new Set(employers.map((e) => e.id));
  return getJobs().filter(
    (j) => demoIds.has(j.companyId) && j.city === "Bengaluru",
  );
}
export const demoApplicants: {
  id: string;
  name: string;
  location: string;
  pincode: string;
  category: string;
  job: string;
  status: string;
  experience: string;
  vehicle: string;
  joined: string;
}[] = [];
export const getDemoApplicants = () => demoApplicants;
export function validatePostedJob(v: Partial<PostedJob>, step: number): string {
  if (
    step === 0 &&
    (!v.title?.trim() ||
      !v.category ||
      !v.openings ||
      !Number.isInteger(v.openings) ||
      v.openings < 1)
  )
    return "Enter a job title, category and a positive whole number of openings.";
  if (
    step === 1 &&
    (!v.state?.trim() ||
      !v.district?.trim() ||
      !v.city?.trim() ||
      !v.locality?.trim() ||
      !v.pincode?.match(/^[1-9]\d{5}$/))
  )
    return "Complete the location and enter a valid 6-digit pincode.";
  if (
    step === 2 &&
    (!v.salaryMin ||
      !v.salaryMax ||
      v.salaryMin < 1 ||
      v.salaryMax < v.salaryMin)
  )
    return "Enter valid earnings. Maximum earnings must be at least the minimum.";
  if (step === 3 && (!v.employmentType || !v.vehicle || !v.shift || !v.joining))
    return "Choose a job type, vehicle requirement, shift and joining timeline.";
  if (step === 4 && (!v.description || v.description.trim().length < 40))
    return "Tell candidates about the work in at least 40 characters.";
  return "";
}

export function getWorkspaceApplicants(
  state: {
    applications: import("@/types").Application[];
    postedJobs: PostedJob[];
    statuses: Record<string, string>;
  },
  employerOnly = false,
) {
  const demoIds = new Set(employers.map((e) => e.id));
  const catalog = [
    ...getJobs(),
    ...state.postedJobs.map((j) => ({
      id: j.id,
      title: j.title,
      pincode: j.pincode,
      companyId: "employer",
      category: j.category,
      locality: j.locality,
    })),
  ];
  const seed = demoApplicants.map((a) => ({
    ...a,
    jobId:
      catalog.find((j) => j.title === a.job && j.pincode === a.pincode)?.id ||
      "",
  }));
  const added = state.applications.map((a) => {
    const job = catalog.find((j) => j.id === a.jobId);
    return {
      id: a.id,
      jobId: a.jobId,
      name: a.name,
      location: job?.locality || a.pincode,
      pincode: a.pincode,
      category: job?.category || "delivery",
      job: job?.title || "Gig role",
      status: a.status,
      experience: "Not specified",
      vehicle: a.bike === "Yes" ? "Bike" : "No vehicle",
      joined: a.createdAt.slice(0, 10),
    };
  });
  return [...seed, ...added]
    .filter((a) => {
      if (!employerOnly) return true;
      const companyId = catalog.find((j) => j.id === a.jobId)?.companyId;
      return (
        companyId === "employer" ||
        Boolean(companyId && demoIds.has(companyId)) ||
        state.postedJobs.some((j) => j.id === a.jobId)
      );
    })
    .map((a) => ({ ...a, status: state.statuses[a.id] || a.status }));
}
