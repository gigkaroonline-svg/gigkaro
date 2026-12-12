"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { JobDetail } from "@/features/job-detail";
import { EmptyState } from "@/components/primitives";
import { parseJobPathname } from "@/lib/job-url";
import { fetchJobBySlug } from "@/lib/services/api-jobs";
import type { Job } from "@/types";

export function JobPage() {
  const [job, setJob] = useState<Job | null | undefined>(undefined);
  const [placeCity, setPlaceCity] = useState("");
  const [placeLocality, setPlaceLocality] = useState("");

  useEffect(() => {
    const parsed = parseJobPathname(window.location.pathname);
    const slug = parsed.slug;
    if (slug && /^\d{6}$/.test(slug)) {
      window.location.replace(`/jobs/${slug}/`);
      return;
    }
    if (!slug || slug === "view") {
      setJob(null);
      return;
    }
    let cancelled = false;
    const query = new URLSearchParams(window.location.search);
    const city =
      parsed.city ||
      query.get("city")?.trim() ||
      "";
    const locality =
      parsed.locality ||
      query.get("locality")?.trim() ||
      "";
    setPlaceCity(city);
    setPlaceLocality(locality);
    fetchJobBySlug(slug)
      .then((data) => {
        if (cancelled) return;
        setJob(
          (city || locality) && data.showEverywhere
            ? {
                ...data,
                city: city || data.city,
                locality: locality || "",
                pincode: "",
              }
            : data,
        );
      })
      .catch(() => {
        if (!cancelled) setJob(null);
      });
    return () => {
      cancelled = true;
    };
  }, []);

  useEffect(() => {
    if (!job) return;
    const place = placeLocality || placeCity || job.locality || job.city;
    document.title = `${job.title} in ${place} — ₹${job.salaryMin / 1000}k–₹${job.salaryMax / 1000}k | GigKaro`;
  }, [job, placeCity, placeLocality]);

  if (job === undefined) {
    return (
      <div className="container page-content" aria-label="Loading job" role="status">
        <div className="skeleton short" />
        <div className="skeleton tall" />
      </div>
    );
  }

  if (!job) {
    return (
      <div className="container page-content">
        <EmptyState
          title="This opportunity has moved on."
          description="The link may have expired, or this job is no longer available."
        >
          <Link className="button button-primary" href="/jobs">
            Find Nearby Jobs
          </Link>
          <Link className="button button-outline" href="/locations">
            Explore Locations
          </Link>
        </EmptyState>
      </div>
    );
  }

  return (
    <JobDetail
      job={job}
      placeCity={placeCity}
      placeLocality={placeLocality}
    />
  );
}
