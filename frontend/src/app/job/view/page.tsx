import type { Metadata } from "next";
import { JobPage } from "@/features/job-page";
import { noindex } from "@/lib/metadata";

// Keep this route static. Reading headers() or fetching the job on the server
// makes Vercel render on demand, and that returns 500. Jobs included in the
// build are served by /job/[[...parts]] instead; new posts load in the browser.
export const metadata: Metadata = {
  title: "Job",
  ...noindex,
};

export default function Page() {
  return <JobPage />;
}
