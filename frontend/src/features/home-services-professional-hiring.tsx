"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  Fan,
  Hammer,
  MapPinned,
  Plus,
  ShowerHead,
  Sparkles,
  Trash2,
  Users,
  Wrench,
  Zap,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  homeServicesEngagementOptions,
  homeServicesProfessionalHiringFaqs,
  homeServicesProfessionalHiringPath,
  homeServicesRoleOptions,
} from "@/data/home-services-professional-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = homeServicesProfessionalHiringPath;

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
    title: "Electricians",
    body: "For relevant residential electrical service requirements.",
    Icon: Zap,
  },
  {
    title: "Plumbers",
    body: "For household plumbing and maintenance work.",
    Icon: ShowerHead,
  },
  {
    title: "AC Service Technicians",
    body: "For applicable air-conditioning installation, servicing and repair roles.",
    Icon: Fan,
  },
  {
    title: "Appliance Repair Technicians",
    body: "For relevant domestic appliance servicing requirements.",
    Icon: Wrench,
  },
  {
    title: "Home Cleaning Professionals",
    body: "For residential cleaning services.",
    Icon: Sparkles,
  },
  {
    title: "Carpenters",
    body: "For household repair, installation and maintenance work.",
    Icon: Hammer,
  },
  {
    title: "Other Service Support Roles",
    body: "For relevant field coordination and operational positions.",
    Icon: Users,
  },
] as const;

const growthPlans = [
  {
    title: "New Service Categories",
    body: "Recruit for services the business plans to introduce.",
  },
  {
    title: "Neighborhood Expansion",
    body: "Explore professionals for additional service areas.",
  },
  {
    title: "City Launches",
    body: "Define initial workforce requirements for a new market.",
  },
  {
    title: "Replacement Requirements",
    body: "Address vacancies within existing service operations.",
  },
  {
    title: "Multi-City Service Networks",
    body: "Organize hiring needs across several locations.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Share the service category.",
    body: "Identify the work professionals will perform.",
  },
  {
    n: "02",
    title: "Define locations and headcount.",
    body: "Specify operating areas and vacancies.",
  },
  {
    n: "03",
    title: "Confirm eligibility.",
    body: "Provide qualifications, experience and relevant conditions.",
  },
  {
    n: "04",
    title: "Explore recruitment channels.",
    body: "GigKaro assesses suitable candidate sourcing opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The business verifies skills, documentation and suitability.",
  },
] as const;

const relatedLinks = [
  {
    label: "Home Maintenance Workforce",
    href: "/home-maintenance-workforce/",
  },
  { label: "AC Technician Hiring", href: "/ac-technician-hiring/" },
  { label: "Electrician Recruitment", href: "/electrician-recruitment/" },
  { label: "Plumber Hiring", href: "/plumber-hiring/" },
  {
    label: "Appliance Repair Technician Hiring",
    href: "/appliance-repair-technician-hiring/",
  },
  { label: "Carpenter Hiring", href: "/carpenter-hiring/" },
  { label: "Home Cleaning Staff Hiring", href: "/home-cleaning-staff-hiring/" },
  {
    label: "Pest Control Technician Hiring",
    href: "/pest-control-technician-hiring/",
  },
  {
    label: "Home Services Workforce Expansion",
    href: "/home-services-workforce-expansion/",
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

export function HomeServicesProfessionalHiringPage() {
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
        return `Area ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      city: primary.city.trim(),
      areaPincode: primary.operatingArea.trim(),
      role: primary.serviceCategory || homeServicesRoleOptions[0],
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
    trackEmployerCta(SOURCE, "service_hiring_builder_continue", "#final-cta");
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
            {relatedLinks.slice(0, 4).map((link) => (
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
              items={[{ label: "Home Services Professional Hiring" }]}
            />
            <p className="eyebrow">HOME SERVICES WORKFORCE RECRUITMENT</p>
            <h1>Your Next Service Area Needs Someone Who Can Show Up.</h1>
            <p className="dss-lead">
              A home-services business can make booking simple through
              technology.
            </p>
            <p>
              But the service itself still depends on a professional reaching
              the customer&apos;s location with the appropriate skills.
            </p>
            <p>
              As service businesses expand, they need to identify suitable
              professionals across neighborhoods, cities and service categories.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for
              home-services and field-service professionals.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_home_services_professionals",
                    "#final-cta",
                  )
                }
              >
                Hire Home Services Professionals
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#categories"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_service_categories",
                    "#categories",
                  )
                }
              >
                Explore Service Categories
              </a>
            </div>
            <p className="dph-support-line">
              Local recruitment | Service-category requirements | Multi-location
              hiring
            </p>
          </div>
          <div className="hsp-hero-media">
            <figure className="hsp-hero-visual hsp-hero-visual--portrait">
              <img
                src="/images/hiring/home-services-professional-hiring.jpg"
                alt="Indian home-service professional working in a residential setting"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                Home-service professionals for neighbourhood work areas.
              </figcaption>
            </figure>
            <aside
              className="hsp-hero-panel"
              aria-label="Restrained service-category interface"
            >
              <p className="eyebrow">Service brief</p>
              <strong>Category · area · joining</strong>
              <dl>
                <div>
                  <dt>Category</dt>
                  <dd>Electrician / plumber / technician</dd>
                </div>
                <div>
                  <dt>Area</dt>
                  <dd>Neighborhood / operating zone</dd>
                </div>
                <div>
                  <dt>Focus</dt>
                  <dd>Skills · eligibility · headcount</dd>
                </div>
              </dl>
              <p>
                Define location, roles and eligibility for your hiring brief.
              </p>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The service marketplace reality</p>
        <h2>
          A Booking Platform Cannot Deliver a Service Without the Professional.
        </h2>
        <p>
          A home-services business may invest in technology, customer
          acquisition and geographic expansion.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">People deliver</span>
            <p>
              Yet every completed service still requires a person with the
              relevant skills and availability.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Category fit</span>
            <p>
              Different service categories have different recruitment
              requirements. An electrician needs different qualifications from a
              cleaning professional. An appliance technician may require
              equipment-specific experience. A beauty professional may need
              practical service skills and relevant training.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Recruitment must therefore begin with the service category and
            actual operating location.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Professional categories</p>
          <h2>The Workforce Behind Home Services</h2>
          <p className="dph-section-intro">
            Technical, electrical and safety-sensitive activities require
            appropriate qualifications, training and authorization.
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
          <p className="eyebrow">The hyperlocal challenge</p>
          <h2>Service Coverage Is Local. Recruitment Must Reflect That.</h2>
          <p>
            A service platform may operate across an entire city, but customer
            appointments take place in specific neighborhoods.
          </p>
          <p>
            The relevant recruitment requirement may depend on where
            professionals report, the areas they serve and the work involved.
          </p>
          <p>
            GigKaro&apos;s pincode-level approach helps employers describe these
            needs more precisely. Businesses can define professional categories,
            operating areas, headcount and expected joining requirements.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="hiring-builder">
        <p className="eyebrow">Signature module</p>
        <h2>Service Professional Hiring Builder</h2>
        <p>
          Add multiple service categories and operating areas in one enquiry.
          This module structures the brief — it does not display professional
          availability.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Multi-area hiring requirement
            </h3>
            <p>
              One row per service category and operating area. Totals feed the
              enquiry form.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="Service professional hiring builder"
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
                  <label className="sr-only" htmlFor={`hsp-cat-${row.id}`}>
                    Service category {index + 1}
                  </label>
                  <select
                    id={`hsp-cat-${row.id}`}
                    value={row.serviceCategory}
                    onChange={(e) =>
                      updateRow(row.id, { serviceCategory: e.target.value })
                    }
                  >
                    <option value="">Select category</option>
                    {homeServicesRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hsp-city-${row.id}`}>
                    City {index + 1}
                  </label>
                  <input
                    id={`hsp-city-${row.id}`}
                    value={row.city}
                    onChange={(e) =>
                      updateRow(row.id, { city: e.target.value })
                    }
                    placeholder="City"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hsp-area-${row.id}`}>
                    Operating area {index + 1}
                  </label>
                  <input
                    id={`hsp-area-${row.id}`}
                    value={row.operatingArea}
                    onChange={(e) =>
                      updateRow(row.id, { operatingArea: e.target.value })
                    }
                    placeholder="Neighborhood / pincode"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hsp-count-${row.id}`}>
                    Required professionals {index + 1}
                  </label>
                  <input
                    id={`hsp-count-${row.id}`}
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
                  <label className="sr-only" htmlFor={`hsp-qual-${row.id}`}>
                    Essential qualifications {index + 1}
                  </label>
                  <input
                    id={`hsp-qual-${row.id}`}
                    value={row.qualifications}
                    onChange={(e) =>
                      updateRow(row.id, { qualifications: e.target.value })
                    }
                    placeholder="Licenses / training"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hsp-exp-${row.id}`}>
                    Experience requirements {index + 1}
                  </label>
                  <input
                    id={`hsp-exp-${row.id}`}
                    value={row.experience}
                    onChange={(e) =>
                      updateRow(row.id, { experience: e.target.value })
                    }
                    placeholder="e.g. 2+ years"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hsp-eng-${row.id}`}>
                    Engagement model {index + 1}
                  </label>
                  <select
                    id={`hsp-eng-${row.id}`}
                    value={row.engagement}
                    onChange={(e) =>
                      updateRow(row.id, { engagement: e.target.value })
                    }
                  >
                    <option value="">Select model</option>
                    {homeServicesEngagementOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hsp-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`hsp-join-${row.id}`}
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
              Add service area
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
          <p className="eyebrow">Growing a service network</p>
          <h2>Different Growth Plans Need Different Professionals.</h2>
          <div className="dss-scenario-grid">
            {growthPlans.map((item) => (
              <article key={item.title}>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
          <p className="dph-section-intro">
            The employer must determine the required skill and service quality
            standards.
          </p>
        </div>
      </section>

      <section className="dph-process-band" id="how-it-works">
        <div className="container section dph-block">
          <p className="eyebrow">How GigKaro works</p>
          <h2>From Service Category to Employer Evaluation</h2>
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
                "share_home_services_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Home Services Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Local Professional Networks Start With Local Recruitment.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro&apos;s focus on hyperlocal frontline and gig hiring aligns
            with the distributed nature of home-services businesses.
          </li>
          <li>
            The objective is to connect clearly defined professional
            requirements with relevant local recruitment opportunities.
          </li>
          <li>
            GigKaro should not be presented as certifying professionals,
            managing customer appointments or guaranteeing service quality
            unless those capabilities are independently verified.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {homeServicesProfessionalHiringFaqs.map((item) => (
            <details key={item.question} name="hsp-faq">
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
            <h2>Every Service Experience Begins With the Right Professional.</h2>
            <p>
              Tell GigKaro what services you offer and where you need people.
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
            id="home-services-professional-hiring-form"
            sourcePage={SOURCE}
            roleOptions={homeServicesRoleOptions}
            submitLabel="Build Your Home Services Workforce"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need home-services professionals?</strong>
          <small>Share category and operating area</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_home_services_cta", "#final-cta")
          }
        >
          Hire Professionals
        </a>
      </div>
    </article>
  );
}
