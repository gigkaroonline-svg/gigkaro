"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  Map,
  Plus,
  Trash2,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  deliveryWorkforceExpansionFaqs,
  deliveryWorkforceExpansionPath,
  deliveryWorkforceExpansionRoleOptions,
} from "@/data/delivery-workforce-expansion";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = deliveryWorkforceExpansionPath;

type ExpansionRow = {
  id: string;
  city: string;
  hub: string;
  role: string;
  headcount: string;
  joiningDate: string;
};

const framework = [
  {
    stage: "Stage 1",
    title: "Identify Operating Markets",
    body: "List the cities and areas included in the expansion plan.",
  },
  {
    stage: "Stage 2",
    title: "Map Delivery Locations",
    body: "Identify hubs, stores or reporting points.",
  },
  {
    stage: "Stage 3",
    title: "Define Workforce Categories",
    body: "Separate riders, delivery associates and operational support roles.",
  },
  {
    stage: "Stage 4",
    title: "Confirm Hiring Volumes",
    body: "Assign approved headcount to each location.",
  },
  {
    stage: "Stage 5",
    title: "Establish Joining Requirements",
    body: "Record expected dates and essential eligibility.",
  },
  {
    stage: "Stage 6",
    title: "Review Recruitment Feasibility",
    body: "Assess available candidate channels for the specific requirements.",
  },
] as const;

const scenarios = [
  {
    title: "New City Launch",
    body: "Recruitment requirements for initial operating locations.",
  },
  {
    title: "Additional Delivery Hubs",
    body: "Hiring needs for new facilities within an existing market.",
  },
  {
    title: "Service-Zone Expansion",
    body: "Additional rider requirements across neighborhoods.",
  },
  {
    title: "Multi-City Replacement Hiring",
    body: "Vacancies distributed across established operations.",
  },
  {
    title: "Regional Operating Changes",
    body: "Workforce requirements resulting from revised schedules or coverage.",
  },
] as const;

const audience = [
  "Quick-commerce expansion teams.",
  "E-commerce delivery businesses.",
  "Logistics and parcel distribution networks.",
  "Hyperlocal delivery startups.",
  "Fleet operators expanding into new markets.",
  "Multi-location retail delivery operations.",
] as const;

const steps = [
  {
    n: "01",
    title: "Share the expansion footprint.",
    body: "Provide cities, hubs and service areas.",
  },
  {
    n: "02",
    title: "Define the workforce plan.",
    body: "Specify roles and headcount by location.",
  },
  {
    n: "03",
    title: "Confirm eligibility.",
    body: "Clarify vehicle requirements, schedules and compensation.",
  },
  {
    n: "04",
    title: "Assess recruitment options.",
    body: "GigKaro reviews relevant candidate sourcing opportunities.",
  },
  {
    n: "05",
    title: "Coordinate employer selection.",
    body: "The employer evaluates candidates and confirms joining requirements.",
  },
] as const;

const relatedLinks = [
  {
    label: "Hyperlocal Delivery Staffing",
    href: "/hyperlocal-delivery-staffing/",
  },
  { label: "Delivery Partner Hiring", href: "/delivery-partner-hiring/" },
  { label: "Last-Mile Delivery Hiring", href: "/last-mile-delivery-hiring/" },
  { label: "Quick Commerce Hiring", href: "/quick-commerce-hiring/" },
] as const;

function createRow(): ExpansionRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
    city: "",
    hub: "",
    role: "",
    headcount: "",
    joiningDate: "",
  };
}

export function DeliveryWorkforceExpansionPage() {
  const [rows, setRows] = useState<ExpansionRow[]>([
    createRow(),
    createRow(),
  ]);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function updateRow(id: string, patch: Partial<ExpansionRow>) {
    setRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function applyPlanner() {
    const filled = rows.filter(
      (row) =>
        row.city.trim() ||
        row.hub.trim() ||
        row.role ||
        row.headcount.trim(),
    );
    const total = filled.reduce((sum, row) => {
      const n = Number(row.headcount);
      return Number.isFinite(n) && n > 0 ? sum + n : sum;
    }, 0);
    const first = filled[0];
    const planLines = filled.map((row, index) => {
      const parts = [
        `Location ${index + 1}: ${row.city.trim() || "City TBD"}`,
        row.hub.trim() ? `hub ${row.hub.trim()}` : null,
        row.role || "Role TBD",
        row.headcount.trim() ? `${row.headcount.trim()} openings` : null,
        row.joiningDate ? `joining ${row.joiningDate}` : null,
      ].filter(Boolean);
      return parts.join(" · ");
    });

    setDraft({
      city: first?.city.trim() || "",
      areaPincode: first?.hub.trim() || first?.city.trim() || "",
      role: first?.role || "",
      headcount: total > 0 ? String(total) : first?.headcount.trim() || "",
      joiningDate: first?.joiningDate || "",
      additionalRequirements: planLines.length
        ? `Multi-city workforce expansion planner:\n${planLines.join("\n")}`
        : "",
      eligibility:
        "Multi-city delivery expansion hiring. Location-level roles and headcount listed in additional notes.",
    });
    trackEmployerCta(SOURCE, "expansion_planner_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="dwe-page">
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

      <section className="dwe-hero">
        <div className="container dwe-hero-grid">
          <div className="dwe-hero-copy">
            <Breadcrumb items={[{ label: "Delivery Workforce Expansion" }]} />
            <p className="eyebrow">MULTI-CITY DELIVERY EXPANSION</p>
            <h1>Your Expansion Plan Has Cities. Your Hiring Plan Needs Pincodes.</h1>
            <p className="dss-lead">
              Expanding a delivery business into a new city involves more than
              adding the location to a service map.
            </p>
            <p>
              Each operating area needs a workforce plan. A company may require
              riders near launch hubs, additional personnel for existing zones
              and replacement recruitment across established markets.
            </p>
            <p>
              GigKaro helps businesses explore delivery workforce recruitment
              through a location-specific approach.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "plan_multi_city_delivery_hiring",
                    "#final-cta",
                  )
                }
              >
                Plan Multi-City Delivery Hiring
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#framework"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_expansion_framework",
                    "#framework",
                  )
                }
              >
                Explore the Expansion Framework
              </a>
            </div>
          </div>
          <aside
            className="dwe-hero-panel"
            aria-label="Expansion planning interface"
          >
            <div className="dwe-hero-panel-head">
              <Map size={16} aria-hidden />
              <div>
                <strong>Expansion planning interface</strong>
                <span>Add expansion rows by city, area, role and headcount</span>
              </div>
            </div>
            <div className="dwe-hero-table" role="table">
              <div className="dwe-hero-table-head" role="row">
                <span role="columnheader">City</span>
                <span role="columnheader">Hub</span>
                <span role="columnheader">Role</span>
                <span role="columnheader">Headcount</span>
              </div>
              <div className="dwe-hero-table-row" role="row">
                <span>City A</span>
                <span>Launch hub</span>
                <span>Delivery partners</span>
                <span>Approved qty</span>
              </div>
              <div className="dwe-hero-table-row" role="row">
                <span>City B</span>
                <span>Existing zone</span>
                <span>Riders</span>
                <span>Approved qty</span>
              </div>
              <div className="dwe-hero-table-row" role="row">
                <span>City C</span>
                <span>Replacement</span>
                <span>Associates</span>
                <span>Approved qty</span>
              </div>
            </div>
            <p>
              Structure location-level briefs before recruitment conversations —
              without inventing candidate supply.
            </p>
          </aside>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The expansion problem</p>
        <h2>A National Growth Plan Becomes Hundreds of Local Hiring Decisions.</h2>
        <p>
          Expansion strategies are often described through cities, regions and
          launch dates.
        </p>
        <p>Recruitment requires more specific information.</p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Report location</span>
            <p>Where will workers report?</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Role mix</span>
            <p>What roles are needed at each location?</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Headcount</span>
            <p>How many vacancies are approved?</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Eligibility</span>
            <p>What qualifications and work conditions apply?</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Joining date</span>
            <p>When should selected candidates join?</p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Without these details, a multi-city hiring requirement can become
            difficult to coordinate. The objective is to translate expansion
            plans into location-level recruitment briefs.
          </p>
        </aside>
      </section>

      <section className="dwe-framework-band" id="framework">
        <div className="container section dph-block">
          <p className="eyebrow">Workforce expansion framework</p>
          <h2>Plan by City. Execute by Location.</h2>
          <p className="dph-section-intro">
            This is a planning framework, not a guarantee of fulfillment.
          </p>
          <div className="dwe-framework-grid">
            {framework.map((item, index) => (
              <article key={item.stage}>
                <span>{String(index + 1).padStart(2, "0")}</span>
                <p className="dwe-framework-stage">{item.stage}</p>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="dss-scenarios-band">
        <div className="container section dph-block">
          <p className="eyebrow">Expansion scenarios</p>
          <h2>Not Every City Needs the Same Hiring Plan.</h2>
          <div className="dss-scenario-grid">
            {scenarios.map((item) => (
              <article key={item.title}>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
          <p className="dph-section-intro">
            Each scenario should be evaluated independently.
          </p>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why hyperlocal recruitment matters</p>
        <h2>City-Level Visibility Is Not Enough.</h2>
        <p>
          A company may plan to recruit 100 delivery partners across five
          cities. That total does not reveal where the actual vacancies exist.
        </p>
        <p>
          A useful recruitment plan might divide the requirement by operating
          location, role and expected joining period.
        </p>
        <p>
          GigKaro&apos;s pincode-level positioning supports this more detailed
          approach to workforce planning. The purpose is to align recruitment
          conversations with actual operating geography.
        </p>
      </section>

      <section className="container section dph-block" id="expansion-planner">
        <p className="eyebrow">Signature module</p>
        <h2>Multi-City Workforce Expansion Planner</h2>
        <p>
          Add and remove city or hub rows, validate headcount and submit a
          consolidated requirement. This planner structures employer input — it
          collects expansion requirements in one employer enquiry.
        </p>

        <div className="dss-brief panel dwe-planner">
          <div className="dss-brief-copy">
            <h3>Location matrix</h3>
            <p>
              One row per city or hub. Combined notes and totals continue into
              the enquiry form.
            </p>
          </div>
          <div
            className="dwe-planner-table"
            role="table"
            aria-label="Multi-city workforce expansion planner"
          >
            <div className="dwe-planner-head" role="row">
              <span role="columnheader">City</span>
              <span role="columnheader">Hub / reporting point</span>
              <span role="columnheader">Role</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Joining date</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="dwe-planner-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`dwe-city-${row.id}`}>
                    City {index + 1}
                  </label>
                  <input
                    id={`dwe-city-${row.id}`}
                    value={row.city}
                    onChange={(e) =>
                      updateRow(row.id, { city: e.target.value })
                    }
                    placeholder="City"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`dwe-hub-${row.id}`}>
                    Hub {index + 1}
                  </label>
                  <input
                    id={`dwe-hub-${row.id}`}
                    value={row.hub}
                    onChange={(e) =>
                      updateRow(row.id, { hub: e.target.value })
                    }
                    placeholder="Hub / store / zone"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`dwe-role-${row.id}`}>
                    Role {index + 1}
                  </label>
                  <select
                    id={`dwe-role-${row.id}`}
                    value={row.role}
                    onChange={(e) =>
                      updateRow(row.id, { role: e.target.value })
                    }
                  >
                    <option value="">Select role</option>
                    {deliveryWorkforceExpansionRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`dwe-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`dwe-count-${row.id}`}
                    type="number"
                    min={1}
                    max={10000}
                    value={row.headcount}
                    onChange={(e) =>
                      updateRow(row.id, { headcount: e.target.value })
                    }
                    placeholder="e.g. 20"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`dwe-joining-${row.id}`}>
                    Joining date {index + 1}
                  </label>
                  <input
                    id={`dwe-joining-${row.id}`}
                    type="date"
                    value={row.joiningDate}
                    onChange={(e) =>
                      updateRow(row.id, { joiningDate: e.target.value })
                    }
                  />
                </div>
                <button
                  type="button"
                  className="dwe-planner-remove"
                  aria-label={`Remove location row ${index + 1}`}
                  disabled={rows.length === 1}
                  onClick={() =>
                    setRows((prev) => prev.filter((item) => item.id !== row.id))
                  }
                >
                  <Trash2 size={16} aria-hidden />
                </button>
              </div>
            ))}
          </div>
          <div className="dwe-planner-actions">
            <button
              type="button"
              className="button button-outline"
              onClick={() => setRows((prev) => [...prev, createRow()])}
            >
              <Plus size={16} aria-hidden />
              Add city / hub
            </button>
            <button
              type="button"
              className="button button-primary"
              onClick={applyPlanner}
            >
              Continue to enquiry form
              <ArrowRight size={16} aria-hidden />
            </button>
          </div>
        </div>
      </section>

      <section className="container section dph-block" id="how-it-works">
        <p className="eyebrow">The GigKaro approach</p>
        <h2>One Expansion Plan. Location-Specific Requirements.</h2>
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
              "share_multi_city_hiring_plan",
              "#final-cta",
            )
          }
        >
          Share Your Multi-City Hiring Plan
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Who this is for</p>
        <h2>Built for Multi-Location Delivery Operators</h2>
        <ul className="hds-checklist">
          {audience.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
        <p className="dph-section-intro">
          GigKaro should not be described as guaranteeing city launches,
          managing delivery operations or providing fleet infrastructure.
        </p>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {deliveryWorkforceExpansionFaqs.map((item) => (
            <details key={item.question} name="dwe-faq">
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
            <h2>
              Expansion Is a Business Decision. Local Hiring Makes It
              Operational.
            </h2>
            <p>
              Turn your delivery expansion plan into clearly defined workforce
              requirements.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for eligibility,
              vehicle arrangements and onboarding decisions unless otherwise
              agreed.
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
            id="delivery-workforce-expansion-form"
            sourcePage={SOURCE}
            roleOptions={deliveryWorkforceExpansionRoleOptions}
            submitLabel="Discuss Multi-City Delivery Hiring"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Planning multi-city hiring?</strong>
          <small>Share a location-level expansion brief</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_expansion_cta", "#final-cta")
          }
        >
          Plan Hiring
        </a>
      </div>
    </article>
  );
}
