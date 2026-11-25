"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  Hammer,
  MapPinned,
  Plus,
  ShowerHead,
  Trash2,
  Users,
  Wrench,
  Zap,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  homeMaintenanceEngagementOptions,
  homeMaintenanceRoleOptions,
  homeMaintenanceWorkforceFaqs,
  homeMaintenanceWorkforcePath,
} from "@/data/home-maintenance-workforce";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = homeMaintenanceWorkforcePath;

type BuilderRow = {
  id: string;
  serviceCategory: string;
  city: string;
  operatingArea: string;
  headcount: string;
  qualifications: string;
  experience: string;
  engagement: string;
  joiningDate: string;
};

const categories = [
  {
    title: "Electrical Service Personnel",
    body: "For appropriate residential electrical maintenance responsibilities.",
    Icon: Zap,
  },
  {
    title: "Plumbing Professionals",
    body: "For relevant plumbing maintenance and repair tasks.",
    Icon: ShowerHead,
  },
  {
    title: "Appliance Service Technicians",
    body: "For equipment-specific servicing and repair requirements.",
    Icon: Wrench,
  },
  {
    title: "Carpentry Professionals",
    body: "For relevant furniture, fixture and woodwork maintenance.",
    Icon: Hammer,
  },
  {
    title: "General Maintenance Assistants",
    body: "For suitable non-specialist support activities.",
    Icon: ClipboardList,
  },
  {
    title: "Field-Service Coordinators",
    body: "For relevant scheduling and operational assistance.",
    Icon: Users,
  },
] as const;

const heroServicePanel = [
  "Electrical",
  "Plumbing",
  "Appliance Repair",
  "General Maintenance",
] as const;

const useCases = [
  {
    title: "Home-Services Platforms",
    body: "Professional recruitment across service categories.",
  },
  {
    title: "Property Maintenance Companies",
    body: "Hiring for relevant repair and maintenance requirements.",
  },
  {
    title: "Residential Facility Operators",
    body: "Recruitment for suitable maintenance support roles.",
  },
  {
    title: "Multi-City Service Businesses",
    body: "Location-specific workforce requirements.",
  },
  {
    title: "New Service Category Launches",
    body: "Recruitment planning for additional offerings.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the maintenance category.",
    body: "Describe the work professionals will perform.",
  },
  {
    n: "02",
    title: "Confirm technical requirements.",
    body: "Specify qualifications, experience and mandatory authorization.",
  },
  {
    n: "03",
    title: "Share locations and headcount.",
    body: "Identify service areas and required professionals.",
  },
  {
    n: "04",
    title: "Explore recruitment channels.",
    body: "GigKaro assesses suitable candidate sourcing opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The business verifies competence and suitability.",
  },
] as const;

const relatedLinks = [
  {
    label: "Home Services Professional Hiring",
    href: "/home-services-professional-hiring/",
  },
  { label: "Electrician Recruitment", href: "/electrician-recruitment/" },
  { label: "Plumber Hiring", href: "/plumber-hiring/" },
  {
    label: "Appliance Repair Technician Hiring",
    href: "/appliance-repair-technician-hiring/",
  },
] as const;

function newRow(): BuilderRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    serviceCategory: "",
    city: "",
    operatingArea: "",
    headcount: "",
    qualifications: "",
    experience: "",
    engagement: "",
    joiningDate: "",
  };
}

export function HomeMaintenanceWorkforcePage() {
  const [rows, setRows] = useState<BuilderRow[]>([newRow()]);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function updateRow(id: string, patch: Partial<BuilderRow>) {
    setRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function applyBuilder() {
    const filled = rows.filter(
      (row) =>
        row.serviceCategory ||
        row.city.trim() ||
        row.operatingArea.trim() ||
        row.headcount.trim(),
    );
    const primary = filled[0] || rows[0];
    const totalHeadcount = filled.reduce((sum, row) => {
      const n = Number(row.headcount);
      return sum + (Number.isFinite(n) ? n : 0);
    }, 0);

    const additional = filled
      .map((row, index) => {
        const parts = [
          row.serviceCategory || "Service category TBD",
          [row.city, row.operatingArea].filter(Boolean).join(" / ") ||
            "Location TBD",
          row.headcount ? `${row.headcount} professionals` : null,
          row.qualifications ? `Qualifications: ${row.qualifications}` : null,
          row.experience ? `Experience: ${row.experience}` : null,
          row.engagement ? `Engagement: ${row.engagement}` : null,
          row.joiningDate ? `Joining: ${row.joiningDate}` : null,
        ].filter(Boolean);
        return `Trade ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      city: primary.city.trim(),
      areaPincode: primary.operatingArea.trim(),
      role: primary.serviceCategory || homeMaintenanceRoleOptions[0],
      headcount:
        totalHeadcount > 0 ? String(totalHeadcount) : primary.headcount.trim(),
      joiningDate: primary.joiningDate,
      eligibility: [
        primary.qualifications
          ? `Qualifications: ${primary.qualifications}`
          : null,
        primary.experience ? `Experience: ${primary.experience}` : null,
        primary.engagement ? `Engagement: ${primary.engagement}` : null,
      ]
        .filter(Boolean)
        .join(" · "),
      additionalRequirements: additional,
    });
    trackEmployerCta(
      SOURCE,
      "maintenance_workforce_builder_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="hsp-page">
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

      <section className="hsp-hero">
        <div className="container hsp-hero-grid">
          <div>
            <Breadcrumb
              items={[{ label: "Home Maintenance Workforce Hiring" }]}
            />
            <p className="eyebrow">HOME MAINTENANCE WORKFORCE</p>
            <h1>
              Every Home Needs Maintenance. Every Service Business Needs the
              People Behind It.
            </h1>
            <p className="dss-lead">
              A home maintenance business can organize appointments, service
              requests and customer communication through technology.
            </p>
            <p>
              But the actual work still depends on professionals who can reach
              the location and perform the required task.
            </p>
            <p>
              Electrical repairs, plumbing maintenance, appliance servicing and
              general home repair involve different skills and operating
              requirements.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for home
              maintenance and field-service workforce needs.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_home_maintenance_professionals",
                    "#final-cta",
                  )
                }
              >
                Hire Home Maintenance Professionals
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#categories"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_maintenance_roles",
                    "#categories",
                  )
                }
              >
                Explore Maintenance Roles
              </a>
            </div>
            <p className="dph-support-line">
              Trade-specific requirements | Local recruitment | Multi-location
              hiring
            </p>
          </div>
          <div className="hsp-hero-media">
            <figure className="hsp-hero-visual hsp-hero-visual--portrait">
              <img
                src="/images/hiring/home-maintenance-workforce.jpg"
                alt="Indian maintenance professional working in a residential environment"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                Residential maintenance professionals for local service areas.
              </figcaption>
            </figure>
            <aside
              className="hsp-hero-panel"
              aria-label="Home maintenance service categories"
            >
              <p className="eyebrow">Service categories</p>
              <strong>Trade · area · joining</strong>
              <dl>
                {heroServicePanel.map((label) => (
                  <div key={label}>
                    <dt>Category</dt>
                    <dd>{label}</dd>
                  </div>
                ))}
              </dl>
              <p>
                Define location, roles and eligibility for your hiring brief.
              </p>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The operating reality</p>
        <h2>
          A Maintenance Request Is Only Resolved When the Right Professional
          Does the Work.
        </h2>
        <p>
          Different maintenance requests require different qualifications.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Electrical</span>
            <p>
              An electrical issue cannot be treated like a general housekeeping
              task.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Appliances</span>
            <p>
              An appliance repair may require equipment-specific technical
              knowledge.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Plumbing</span>
            <p>
              A plumbing problem may require experience with particular fixtures
              or systems.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Clear briefs</span>
            <p>
              Businesses must define the work and determine the required
              competence before recruiting.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            The challenge becomes more complex when a service company operates
            across several neighborhoods or cities.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Workforce categories</p>
          <h2>The Professionals Behind Home Maintenance</h2>
          <p className="dph-section-intro">
            Employers must verify technical eligibility and ensure that
            safety-sensitive work is performed by appropriately qualified and
            authorized personnel.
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

      <section className="hsp-location-band">
        <div className="container section dph-block">
          <p className="eyebrow">Location-based service networks</p>
          <h2>
            Maintenance Happens at an Address. Recruitment Should Start There.
          </h2>
          <p>
            Home maintenance companies often serve customers across different
            neighborhoods.
          </p>
          <p>
            The relevant hiring requirement may depend on the reporting
            location, service area, trade category and expected travel
            conditions.
          </p>
          <p>
            GigKaro&apos;s pincode-level approach helps employers describe
            recruitment requirements in these terms.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="hiring-builder">
        <p className="eyebrow">Signature module</p>
        <h2>Maintenance Workforce Builder</h2>
        <p>
          Add multiple service categories and operating areas in one enquiry.
          This module structures the brief — it does not display professional
          availability.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Multi-trade hiring requirement
            </h3>
            <p>
              One row per service category and operating area. Totals feed the
              enquiry form.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="Maintenance workforce hiring builder"
          >
            <div className="hsp-builder-head" role="row">
              <span role="columnheader">Service category</span>
              <span role="columnheader">City</span>
              <span role="columnheader">Operating area</span>
              <span role="columnheader">Professionals</span>
              <span role="columnheader">Qualifications</span>
              <span role="columnheader">Experience</span>
              <span role="columnheader">Engagement</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="hsp-builder-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hmw-cat-${row.id}`}>
                    Service category {index + 1}
                  </label>
                  <select
                    id={`hmw-cat-${row.id}`}
                    value={row.serviceCategory}
                    onChange={(e) =>
                      updateRow(row.id, { serviceCategory: e.target.value })
                    }
                  >
                    <option value="">Select category</option>
                    {homeMaintenanceRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hmw-city-${row.id}`}>
                    City {index + 1}
                  </label>
                  <input
                    id={`hmw-city-${row.id}`}
                    value={row.city}
                    onChange={(e) =>
                      updateRow(row.id, { city: e.target.value })
                    }
                    placeholder="City"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hmw-area-${row.id}`}>
                    Operating area {index + 1}
                  </label>
                  <input
                    id={`hmw-area-${row.id}`}
                    value={row.operatingArea}
                    onChange={(e) =>
                      updateRow(row.id, { operatingArea: e.target.value })
                    }
                    placeholder="Neighborhood / pincode"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hmw-count-${row.id}`}>
                    Required professionals {index + 1}
                  </label>
                  <input
                    id={`hmw-count-${row.id}`}
                    type="number"
                    min={1}
                    max={10000}
                    value={row.headcount}
                    onChange={(e) =>
                      updateRow(row.id, { headcount: e.target.value })
                    }
                    placeholder="e.g. 5"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hmw-qual-${row.id}`}>
                    Experience and qualifications {index + 1}
                  </label>
                  <input
                    id={`hmw-qual-${row.id}`}
                    value={row.qualifications}
                    onChange={(e) =>
                      updateRow(row.id, { qualifications: e.target.value })
                    }
                    placeholder="Licenses / training"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hmw-exp-${row.id}`}>
                    Experience requirements {index + 1}
                  </label>
                  <input
                    id={`hmw-exp-${row.id}`}
                    value={row.experience}
                    onChange={(e) =>
                      updateRow(row.id, { experience: e.target.value })
                    }
                    placeholder="e.g. 2+ years"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hmw-eng-${row.id}`}>
                    Engagement model {index + 1}
                  </label>
                  <select
                    id={`hmw-eng-${row.id}`}
                    value={row.engagement}
                    onChange={(e) =>
                      updateRow(row.id, { engagement: e.target.value })
                    }
                  >
                    <option value="">Select model</option>
                    {homeMaintenanceEngagementOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hmw-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`hmw-join-${row.id}`}
                    type="date"
                    value={row.joiningDate}
                    onChange={(e) =>
                      updateRow(row.id, { joiningDate: e.target.value })
                    }
                  />
                </div>
                <button
                  type="button"
                  className="hsp-builder-remove"
                  role="cell"
                  aria-label={`Remove row ${index + 1}`}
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
          <div className="hsp-builder-actions">
            <button
              type="button"
              className="button button-outline"
              onClick={() => setRows((prev) => [...prev, newRow()])}
            >
              <Plus size={16} aria-hidden />
              Add service category
            </button>
            <button
              type="button"
              className="button button-primary"
              onClick={applyBuilder}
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
          <h2>Workforce Requirements Across Maintenance Businesses</h2>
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

      <section className="dph-process-band" id="how-it-works">
        <div className="container section dph-block">
          <p className="eyebrow">How GigKaro works</p>
          <h2>From Maintenance Category to Employer Evaluation</h2>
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
                "share_maintenance_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Maintenance Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Hyperlocal Recruitment for Real-World Service Operations.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro focuses on local gig and frontline workforce requirements.
          </li>
          <li>
            For home maintenance businesses, that means recruitment discussions
            organized around trade categories and actual service areas.
          </li>
          <li>
            The objective is to support relevant candidate sourcing for clearly
            defined roles.
          </li>
          <li>
            GigKaro should not be presented as certifying professionals,
            managing customer appointments or guaranteeing technical
            qualification unless those capabilities are independently verified.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {homeMaintenanceWorkforceFaqs.map((item) => (
            <details key={item.question} name="hmw-faq">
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
            <h2>Build the Workforce Behind Every Maintenance Request.</h2>
            <p>
              Tell GigKaro which professionals your business needs and where
              they are required.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for professional
              suitability, compliance and onboarding unless otherwise agreed.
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
            id="home-maintenance-workforce-form"
            sourcePage={SOURCE}
            roleOptions={homeMaintenanceRoleOptions}
            submitLabel="Start Home Maintenance Recruitment"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need maintenance professionals?</strong>
          <small>Share trade and operating area</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_maintenance_cta", "#final-cta")
          }
        >
          Start Recruitment
        </a>
      </div>
    </article>
  );
}
