"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Boxes,
  Building2,
  ClipboardCheck,
  PackageCheck,
  PackageOpen,
  ScanBarcode,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  darkStoreRoleOptions,
  darkStoreStaffingFaqs,
  darkStoreStaffingPath,
} from "@/data/dark-store-staffing";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = darkStoreStaffingPath;

const heroLabels = ["Picking", "Packing", "Inventory"] as const;

const roles = [
  {
    title: "Order Pickers",
    body: "Identify and collect products according to order requirements.",
    Icon: ScanBarcode,
  },
  {
    title: "Packers",
    body: "Prepare orders for dispatch.",
    Icon: PackageCheck,
  },
  {
    title: "Inventory Assistants",
    body: "Support stock counts, replenishment and inventory documentation.",
    Icon: ClipboardCheck,
  },
  {
    title: "Receiving Associates",
    body: "Assist with inbound goods and storage procedures.",
    Icon: PackageOpen,
  },
  {
    title: "Dispatch Support Staff",
    body: "Coordinate order handoff and relevant documentation.",
    Icon: Boxes,
  },
  {
    title: "Operations Support Personnel",
    body: "Support shift coordination and routine facility administration.",
    Icon: Users,
  },
] as const;

const scenarios = [
  {
    title: "New Store Launches",
    body: "Plan initial workforce requirements before operations begin.",
  },
  {
    title: "Operational Expansion",
    body: "Recruit for additional shifts or growing workload.",
  },
  {
    title: "Replacement Hiring",
    body: "Address vacancies created by employee departures.",
  },
  {
    title: "Multi-Store Requirements",
    body: "Organize recruitment needs across several facilities.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Share Store Details",
    body: "Define the facility and hiring location.",
  },
  {
    n: "02",
    title: "Specify Workforce Needs",
    body: "Clarify headcount, roles and eligibility.",
  },
  {
    n: "03",
    title: "Explore Relevant Candidates",
    body: "GigKaro assesses suitable recruitment channels.",
  },
  {
    n: "04",
    title: "Conduct Employer Evaluation",
    body: "The employer reviews candidates and confirms selection.",
  },
  {
    n: "05",
    title: "Coordinate Joining",
    body: "Joining communication is handled according to agreed responsibilities.",
  },
] as const;

const relatedLinks = [
  { label: "Quick Commerce Hiring", href: "/quick-commerce-hiring/" },
  { label: "Picker & Packer Hiring", href: "/picker-packer-hiring/" },
  { label: "Warehouse Workforce Hiring", href: "/warehouse-workforce-hiring/" },
  {
    label: "Delivery Workforce Expansion",
    href: "/delivery-workforce-expansion/",
  },
] as const;

export function DarkStoreStaffingPage() {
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
    trackEmployerCta(SOURCE, "hiring_brief_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="dss-page">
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

      <section className="dss-hero">
        <div className="container dss-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Dark Store Staffing" }]} />
            <p className="eyebrow">DARK STORE WORKFORCE</p>
            <h1>A Dark Store Is Only Ready When Its People Are.</h1>
            <p className="dss-lead">
              Shelves can be stocked. Systems can be configured. Orders can begin
              arriving.
            </p>
            <p>
              But store operations still depend on people who can receive
              inventory, pick products, pack orders and coordinate handoffs.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore frontline recruitment for
              dark-store operations, with requirements defined around individual
              locations.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(SOURCE, "hire_dark_store_staff", "#final-cta")
                }
              >
                Hire Dark-Store Staff
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#roles"
                onClick={() =>
                  trackEmployerCta(SOURCE, "see_workforce_categories", "#roles")
                }
              >
                See Workforce Categories
              </a>
            </div>
          </div>
          <figure className="dss-hero-visual">
            <img
              src="/images/hiring/dark-store-staffing.jpg"
              alt="Dark store pickers selecting grocery items from aisle shelves to fulfill local orders"
              width={960}
              height={720}
              decoding="async"
            />
            <ul className="dss-hero-labels" aria-label="Store functions">
              {heroLabels.map((label) => (
                <li key={label}>{label}</li>
              ))}
            </ul>
          </figure>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why dark store hiring is different</p>
        <h2>Every Store Has Its Own Workforce Reality.</h2>
        <p>
          Two dark stores in the same city may have different staffing
          requirements.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Store variance</span>
            <p>
              One may operate with extended shifts. Another may need additional
              inventory support. A newly launched facility may need a complete
              opening team.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Clear briefs</span>
            <p>
              Recruitment requirements should reflect these differences.
              Employers should define the number of workers required, role
              responsibilities, workplace conditions and expected joining
              schedule for each facility.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            A generic request for “warehouse staff” may not capture the
            operational requirements of a dark store.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Roles to hire</p>
          <h2>Frontline Roles Across Dark-Store Operations</h2>
          <p className="dph-section-intro">
            Equipment use and other specialized tasks require suitable training
            and authorization.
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
        <p className="eyebrow">The location advantage</p>
        <h2>Hiring Should Start With the Store Address.</h2>
        <p>
          Dark-store recruitment is closely connected to the location of the
          facility. The relevant candidate pool may depend on commuting
          distance, shift schedules, local transport and job conditions.
        </p>
        <p>
          GigKaro’s pincode-level approach allows employers to describe their
          hiring requirements in local terms. Businesses can share the store
          location, relevant role categories and workforce requirements for
          assessment.
        </p>

        <div className="dss-brief panel">
          <div className="dss-brief-copy">
            <h3>Dark-Store Hiring Brief</h3>
            <p>
              Functional store-level planner. Use it to structure the enquiry
              before submission — not a coverage or availability dashboard.
            </p>
          </div>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="dss-brief-location">Store location or pincode</label>
              <input
                id="dss-brief-location"
                value={brief.areaPincode}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, areaPincode: e.target.value }))
                }
                placeholder="e.g. Indiranagar / 560038"
              />
            </div>
            <div className="form-field">
              <label htmlFor="dss-brief-count">Number of workers</label>
              <input
                id="dss-brief-count"
                type="number"
                min={1}
                max={10000}
                value={brief.headcount}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, headcount: e.target.value }))
                }
                placeholder="e.g. 12"
              />
            </div>
            <div className="form-field">
              <label htmlFor="dss-brief-role">Role category</label>
              <select
                id="dss-brief-role"
                value={brief.role}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, role: e.target.value }))
                }
              >
                <option value="">Select role</option>
                {darkStoreRoleOptions.map((role) => (
                  <option key={role} value={role}>
                    {role}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="dss-brief-shift">Shift schedule</label>
              <input
                id="dss-brief-shift"
                value={brief.shiftSchedule}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    shiftSchedule: e.target.value,
                  }))
                }
                placeholder="e.g. 2 shifts · 8am–4pm / 4pm–12am"
              />
            </div>
            <div className="form-field">
              <label htmlFor="dss-brief-joining">Expected joining date</label>
              <input
                id="dss-brief-joining"
                type="date"
                value={brief.joiningDate}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, joiningDate: e.target.value }))
                }
              />
            </div>
            <div className="form-field form-field-full">
              <label htmlFor="dss-brief-eligibility">
                Relevant eligibility requirements
              </label>
              <textarea
                id="dss-brief-eligibility"
                value={brief.eligibility}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, eligibility: e.target.value }))
                }
                placeholder="Documents, experience, language, training needs"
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
          <p className="eyebrow">Hiring for launches and ongoing operations</p>
          <h2>Different Hiring Needs. One Structured Brief.</h2>
          <div className="dss-scenario-grid">
            {scenarios.map((item) => (
              <article key={item.title}>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
          <p className="dph-section-intro">
            Each use case should be evaluated against the actual candidate
            availability and recruitment scope.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="how-it-works">
        <p className="eyebrow">The GigKaro approach</p>
        <h2>From Store Requirement to Candidate Coordination.</h2>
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
            trackEmployerCta(SOURCE, "submit_dark_store_requirement", "#final-cta")
          }
        >
          Submit a Dark-Store Hiring Requirement
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Designed for Frontline Hiring That Happens Locally.</h2>
        <p>
          GigKaro focuses on gig and frontline workforce recruitment. For
          dark-store employers, that means discussing requirements in terms of
          the actual facility, not just the broader city.
        </p>
        <p>
          The service proposition emphasizes local recruitment requirements and
          joining-focused hiring.
        </p>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {darkStoreStaffingFaqs.map((item) => (
            <details key={item.question} name="dss-faq">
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
            <h2>Your Store Is Ready. Is Your Workforce?</h2>
            <p>
              Share your dark-store hiring requirements and explore the next
              steps with GigKaro.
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
            id="dark-store-staffing-form"
            sourcePage={SOURCE}
            roleOptions={darkStoreRoleOptions}
            submitLabel="Start Dark-Store Recruitment"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need dark-store staff?</strong>
          <small>Share a store-level hiring brief</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_dark_store_cta", "#final-cta")
          }
        >
          Hire Staff
        </a>
      </div>
    </article>
  );
}
