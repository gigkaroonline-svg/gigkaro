"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  Hammer,
  Heart,
  Map,
  Plus,
  ShowerHead,
  Sparkles,
  Trash2,
  Wrench,
  Zap,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  homeServicesWorkforceExpansionFaqs,
  homeServicesWorkforceExpansionPath,
  homeServicesWorkforceExpansionRoleOptions,
} from "@/data/home-services-workforce-expansion";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = homeServicesWorkforceExpansionPath;

type ExpansionRow = {
  id: string;
  city: string;
  serviceCategory: string;
  operatingArea: string;
  headcount: string;
  joiningDate: string;
};

const framework = [
  {
    stage: "Stage 1",
    title: "Select Markets",
    body: "Identify cities and operating areas.",
  },
  {
    stage: "Stage 2",
    title: "Define Service Categories",
    body: "Clarify which services will be offered.",
  },
  {
    stage: "Stage 3",
    title: "Establish Eligibility",
    body: "Specify qualifications and experience by category.",
  },
  {
    stage: "Stage 4",
    title: "Set Hiring Volumes",
    body: "Assign approved headcount to each location and role.",
  },
  {
    stage: "Stage 5",
    title: "Confirm Joining Plans",
    body: "Record expected dates and engagement conditions.",
  },
  {
    stage: "Stage 6",
    title: "Review Recruitment Options",
    body: "Assess candidate sourcing opportunities for the specific requirements.",
  },
] as const;

const categories = [
  {
    title: "Electrical Services",
    body: "Relevant qualified electrical personnel.",
    Icon: Zap,
  },
  {
    title: "Plumbing Services",
    body: "Professionals with suitable plumbing experience.",
    Icon: ShowerHead,
  },
  {
    title: "Appliance Services",
    body: "Equipment-specific service technicians.",
    Icon: Wrench,
  },
  {
    title: "Home Cleaning",
    body: "Residential cleaning professionals.",
    Icon: Sparkles,
  },
  {
    title: "Carpentry and Installation",
    body: "Appropriate skilled trade personnel.",
    Icon: Hammer,
  },
  {
    title: "Beauty and Wellness",
    body: "Relevant personal care professionals.",
    Icon: Heart,
  },
] as const;

const useCases = [
  {
    title: "New City Launches",
    body: "Initial professional recruitment requirements.",
  },
  {
    title: "Service Category Expansion",
    body: "Additional skills required within an existing market.",
  },
  {
    title: "Neighborhood Expansion",
    body: "Professional requirements for new service zones.",
  },
  {
    title: "Replacement Recruitment",
    body: "Vacancies across established operations.",
  },
  {
    title: "Multi-City Workforce Planning",
    body: "Consolidated hiring briefs with location-level detail.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Share the expansion footprint.",
    body: "Identify cities and operating areas.",
  },
  {
    n: "02",
    title: "Define professional categories.",
    body: "Specify roles, qualifications and experience.",
  },
  {
    n: "03",
    title: "Confirm headcount and timing.",
    body: "Provide location-specific workforce requirements.",
  },
  {
    n: "04",
    title: "Explore recruitment channels.",
    body: "GigKaro assesses relevant candidate sourcing opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer selection.",
    body: "The business evaluates professional suitability and confirms joining.",
  },
] as const;

const relatedLinks = [
  {
    label: "Home Services Professional Hiring",
    href: "/home-services-professional-hiring/",
  },
  {
    label: "Home Maintenance Workforce",
    href: "/home-maintenance-workforce/",
  },
  {
    label: "Beauty Professional Recruitment",
    href: "/beauty-professional-hiring/",
  },
  {
    label: "Multi-City Workforce Hiring",
    href: "/delivery-workforce-expansion/",
  },
] as const;

function createRow(): ExpansionRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
    city: "",
    serviceCategory: "",
    operatingArea: "",
    headcount: "",
    joiningDate: "",
  };
}

export function HomeServicesWorkforceExpansionPage() {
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
        row.serviceCategory ||
        row.operatingArea.trim() ||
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
        row.operatingArea.trim()
          ? `area ${row.operatingArea.trim()}`
          : null,
        row.serviceCategory || "Category TBD",
        row.headcount.trim()
          ? `${row.headcount.trim()} professionals`
          : null,
        row.joiningDate ? `joining ${row.joiningDate}` : null,
      ].filter(Boolean);
      return parts.join(" · ");
    });

    setDraft({
      city: first?.city.trim() || "",
      areaPincode:
        first?.operatingArea.trim() || first?.city.trim() || "",
      role: first?.serviceCategory || "",
      headcount: total > 0 ? String(total) : first?.headcount.trim() || "",
      joiningDate: first?.joiningDate || "",
      additionalRequirements: planLines.length
        ? `Service expansion planner:\n${planLines.join("\n")}`
        : "",
      eligibility:
        "Multi-city home-services expansion hiring. Location-level categories and headcount listed in additional notes.",
    });
    trackEmployerCta(SOURCE, "service_expansion_planner_continue", "#final-cta");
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
            <Breadcrumb
              items={[{ label: "Home Services Workforce Expansion" }]}
            />
            <p className="eyebrow">SERVICE MARKETPLACE EXPANSION</p>
            <h1>
              Your App Can Enter a New City Overnight. Your Workforce Cannot.
            </h1>
            <p className="dss-lead">
              Adding a city to a service platform is a product decision.
            </p>
            <p>
              Building the professional network required to serve that city is
              an operational challenge.
            </p>
            <p>
              Each market needs suitable professionals across the service
              categories a business plans to offer.
            </p>
            <p>
              GigKaro helps home-services businesses explore location-specific
              recruitment as they plan expansion across cities and
              neighborhoods.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "plan_service_workforce_expansion",
                    "#final-cta",
                  )
                }
              >
                Plan Your Service Workforce Expansion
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
            className="dwe-hero-panel dwe-hero-panel-live"
            aria-label="Interactive service expansion planning interface"
          >
            <div className="dwe-hero-panel-head">
              <Map size={16} aria-hidden />
              <div>
                <strong>Service expansion planner</strong>
                <span>
                  Add cities and categories to build your expansion hiring brief.
                </span>
              </div>
            </div>
            <div
              className="dwe-hero-table dwe-hero-table-live"
              role="table"
              aria-label="Service expansion planner"
            >
              <div className="dwe-hero-table-head" role="row">
                <span role="columnheader">City</span>
                <span role="columnheader">Service Category</span>
                <span role="columnheader">Operating Area</span>
                <span role="columnheader">Professionals Required</span>
                <span role="columnheader" className="sr-only">
                  Remove
                </span>
              </div>
              {rows.map((row, index) => (
                <div
                  className="dwe-hero-table-row dwe-hero-table-row-live"
                  role="row"
                  key={row.id}
                >
                  <div className="form-field" role="cell">
                    <label className="sr-only" htmlFor={`hswe-hero-city-${row.id}`}>
                      City {index + 1}
                    </label>
                    <input
                      id={`hswe-hero-city-${row.id}`}
                      value={row.city}
                      onChange={(e) =>
                        updateRow(row.id, { city: e.target.value })
                      }
                      placeholder="City"
                    />
                  </div>
                  <div className="form-field" role="cell">
                    <label className="sr-only" htmlFor={`hswe-hero-cat-${row.id}`}>
                      Service category {index + 1}
                    </label>
                    <select
                      id={`hswe-hero-cat-${row.id}`}
                      value={row.serviceCategory}
                      onChange={(e) =>
                        updateRow(row.id, { serviceCategory: e.target.value })
                      }
                    >
                      <option value="">Select category</option>
                      {homeServicesWorkforceExpansionRoleOptions.map(
                        (role) => (
                          <option key={role} value={role}>
                            {role}
                          </option>
                        ),
                      )}
                    </select>
                  </div>
                  <div className="form-field" role="cell">
                    <label className="sr-only" htmlFor={`hswe-hero-area-${row.id}`}>
                      Operating area {index + 1}
                    </label>
                    <input
                      id={`hswe-hero-area-${row.id}`}
                      value={row.operatingArea}
                      onChange={(e) =>
                        updateRow(row.id, { operatingArea: e.target.value })
                      }
                      placeholder="Neighborhood / zone"
                    />
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`hswe-hero-count-${row.id}`}
                    >
                      Professionals required {index + 1}
                    </label>
                    <input
                      id={`hswe-hero-count-${row.id}`}
                      type="number"
                      min={1}
                      max={10000}
                      value={row.headcount}
                      onChange={(e) =>
                        updateRow(row.id, { headcount: e.target.value })
                      }
                      placeholder="Qty"
                    />
                  </div>
                  <button
                    type="button"
                    className="dwe-hero-row-remove"
                    aria-label={`Remove location row ${index + 1}`}
                    disabled={rows.length === 1}
                    onClick={() =>
                      setRows((prev) =>
                        prev.filter((item) => item.id !== row.id),
                      )
                    }
                  >
                    <Trash2 size={14} aria-hidden />
                  </button>
                </div>
              ))}
            </div>
            <div className="dwe-hero-panel-actions">
              <button
                type="button"
                className="button button-outline"
                onClick={() => {
                  setRows((prev) => [...prev, createRow()]);
                  trackEmployerCta(SOURCE, "hero_planner_add_row");
                }}
              >
                <Plus size={15} aria-hidden />
                Add row
              </button>
              <button
                type="button"
                className="button button-primary"
                onClick={applyPlanner}
              >
                Continue to enquiry
                <ArrowRight size={15} aria-hidden />
              </button>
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
        <h2>A New City Is Not One Hiring Requirement.</h2>
        <p>
          A home-services business may launch electrical repairs, plumbing,
          appliance servicing and cleaning in the same market.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Skill categories</span>
            <p>Each category requires different professional skills.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Local conditions</span>
            <p>Each neighborhood may have different operating conditions.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Beyond headcount</span>
            <p>
              A single city-level headcount cannot fully describe these needs.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Recruitment planning should separate locations, categories,
            qualifications and joining schedules. The objective is to translate
            an expansion strategy into clear workforce requirements.
          </p>
        </aside>
      </section>

      <section className="dwe-framework-band" id="framework">
        <div className="container section dph-block">
          <p className="eyebrow">The service expansion framework</p>
          <h2>From Market Selection to Professional Requirements</h2>
          <p className="dph-section-intro">
            This framework supports planning; it does not guarantee workforce
            availability or city launch readiness.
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

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Hiring across service categories</p>
          <h2>One Platform. Multiple Professional Networks.</h2>
          <p className="dph-section-intro">
            Different categories require separate screening and eligibility
            criteria.
          </p>
          <div className="dss-role-grid">
            {categories.map(({ title, body, Icon }) => (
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

      <section className="container section dph-block">
        <p className="eyebrow">The hyperlocal dimension</p>
        <h2>A City Launch Is Executed Neighborhood by Neighborhood.</h2>
        <p>
          A service business may advertise coverage across a city.
        </p>
        <p>
          Actual service fulfillment depends on professionals operating within
          its service areas.
        </p>
        <p>
          GigKaro&apos;s pincode-level positioning supports a more granular
          recruitment brief. Businesses can describe professional requirements
          by city, neighborhood, category and expected headcount.
        </p>
      </section>

      <section className="container section dph-block" id="expansion-planner">
        <p className="eyebrow">Signature module</p>
        <h2>Service Expansion Planner</h2>
        <p>
          Add multiple cities, service categories, areas and headcounts in one
          enquiry.
        </p>

        <div className="dss-brief panel dwe-planner">
          <div className="dss-brief-copy">
            <h3>Location and category matrix</h3>
            <p>
              One row per city, category and area. Combined notes and totals
              continue into the enquiry form.
            </p>
          </div>
          <div
            className="dwe-planner-table"
            role="table"
            aria-label="Service expansion planner"
          >
            <div className="dwe-planner-head" role="row">
              <span role="columnheader">City</span>
              <span role="columnheader">Service category</span>
              <span role="columnheader">Operating area</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Joining date</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="dwe-planner-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hswe-city-${row.id}`}>
                    City {index + 1}
                  </label>
                  <input
                    id={`hswe-city-${row.id}`}
                    value={row.city}
                    onChange={(e) =>
                      updateRow(row.id, { city: e.target.value })
                    }
                    placeholder="City"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hswe-cat-${row.id}`}>
                    Service category {index + 1}
                  </label>
                  <select
                    id={`hswe-cat-${row.id}`}
                    value={row.serviceCategory}
                    onChange={(e) =>
                      updateRow(row.id, { serviceCategory: e.target.value })
                    }
                  >
                    <option value="">Select category</option>
                    {homeServicesWorkforceExpansionRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hswe-area-${row.id}`}>
                    Operating area {index + 1}
                  </label>
                  <input
                    id={`hswe-area-${row.id}`}
                    value={row.operatingArea}
                    onChange={(e) =>
                      updateRow(row.id, { operatingArea: e.target.value })
                    }
                    placeholder="Neighborhood / zone"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hswe-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`hswe-count-${row.id}`}
                    type="number"
                    min={1}
                    max={10000}
                    value={row.headcount}
                    onChange={(e) =>
                      updateRow(row.id, { headcount: e.target.value })
                    }
                    placeholder="e.g. 10"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hswe-joining-${row.id}`}>
                    Joining date {index + 1}
                  </label>
                  <input
                    id={`hswe-joining-${row.id}`}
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
              Add city / category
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

      <section className="dss-scenarios-band">
        <div className="container section dph-block">
          <p className="eyebrow">Business use cases</p>
          <h2>Expansion Plans Need Location-Specific Hiring Briefs.</h2>
          <div className="dss-scenario-grid">
            {useCases.map((item) => (
              <article key={item.title}>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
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
              "share_expansion_hiring_plan",
              "#final-cta",
            )
          }
        >
          Share Your Expansion Hiring Plan
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Nationwide Ambition. Local Recruitment Requirements.</h2>
        <p>
          GigKaro&apos;s hyperlocal workforce positioning aligns with the
          operating reality of distributed service marketplaces.
        </p>
        <p>
          The objective is to help businesses organize professional recruitment
          around real locations and service categories.
        </p>
        <p>
          GigKaro should not claim to manage city launches, certify
          professionals or guarantee service availability.
        </p>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {homeServicesWorkforceExpansionFaqs.map((item) => (
            <details key={item.question} name="hswe-faq">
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
              Your Next Market Needs a Workforce Plan Before It Needs a Launch
              Date.
            </h2>
            <p>
              Turn expansion priorities into location-specific professional
              recruitment requirements.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for eligibility,
              suitability and onboarding decisions unless otherwise agreed.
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
            id="home-services-workforce-expansion-form"
            sourcePage={SOURCE}
            roleOptions={homeServicesWorkforceExpansionRoleOptions}
            submitLabel="Discuss Multi-City Service Hiring"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Planning multi-city service hiring?</strong>
          <small>Share a location-level expansion brief</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_service_expansion_cta", "#final-cta")
          }
        >
          Plan Hiring
        </a>
      </div>
    </article>
  );
}
