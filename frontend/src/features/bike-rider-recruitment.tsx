"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Bike,
  Building2,
  FileCheck2,
  MapPinned,
  Package,
  ShoppingBasket,
  Truck,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  bikeRiderRecruitmentFaqs,
  bikeRiderRecruitmentPath,
  bikeRiderRoleOptions,
  bikeRiderVehicleOptions,
} from "@/data/bike-rider-recruitment";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = bikeRiderRecruitmentPath;

const requirements = [
  {
    title: "Delivery location",
    body: "City, hub, neighborhood or operating area.",
  },
  {
    title: "Vehicle arrangement",
    body: "Personal vehicle, company vehicle or another approved arrangement.",
  },
  {
    title: "Licensing",
    body: "Applicable driving license and legal eligibility requirements.",
  },
  {
    title: "Work schedule",
    body: "Shift timing, weekly schedule and reporting expectations.",
  },
  {
    title: "Compensation",
    body: "Approved payment structure and employment or contractual terms.",
  },
  {
    title: "Joining requirement",
    body: "Number of vacancies and expected joining dates.",
  },
] as const;

const useCases = [
  {
    title: "Hyperlocal Delivery",
    body: "For businesses delivering within defined neighborhoods.",
    Icon: MapPinned,
  },
  {
    title: "Parcel Delivery",
    body: "For courier and package distribution operations.",
    Icon: Package,
  },
  {
    title: "Grocery Delivery",
    body: "For grocery and quick-commerce businesses.",
    Icon: ShoppingBasket,
  },
  {
    title: "E-Commerce Delivery",
    body: "For last-mile order fulfillment.",
    Icon: Truck,
  },
  {
    title: "Fleet-Based Operations",
    body: "For businesses coordinating riders across hubs or delivery zones.",
    Icon: Users,
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Submit the requirement.",
    body: "Define rider vacancies and operating locations.",
  },
  {
    n: "02",
    title: "Confirm eligibility.",
    body: "Clarify licenses, vehicle access and work conditions.",
  },
  {
    n: "03",
    title: "Explore relevant candidates.",
    body: "GigKaro assesses recruitment options.",
  },
  {
    n: "04",
    title: "Conduct employer checks.",
    body: "The employer verifies applicable documents and suitability.",
  },
  {
    n: "05",
    title: "Coordinate joining.",
    body: "Proceed according to agreed recruitment responsibilities.",
  },
] as const;

const relatedLinks = [
  { label: "Delivery Partner Hiring", href: "/delivery-partner-hiring/" },
  { label: "Last-Mile Delivery Hiring", href: "/last-mile-delivery-hiring/" },
  { label: "Grocery Delivery Hiring", href: "/grocery-delivery-hiring/" },
  {
    label: "Hyperlocal Delivery Staffing",
    href: "/hyperlocal-delivery-staffing/",
  },
] as const;

export function BikeRiderRecruitmentPage() {
  const [brief, setBrief] = useState({
    city: "",
    areaPincode: "",
    headcount: "",
    role: "Bike Delivery Riders",
    vehicle: "",
    shiftSchedule: "",
    joiningDate: "",
    eligibility: "",
  });
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function applyBrief() {
    const eligibilityParts = [
      brief.vehicle ? `Vehicle: ${brief.vehicle}` : null,
      brief.eligibility.trim() || null,
    ].filter(Boolean);

    const next: EmployerRequirementDraft = {
      city: brief.city.trim(),
      areaPincode: brief.areaPincode.trim(),
      headcount: brief.headcount.trim(),
      role: brief.role,
      shiftSchedule: brief.shiftSchedule.trim(),
      joiningDate: brief.joiningDate,
      eligibility: eligibilityParts.join(" · "),
    };
    setDraft(next);
    trackEmployerCta(SOURCE, "rider_hiring_brief_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="brr-page">
      <div className="dph-employer-bar">
        <div className="container dph-employer-bar-inner">
          <span>
            <Building2 size={15} aria-hidden />
            Employer hiring
          </span>
          <nav aria-label="Related employer pages">
            {relatedLinks.map((link) => (
              <Link key={link.href} href={link.href} prefetch={false}>
                {link.label}
              </Link>
            ))}
          </nav>
        </div>
      </div>

      <section className="brr-hero">
        <div className="container brr-hero-grid">
          <div className="brr-hero-copy">
            <Breadcrumb items={[{ label: "Bike Rider Recruitment" }]} />
            <p className="eyebrow">TWO-WHEELER DELIVERY RECRUITMENT</p>
            <h1>Your Next Delivery Route Needs the Right Rider.</h1>
            <p className="brr-lead">
              A delivery business may operate across a city, but its rider
              requirements are local.
            </p>
            <p>
              Each delivery hub, service area and shift can create a different
              hiring need.
            </p>
            <p>
              For businesses depending on two-wheeler delivery operations,
              recruitment requires clarity around location, vehicle access,
              licensing and working conditions.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps employers explore local bike rider recruitment
              through its frontline hiring network.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(SOURCE, "hire_bike_riders", "#final-cta")
                }
              >
                Hire Bike Riders
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#rider-brief"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "share_delivery_zone",
                    "#rider-brief",
                  )
                }
              >
                Share Your Delivery Zone
              </a>
            </div>
          </div>
          <figure className="brr-hero-visual">
            <img
              src="/images/hiring/bike-rider-recruitment.jpg"
              alt="Indian delivery rider with a two-wheeler preparing for a local delivery route"
              width={765}
              height={1024}
              decoding="async"
            />
            <aside
              className="brr-hero-card"
              aria-label="Location-based hiring brief"
            >
              <span className="brr-hero-card-label">
                <Bike size={14} aria-hidden />
                Hiring brief preview
              </span>
              <dl>
                <div>
                  <dt>Zone</dt>
                  <dd>Delivery hub / operating area</dd>
                </div>
                <div>
                  <dt>Role</dt>
                  <dd>Two-wheeler delivery rider</dd>
                </div>
                <div>
                  <dt>Focus</dt>
                  <dd>Location · vehicle · license · joining</dd>
                </div>
              </dl>
              <p>
                Define city, area and headcount for your rider hiring brief.
              </p>
            </aside>
          </figure>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The hiring reality</p>
        <h2>A Rider in the Wrong Location Does Not Solve a Local Vacancy.</h2>
        <p>
          A company may require riders near a delivery hub or within a particular
          operating zone.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Commute fit</span>
            <p>
              Candidates from other parts of the city may face different
              commuting or shift constraints.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Location input</span>
            <p>That makes location an important recruitment input.</p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Employers should define where the rider reports, what the delivery
            responsibilities involve and whether a personal or company-provided
            vehicle is required. Clear requirements help candidates understand
            the opportunity before entering the selection process.
          </p>
        </aside>
      </section>

      <section className="brr-requirements-band">
        <div className="container section dph-block">
          <p className="eyebrow">Bike rider hiring requirements</p>
          <h2>Define the Job Before Recruiting.</h2>
          <p className="dph-section-intro">
            These details should be confirmed by the employer.
          </p>
          <div className="brr-requirement-grid">
            {requirements.map((item) => (
              <article key={item.title}>
                <span className="icon-tile blue" aria-hidden>
                  <FileCheck2 size={18} />
                </span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="dss-roles-band">
        <div className="container section dph-block">
          <p className="eyebrow">Business use cases</p>
          <h2>Bike Riders for Different Delivery Models</h2>
          <p className="dph-section-intro">
            Each use case may require different documentation, vehicle
            arrangements and work conditions.
          </p>
          <div className="dss-role-grid">
            {useCases.map(({ title, body, Icon }) => (
              <article key={title}>
                <span className="icon-tile blue" aria-hidden>
                  <Icon size={18} />
                </span>
                <h3>{title}</h3>
                <p>{body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="container section dph-block" id="rider-brief">
        <p className="eyebrow">The GigKaro approach</p>
        <h2>Hyperlocal Rider Recruitment Starts With a Location.</h2>
        <p>
          GigKaro&apos;s pincode-level positioning supports a more specific way
          of discussing recruitment.
        </p>
        <p>
          Instead of submitting only a city name and total headcount, employers
          can describe the delivery hub and service area.
        </p>
        <p>
          The recruitment requirement can then be assessed against available
          candidate channels.
        </p>

        <div className="dss-brief panel brr-brief">
          <div className="dss-brief-copy">
            <h3>Rider Hiring Brief</h3>
            <p>
              Organized around delivery zone, vehicle requirement and joining
              plan. This module structures the enquiry — it does not display
              rider availability.
            </p>
          </div>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="brr-brief-city">City</label>
              <input
                id="brr-brief-city"
                value={brief.city}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, city: e.target.value }))
                }
                placeholder="e.g. Bengaluru"
              />
            </div>
            <div className="form-field">
              <label htmlFor="brr-brief-zone">Delivery zone / hub</label>
              <input
                id="brr-brief-zone"
                value={brief.areaPincode}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    areaPincode: e.target.value,
                  }))
                }
                placeholder="e.g. Koramangala / 560034"
              />
            </div>
            <div className="form-field">
              <label htmlFor="brr-brief-count">Number of riders</label>
              <input
                id="brr-brief-count"
                type="number"
                min={1}
                max={10000}
                value={brief.headcount}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, headcount: e.target.value }))
                }
                placeholder="e.g. 15"
              />
            </div>
            <div className="form-field">
              <label htmlFor="brr-brief-role">Role category</label>
              <select
                id="brr-brief-role"
                value={brief.role}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, role: e.target.value }))
                }
              >
                {bikeRiderRoleOptions.map((role) => (
                  <option key={role} value={role}>
                    {role}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="brr-brief-vehicle">Vehicle requirement</label>
              <select
                id="brr-brief-vehicle"
                value={brief.vehicle}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, vehicle: e.target.value }))
                }
              >
                <option value="">Select arrangement</option>
                {bikeRiderVehicleOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="brr-brief-shift">Shift timing</label>
              <input
                id="brr-brief-shift"
                value={brief.shiftSchedule}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    shiftSchedule: e.target.value,
                  }))
                }
                placeholder="e.g. 8am–4pm / evening shift"
              />
            </div>
            <div className="form-field">
              <label htmlFor="brr-brief-joining">Expected joining date</label>
              <input
                id="brr-brief-joining"
                type="date"
                value={brief.joiningDate}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    joiningDate: e.target.value,
                  }))
                }
              />
            </div>
            <div className="form-field form-field-full">
              <label htmlFor="brr-brief-eligibility">
                Additional eligibility
              </label>
              <textarea
                id="brr-brief-eligibility"
                value={brief.eligibility}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    eligibility: e.target.value,
                  }))
                }
                placeholder="License type, documents, experience, language, or other conditions"
              />
            </div>
          </div>
          <button
            type="button"
            className="button button-primary"
            onClick={applyBrief}
          >
            Continue to enquiry form
            <ArrowRight size={16} aria-hidden />
          </button>
        </div>
      </section>

      <section className="dph-process-band" id="how-it-works">
        <div className="container section dph-block">
          <p className="eyebrow">How recruitment works</p>
          <h2>From Rider Requirement to Joining Coordination</h2>
          <ol className="dph-steps">
            {steps.map((step) => (
              <li key={step.n}>
                <span>{step.n}</span>
                <div>
                  <h3>{step.title}</h3>
                  <p>{step.body}</p>
                </div>
              </li>
            ))}
          </ol>
          <a
            className="button button-primary"
            href="#final-cta"
            onClick={() =>
              trackEmployerCta(
                SOURCE,
                "share_bike_rider_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Bike Rider Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Local Delivery Roles Need Local Recruitment Thinking.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro is built around gig and frontline workforce requirements.
          </li>
          <li>
            Its hyperlocal approach helps employers describe rider vacancies in
            the context of actual operating areas.
          </li>
          <li>
            The objective is to support recruitment conversations focused on
            candidate suitability and joining requirements.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {bikeRiderRecruitmentFaqs.map((item) => (
            <details key={item.question} name="brr-faq">
              <summary>{item.question}</summary>
              <div className="dph-faq-panel">
                <p>{item.answer}</p>
              </div>
            </details>
          ))}
        </div>
      </section>

      <section className="dph-final" id="final-cta">
        <div className="container section dph-final-grid">
          <div>
            <p className="eyebrow">Start the conversation</p>
            <h2>Tell Us Where Your Riders Are Needed.</h2>
            <p>
              From a single delivery zone to multiple operating locations, start
              with a clear recruitment brief.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for licensing, vehicle
              and onboarding decisions unless otherwise agreed.
            </p>
            <div className="dph-related">
              <p className="dph-related-heading">Related hiring pages</p>
              <ul>
                {relatedLinks.map((link) => (
                  <li key={link.href}>
                    <Link href={link.href} prefetch={false}>
                      {link.label}
                      <ArrowRight size={14} aria-hidden />
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          </div>
          <EmployerHiringForm
            id="bike-rider-recruitment-form"
            sourcePage={SOURCE}
            roleOptions={bikeRiderRoleOptions}
            submitLabel="Start Bike Rider Recruitment"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need bike riders?</strong>
          <small>Share a zone-level hiring brief</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_bike_rider_cta", "#final-cta")
          }
        >
          Hire Riders
        </a>
      </div>
    </article>
  );
}
