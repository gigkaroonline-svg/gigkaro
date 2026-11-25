"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Boxes,
  Building2,
  ClipboardCheck,
  Package,
  PackageCheck,
  ScanBarcode,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  ecommerceFulfillmentHiringFaqs,
  ecommerceFulfillmentHiringPath,
  ecommerceFulfillmentRoleOptions,
} from "@/data/ecommerce-fulfillment-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = ecommerceFulfillmentHiringPath;

const opsStrip = [
  "Inventory",
  "Picking",
  "Packing",
  "Dispatch",
] as const;

const roles = [
  {
    title: "Warehouse Associates",
    body: "Support receiving, storage and routine warehouse operations.",
    Icon: Users,
  },
  {
    title: "Order Pickers",
    body: "Locate and collect products for customer orders.",
    Icon: ScanBarcode,
  },
  {
    title: "Packing Associates",
    body: "Prepare orders according to the facility's packing procedures.",
    Icon: PackageCheck,
  },
  {
    title: "Sorting Personnel",
    body: "Support product or parcel classification.",
    Icon: Boxes,
  },
  {
    title: "Inventory Assistants",
    body: "Assist with stock records, counts and replenishment activities.",
    Icon: ClipboardCheck,
  },
  {
    title: "Dispatch Support Staff",
    body: "Support shipment preparation and handoff.",
    Icon: Package,
  },
] as const;

const facilityChecklist = [
  "Facility address or pincode.",
  "Number of vacancies by role.",
  "Shift requirements.",
  "Employment and compensation conditions.",
  "Experience or qualification requirements.",
  "Expected joining dates.",
  "Any mandatory equipment training.",
] as const;

const scenarios = [
  {
    title: "New Facility Launches",
    body: "Plan workforce requirements before operations begin.",
  },
  {
    title: "Additional Shifts",
    body: "Recruit for revised operating schedules.",
  },
  {
    title: "Replacement Vacancies",
    body: "Address departures through clearly defined hiring requirements.",
  },
  {
    title: "Multi-Facility Operations",
    body: "Organize requirements across different warehouses.",
  },
  {
    title: "Operational Expansion",
    body: "Review additional staffing needs as business activity changes.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the facility.",
    body: "Share the location and operating environment.",
  },
  {
    n: "02",
    title: "Specify the roles.",
    body: "Confirm headcount, shifts and candidate eligibility.",
  },
  {
    n: "03",
    title: "Explore candidate channels.",
    body: "GigKaro assesses suitable recruitment opportunities.",
  },
  {
    n: "04",
    title: "Evaluate candidates.",
    body: "The employer conducts interviews and necessary checks.",
  },
  {
    n: "05",
    title: "Coordinate joining.",
    body: "Selection and joining communication follow the agreed scope.",
  },
] as const;

const relatedLinks = [
  { label: "Picker & Packer Hiring", href: "/picker-packer-hiring/" },
  { label: "Dark Store Staffing", href: "/dark-store-staffing/" },
  { label: "Logistics Hub Staffing", href: "/logistics-hub-staffing/" },
  { label: "Bulk Frontline Hiring", href: "/bulk-frontline-hiring/" },
] as const;

export function EcommerceFulfillmentHiringPage() {
  const [brief, setBrief] = useState({
    areaPincode: "",
    headcount: "",
    role: "",
    shiftSchedule: "",
    joiningDate: "",
    eligibility: "",
  });
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function applyBrief() {
    const next: EmployerRequirementDraft = {
      areaPincode: brief.areaPincode.trim(),
      headcount: brief.headcount.trim(),
      role: brief.role,
      shiftSchedule: brief.shiftSchedule.trim(),
      joiningDate: brief.joiningDate,
      eligibility: brief.eligibility.trim(),
    };
    setDraft(next);
    trackEmployerCta(SOURCE, "fulfillment_planner_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="efh-page">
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

      <section className="efh-hero">
        <div className="container efh-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "E-Commerce Fulfillment Hiring" }]} />
            <p className="eyebrow">E-COMMERCE FULFILLMENT RECRUITMENT</p>
            <h1>Every Order Has a Journey. Your Workforce Starts It.</h1>
            <p className="dss-lead">
              A customer places an order in seconds.
            </p>
            <p>
              Behind that action is a fulfillment operation responsible for
              locating products, preparing shipments, handling inventory and
              coordinating dispatch.
            </p>
            <p>
              When order volumes change or new fulfillment locations open,
              workforce requirements change with them.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore recruitment for local warehouse
              and fulfillment personnel, with requirements defined around the
              actual operating facility.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_fulfillment_staff",
                    "#final-cta",
                  )
                }
              >
                Hire Fulfillment Staff
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#roles"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_workforce_roles",
                    "#roles",
                  )
                }
              >
                Explore Workforce Roles
              </a>
            </div>
            <p className="dph-support-line">
              Facility-specific hiring · Frontline recruitment · Success-based
              model
            </p>
          </div>
          <figure className="efh-hero-visual">
            <img
              src="/images/hiring/ecommerce-fulfillment-hiring.jpg"
              alt="Workers packing orders at stations inside an Indian ecommerce fulfillment warehouse"
              width={960}
              height={720}
              decoding="async"
            />
            <figcaption>
              Facility-level hiring for the people who move inventory to dispatch.
            </figcaption>
          </figure>
        </div>
      </section>

      <section
        className="efh-ops-strip"
        aria-label="Employer fulfillment environment"
      >
        <div className="container">
          <ol className="efh-ops-flow">
            {opsStrip.map((step, index) => (
              <li key={step}>
                <span>{String(index + 1).padStart(2, "0")}</span>
                <strong>{step}</strong>
              </li>
            ))}
          </ol>
          <p className="efh-ops-note">
            Illustrates the employer&apos;s operating environment — GigKaro does
            not operate these workflows.
          </p>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The business problem</p>
        <h2>Your Warehouse Capacity Is Also a Workforce Decision.</h2>
        <p>
          E-commerce operations are often measured through orders, inventory and
          dispatch activity.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">People first</span>
            <p>
              But operational plans depend on having people available to perform
              the work.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Site situations</span>
            <p>
              A new fulfillment centre may require an initial workforce. An
              existing facility may need additional associates for a new shift.
              Another warehouse may need to replace employees who have left.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Distinct needs</span>
            <p>
              These are different recruitment situations, even when the job
              titles are similar.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            A structured hiring requirement should account for the facility,
            workload, role expectations and joining schedule.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Workforce categories</p>
          <h2>The Teams Behind Order Fulfillment</h2>
          <p className="dph-section-intro">
            Employers should identify equipment requirements, physical work
            conditions and any mandatory training.
          </p>
          <div className="dss-role-grid">
            {roles.map(({ title, body, Icon }) => (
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

      <section className="container section dph-block" id="hiring-brief">
        <p className="eyebrow">Hiring by facility</p>
        <h2>Every Fulfillment Centre Has Its Own Requirements.</h2>
        <p>
          A small urban fulfillment facility may need a different workforce mix
          from a large regional distribution centre.
        </p>
        <p>The relevant hiring brief should specify:</p>
        <ul className="pph-checklist">
          {facilityChecklist.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
        <p>
          GigKaro&apos;s location-first recruitment approach helps employers
          describe these requirements at the facility level.
        </p>

        <div className="dss-brief panel" id="fulfillment-planner">
          <div className="dss-brief-copy">
            <h3>Fulfillment Workforce Planner</h3>
            <p>
              Compact form organized by facility, role and headcount. Use it to
              structure the enquiry — not a coverage or availability dashboard.
            </p>
          </div>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="efh-brief-location">
                Facility location or pincode
              </label>
              <input
                id="efh-brief-location"
                value={brief.areaPincode}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    areaPincode: e.target.value,
                  }))
                }
                placeholder="e.g. Whitefield / 560066"
              />
            </div>
            <div className="form-field">
              <label htmlFor="efh-brief-count">Number of workers</label>
              <input
                id="efh-brief-count"
                type="number"
                min={1}
                max={10000}
                value={brief.headcount}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, headcount: e.target.value }))
                }
                placeholder="e.g. 20"
              />
            </div>
            <div className="form-field">
              <label htmlFor="efh-brief-role">Role category</label>
              <select
                id="efh-brief-role"
                value={brief.role}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, role: e.target.value }))
                }
              >
                <option value="">Select role</option>
                {ecommerceFulfillmentRoleOptions.map((role) => (
                  <option key={role} value={role}>
                    {role}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="efh-brief-shift">Shift requirements</label>
              <input
                id="efh-brief-shift"
                value={brief.shiftSchedule}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    shiftSchedule: e.target.value,
                  }))
                }
                placeholder="e.g. Day / night / rotating shifts"
              />
            </div>
            <div className="form-field">
              <label htmlFor="efh-brief-joining">Expected joining date</label>
              <input
                id="efh-brief-joining"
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
              <label htmlFor="efh-brief-eligibility">
                Eligibility or training notes
              </label>
              <textarea
                id="efh-brief-eligibility"
                value={brief.eligibility}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    eligibility: e.target.value,
                  }))
                }
                placeholder="Equipment training, physical conditions, documents, experience"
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

      <section className="dss-scenarios-band">
        <div className="container section dph-block">
          <p className="eyebrow">When businesses need recruitment support</p>
          <h2>Recruitment for Changing Fulfillment Needs</h2>
          <div className="dss-scenario-grid efh-scenario-grid">
            {scenarios.map((item) => (
              <article key={item.title}>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
          <p className="dph-section-intro">
            The feasibility of each requirement depends on role conditions,
            location and candidate availability.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="how-it-works">
        <p className="eyebrow">How GigKaro works</p>
        <h2>From Workforce Requirement to Recruitment Coordination</h2>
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
              "share_fulfillment_hiring_requirement",
              "#final-cta",
            )
          }
        >
          Share Your Fulfillment Hiring Requirement
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Local Hiring for Businesses That Fulfill at Scale.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro focuses on gig and frontline workforce recruitment.
          </li>
          <li>
            For fulfillment employers, that means aligning recruitment
            requirements with the locations where warehouse work takes place.
          </li>
          <li>
            The commercial proposition emphasizes successful joining rather than
            conventional job advertising, subject to agreed terms.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {ecommerceFulfillmentHiringFaqs.map((item) => (
            <details key={item.question} name="efh-faq">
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
            <h2>Your Next Fulfillment Milestone Needs People Behind It.</h2>
            <p>
              Tell GigKaro where your facility operates and what workforce it
              requires.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for eligibility,
              training and onboarding decisions unless otherwise agreed.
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
            id="ecommerce-fulfillment-hiring-form"
            sourcePage={SOURCE}
            roleOptions={ecommerceFulfillmentRoleOptions}
            submitLabel="Start Fulfillment Workforce Hiring"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need fulfillment staff?</strong>
          <small>Share a facility-level hiring brief</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_fulfillment_cta", "#final-cta")
          }
        >
          Hire Staff
        </a>
      </div>
    </article>
  );
}
