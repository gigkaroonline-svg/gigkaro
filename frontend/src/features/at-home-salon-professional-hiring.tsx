"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  Hand,
  Heart,
  MapPinned,
  Plus,
  Scissors,
  Sparkles,
  Trash2,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  atHomeSalonEngagementOptions,
  atHomeSalonProfessionalHiringFaqs,
  atHomeSalonProfessionalHiringPath,
  atHomeSalonRoleOptions,
} from "@/data/at-home-salon-professional-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = atHomeSalonProfessionalHiringPath;

type BuilderRow = {
  id: string;
  serviceCategory: string;
  city: string;
  operatingArea: string;
  headcount: string;
  experience: string;
  skills: string;
  travel: string;
  engagement: string;
  joiningDate: string;
};

const categories = [
  {
    title: "At-Home Beauticians",
    body: "For relevant beauty and personal care services.",
    Icon: Sparkles,
  },
  {
    title: "Hair Styling Professionals",
    body: "For appropriate at-home hair services.",
    Icon: Scissors,
  },
  {
    title: "Makeup Professionals",
    body: "For relevant makeup appointments.",
    Icon: Heart,
  },
  {
    title: "Nail Care Professionals",
    body: "For suitable nail service requirements.",
    Icon: Hand,
  },
  {
    title: "Non-Medical Skincare Professionals",
    body: "For services within their qualifications and legal scope.",
    Icon: Sparkles,
  },
  {
    title: "Beauty Service Support Personnel",
    body: "For relevant operational assistance.",
    Icon: Users,
  },
] as const;

const growthPlans = [
  {
    title: "New Neighborhood Coverage",
    body: "Professional requirements for additional service areas.",
  },
  {
    title: "New Beauty Categories",
    body: "Recruitment for services being introduced.",
  },
  {
    title: "New City Launches",
    body: "Initial workforce requirements for a new market.",
  },
  {
    title: "Replacement Vacancies",
    body: "Hiring needs within existing service networks.",
  },
  {
    title: "Multi-Category Expansion",
    body: "Separate requirements for different beauty specializations.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the service offering.",
    body: "Specify beauty categories and professional responsibilities.",
  },
  {
    n: "02",
    title: "Confirm service readiness requirements.",
    body: "Clarify skills, experience, hygiene and equipment expectations.",
  },
  {
    n: "03",
    title: "Identify operating areas.",
    body: "Share neighborhoods and headcount.",
  },
  {
    n: "04",
    title: "Explore candidate channels.",
    body: "GigKaro assesses suitable recruitment opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The business confirms competence and professional suitability.",
  },
] as const;

const relatedLinks = [
  {
    label: "Beauty Professional Recruitment",
    href: "/beauty-professional-hiring/",
  },
  { label: "Beautician Recruitment", href: "/beautician-recruitment/" },
  { label: "Salon Staff Recruitment", href: "/salon-staff-recruitment/" },
  { label: "Hair Stylist Hiring", href: "/hair-stylist-hiring/" },
  { label: "Nail Technician Hiring", href: "/nail-technician-hiring/" },
  {
    label: "Beauty Services Workforce Expansion",
    href: "/beauty-services-workforce-expansion/",
  },
] as const;

function newRow(): BuilderRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    serviceCategory: "",
    city: "",
    operatingArea: "",
    headcount: "",
    experience: "",
    skills: "",
    travel: "",
    engagement: "",
    joiningDate: "",
  };
}

export function AtHomeSalonProfessionalHiringPage() {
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
          row.serviceCategory || "Beauty category TBD",
          [row.city, row.operatingArea].filter(Boolean).join(" / ") ||
            "Neighborhood TBD",
          row.headcount ? `${row.headcount} professionals` : null,
          row.experience ? `Experience: ${row.experience}` : null,
          row.skills ? `Skills: ${row.skills}` : null,
          row.travel ? `Travel / reporting: ${row.travel}` : null,
          row.engagement ? `Engagement: ${row.engagement}` : null,
          row.joiningDate ? `Joining: ${row.joiningDate}` : null,
        ].filter(Boolean);
        return `Zone ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      city: primary.city.trim(),
      areaPincode: primary.operatingArea.trim(),
      role: primary.serviceCategory || atHomeSalonRoleOptions[0],
      headcount:
        totalHeadcount > 0 ? String(totalHeadcount) : primary.headcount.trim(),
      joiningDate: primary.joiningDate,
      eligibility: [
        primary.experience ? `Experience: ${primary.experience}` : null,
        primary.skills ? `Skills: ${primary.skills}` : null,
        primary.travel ? `Travel / reporting: ${primary.travel}` : null,
        primary.engagement ? `Engagement: ${primary.engagement}` : null,
      ]
        .filter(Boolean)
        .join(" · "),
      additionalRequirements: additional,
    });
    trackEmployerCta(
      SOURCE,
      "at_home_beauty_zone_planner_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="hsp-page ahs-page">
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
              items={[{ label: "At-Home Salon Professional Hiring" }]}
            />
            <p className="eyebrow">AT-HOME BEAUTY SERVICE WORKFORCE</p>
            <h1>
              The Salon Experience Has Moved Home. The Workforce Must Reach It.
            </h1>
            <p className="dss-lead">
              At-home beauty services bring professional care to the
              customer&apos;s location.
            </p>
            <p>
              For the business, that creates a distinct recruitment challenge.
            </p>
            <p>
              Professionals need the appropriate skills, service readiness and
              ability to operate across defined local areas.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps at-home beauty businesses explore
              location-specific recruitment for relevant salon and personal care
              professionals.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_at_home_beauty_professionals",
                    "#final-cta",
                  )
                }
              >
                Hire At-Home Beauty Professionals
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
              Neighborhood hiring | Service readiness | Multi-zone requirements
            </p>
          </div>
          <div className="hsp-hero-media">
            <figure className="hsp-hero-visual hsp-hero-visual--portrait">
              <img
                src="/images/hiring/at-home-salon-professional-hiring.jpg"
                alt="Professional delivering a non-medical beauty service in a residential setting"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                At-home beauty professionals for neighbourhood service areas.
              </figcaption>
            </figure>
            <aside
              className="hsp-hero-panel"
              aria-label="Service-zone requirement panel"
            >
              <p className="eyebrow">Service-zone brief</p>
              <strong>Category · neighborhood · readiness</strong>
              <dl>
                <div>
                  <dt>Category</dt>
                  <dd>Beautician / stylist / nail care</dd>
                </div>
                <div>
                  <dt>Zone</dt>
                  <dd>Neighborhood / operating area</dd>
                </div>
                <div>
                  <dt>Focus</dt>
                  <dd>Skills · hygiene · travel</dd>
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
        <p className="eyebrow">The operating model</p>
        <h2>A Booking Is Digital. Service Delivery Is Physical.</h2>
        <p>
          At-home beauty platforms may offer appointments across several
          neighborhoods.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Beyond category</span>
            <p>
              But professional suitability depends on more than service category
              alone.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Operating fit</span>
            <p>
              Businesses must consider practical skills, hygiene procedures,
              equipment requirements, travel conditions and working
              arrangements.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            A professional suited to salon-based work may need additional
            preparation for at-home service delivery. Employers should define
            these expectations before recruitment.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Professional categories</p>
          <h2>The People Behind At-Home Beauty Services</h2>
          <p className="dph-section-intro">
            Professional eligibility, hygiene and service standards must be
            confirmed by the employer.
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
          <p className="eyebrow">Service-zone recruitment</p>
          <h2>Every Neighborhood Is a Different Operating Area.</h2>
          <p>
            An at-home beauty platform may serve multiple neighborhoods within
            one city.
          </p>
          <p>
            Each area may have different appointment patterns, travel conditions
            and workforce requirements.
          </p>
          <p>
            GigKaro&apos;s hyperlocal recruitment approach helps employers
            describe professional hiring needs by operating area.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="hiring-builder">
        <p className="eyebrow">Signature module</p>
        <h2>At-Home Beauty Service Zone Planner</h2>
        <p>
          Capture city, neighborhood, service categories, professionals,
          experience, skills, travel or reporting requirements, engagement and
          joining date. This module structures the brief — it does not display
          professional availability.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Neighborhood-level workforce
              requirement
            </h3>
            <p>
              One row per beauty category and service zone. Totals feed the
              enquiry form.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="At-home beauty service zone planner"
          >
            <div className="hsp-builder-head" role="row">
              <span role="columnheader">Service category</span>
              <span role="columnheader">City</span>
              <span role="columnheader">Neighborhood</span>
              <span role="columnheader">Professionals</span>
              <span role="columnheader">Experience</span>
              <span role="columnheader">Skills</span>
              <span role="columnheader">Travel / reporting</span>
              <span role="columnheader">Engagement</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="hsp-builder-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ahs-cat-${row.id}`}>
                    Service category {index + 1}
                  </label>
                  <select
                    id={`ahs-cat-${row.id}`}
                    value={row.serviceCategory}
                    onChange={(e) =>
                      updateRow(row.id, { serviceCategory: e.target.value })
                    }
                  >
                    <option value="">Select category</option>
                    {atHomeSalonRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ahs-city-${row.id}`}>
                    City {index + 1}
                  </label>
                  <input
                    id={`ahs-city-${row.id}`}
                    value={row.city}
                    onChange={(e) =>
                      updateRow(row.id, { city: e.target.value })
                    }
                    placeholder="City"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ahs-area-${row.id}`}>
                    Neighborhood {index + 1}
                  </label>
                  <input
                    id={`ahs-area-${row.id}`}
                    value={row.operatingArea}
                    onChange={(e) =>
                      updateRow(row.id, { operatingArea: e.target.value })
                    }
                    placeholder="Neighborhood / zone"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ahs-count-${row.id}`}>
                    Required professionals {index + 1}
                  </label>
                  <input
                    id={`ahs-count-${row.id}`}
                    type="number"
                    min={1}
                    max={10000}
                    value={row.headcount}
                    onChange={(e) =>
                      updateRow(row.id, { headcount: e.target.value })
                    }
                    placeholder="e.g. 4"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ahs-exp-${row.id}`}>
                    Experience {index + 1}
                  </label>
                  <input
                    id={`ahs-exp-${row.id}`}
                    value={row.experience}
                    onChange={(e) =>
                      updateRow(row.id, { experience: e.target.value })
                    }
                    placeholder="e.g. 2+ years"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ahs-skills-${row.id}`}>
                    Skills {index + 1}
                  </label>
                  <input
                    id={`ahs-skills-${row.id}`}
                    value={row.skills}
                    onChange={(e) =>
                      updateRow(row.id, { skills: e.target.value })
                    }
                    placeholder="Services / tools"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ahs-travel-${row.id}`}>
                    Travel or reporting {index + 1}
                  </label>
                  <input
                    id={`ahs-travel-${row.id}`}
                    value={row.travel}
                    onChange={(e) =>
                      updateRow(row.id, { travel: e.target.value })
                    }
                    placeholder="Travel radius / reporting"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ahs-eng-${row.id}`}>
                    Engagement conditions {index + 1}
                  </label>
                  <select
                    id={`ahs-eng-${row.id}`}
                    value={row.engagement}
                    onChange={(e) =>
                      updateRow(row.id, { engagement: e.target.value })
                    }
                  >
                    <option value="">Select model</option>
                    {atHomeSalonEngagementOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ahs-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`ahs-join-${row.id}`}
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
              Add neighborhood / category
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
          <p className="eyebrow">Service network expansion</p>
          <h2>Recruitment for Different Growth Stages</h2>
          <div className="dss-scenario-grid">
            {growthPlans.map((item) => (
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
          <h2>From Service Offering to Employer Evaluation</h2>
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
                "share_at_home_beauty_hiring_plan",
                "#final-cta",
              )
            }
          >
            Share Your At-Home Beauty Hiring Plan
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Hyperlocal Recruitment for At-Home Service Networks.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro focuses on gig and frontline workforce requirements across
            local operating areas.
          </li>
          <li>
            For at-home beauty platforms, this supports recruitment discussions
            organized around service categories and neighborhoods.
          </li>
          <li>
            The objective is to help businesses explore relevant professional
            sourcing opportunities.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {atHomeSalonProfessionalHiringFaqs.map((item) => (
            <details key={item.question} name="ahs-faq">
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
              Your Next Service Zone Needs the Professionals Behind the
              Experience.
            </h2>
            <p>
              Share your beauty categories, locations and workforce
              requirements.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for professional
              suitability, hygiene standards and onboarding unless otherwise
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
            id="at-home-salon-professional-hiring-form"
            sourcePage={SOURCE}
            roleOptions={atHomeSalonRoleOptions}
            submitLabel="Build Your At-Home Beauty Workforce"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need at-home beauty professionals?</strong>
          <small>Share category and service zone</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_at_home_beauty_cta", "#final-cta")
          }
        >
          Hire Professionals
        </a>
      </div>
    </article>
  );
}
