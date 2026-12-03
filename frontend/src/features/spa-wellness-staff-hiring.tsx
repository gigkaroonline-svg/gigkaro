"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  CalendarClock,
  ClipboardList,
  Flower2,
  MapPinned,
  Plus,
  ShieldCheck,
  Sparkles,
  Trash2,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  spaShiftOptions,
  spaWellnessRoleOptions,
  spaWellnessStaffHiringFaqs,
  spaWellnessStaffHiringPath,
} from "@/data/spa-wellness-staff-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = spaWellnessStaffHiringPath;

type BuilderRow = {
  id: string;
  city: string;
  centreLocation: string;
  serviceCategory: string;
  qualifications: string;
  experience: string;
  headcount: string;
  shiftConditions: string;
  joiningDate: string;
};

const categories = [
  {
    title: "Spa Service Professionals",
    body: "For appropriate non-medical spa services within their training.",
    Icon: Flower2,
  },
  {
    title: "Wellness Service Personnel",
    body: "For relevant non-medical wellness activities.",
    Icon: Sparkles,
  },
  {
    title: "Spa Reception Staff",
    body: "For customer coordination and front-desk responsibilities.",
    Icon: ClipboardList,
  },
  {
    title: "Wellness Centre Assistants",
    body: "For suitable operational support.",
    Icon: Users,
  },
  {
    title: "Service Scheduling Coordinators",
    body: "For appointment and administrative coordination.",
    Icon: CalendarClock,
  },
  {
    title: "Facility Support Staff",
    body: "For relevant workplace support responsibilities.",
    Icon: ShieldCheck,
  },
] as const;

const eligibilityItems = [
  "Service category.",
  "Relevant training and qualifications.",
  "Experience requirements.",
  "Professional conduct expectations.",
  "Hygiene and safety procedures.",
  "Workplace location.",
  "Shift and compensation conditions.",
  "Expected joining date.",
] as const;

const useCases = [
  {
    title: "Spa Chains",
    body: "Recruitment for centre-specific workforce requirements.",
  },
  {
    title: "Wellness Centres",
    body: "Hiring for suitable professional and support roles.",
  },
  {
    title: "Hospitality Wellness Facilities",
    body: "Recruitment for relevant spa operations.",
  },
  {
    title: "New Centre Openings",
    body: "Initial workforce requirements.",
  },
  {
    title: "Multi-Location Wellness Businesses",
    body: "Separate hiring briefs across facilities.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the wellness role.",
    body: "Specify responsibilities and services.",
  },
  {
    n: "02",
    title: "Confirm professional eligibility.",
    body: "Clarify training, experience and any mandatory authorization.",
  },
  {
    n: "03",
    title: "Share locations and headcount.",
    body: "Identify centres and vacancies.",
  },
  {
    n: "04",
    title: "Explore recruitment channels.",
    body: "GigKaro assesses relevant candidate sourcing opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The business verifies professional suitability and compliance.",
  },
] as const;

const relatedLinks = [
  {
    label: "Beauty Professional Recruitment",
    href: "/beauty-professional-hiring/",
  },
  { label: "Salon Staff Recruitment", href: "/salon-staff-recruitment/" },
  { label: "Beautician Recruitment", href: "/beautician-recruitment/" },
  {
    label: "Beauty Services Workforce Expansion",
    href: "/beauty-services-workforce-expansion/",
  },
  {
    label: "At-Home Salon Professional Hiring",
    href: "/at-home-salon-professional-hiring/",
  },
  { label: "Hair Stylist Hiring", href: "/hair-stylist-hiring/" },
] as const;

function newRow(): BuilderRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    city: "",
    centreLocation: "",
    serviceCategory: "",
    qualifications: "",
    experience: "",
    headcount: "",
    shiftConditions: "",
    joiningDate: "",
  };
}

export function SpaWellnessStaffHiringPage() {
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
        row.centreLocation.trim() ||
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
          row.serviceCategory || "Wellness role TBD",
          [row.city, row.centreLocation].filter(Boolean).join(" / ") ||
            "Centre TBD",
          row.headcount ? `${row.headcount} professionals` : null,
          row.qualifications ? `Qualifications: ${row.qualifications}` : null,
          row.experience ? `Experience: ${row.experience}` : null,
          row.shiftConditions ? `Shift: ${row.shiftConditions}` : null,
          row.joiningDate ? `Joining: ${row.joiningDate}` : null,
        ].filter(Boolean);
        return `Centre requirement ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      city: primary.city.trim(),
      areaPincode: primary.centreLocation.trim(),
      role: primary.serviceCategory || spaWellnessRoleOptions[0],
      headcount:
        totalHeadcount > 0 ? String(totalHeadcount) : primary.headcount.trim(),
      joiningDate: primary.joiningDate,
      shiftSchedule: primary.shiftConditions,
      eligibility: [
        primary.qualifications
          ? `Qualifications: ${primary.qualifications}`
          : null,
        primary.experience ? `Experience: ${primary.experience}` : null,
        primary.shiftConditions ? `Shift: ${primary.shiftConditions}` : null,
      ]
        .filter(Boolean)
        .join(" · "),
      additionalRequirements: additional,
    });
    trackEmployerCta(
      SOURCE,
      "wellness_centre_workforce_builder_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="hsp-page sww-page">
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
            <Breadcrumb items={[{ label: "Spa & Wellness Staff Recruitment" }]} />
            <p className="eyebrow">SPA & WELLNESS WORKFORCE</p>
            <h1>
              A Wellness Experience Depends on the People Delivering It.
            </h1>
            <p className="dss-lead">
              A spa or wellness business may invest in its environment, service
              menu and customer experience.
            </p>
            <p>
              But service delivery depends on professionals with the appropriate
              training, conduct and understanding of the work.
            </p>
            <p>
              For wellness businesses, recruitment should reflect the services
              offered, workplace conditions and professional eligibility.
            </p>
            <p>
              GigKaro helps employers explore local recruitment for suitable spa
              and wellness workforce requirements.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_spa_wellness_staff",
                    "#final-cta",
                  )
                }
              >
                Hire Spa & Wellness Staff
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#categories"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_wellness_roles",
                    "#categories",
                  )
                }
              >
                Explore Wellness Roles
              </a>
            </div>
            <p className="dph-support-line">
              Centre-specific hiring | Wellness professionals | Local
              recruitment
            </p>
          </div>
          <div className="hsp-hero-media">
            <figure className="hsp-hero-visual hsp-hero-visual--portrait">
              <img
                src="/images/hiring/spa-wellness-staff-hiring.jpg"
                alt="Spa reception and wellness centre staff coordinating guest check-in in a calm professional environment"
                width={900}
                height={1200}
                decoding="async"
              />
              <figcaption>
                Spa and wellness centre staffing focused on service professionalism.
              </figcaption>
            </figure>
            <aside
              className="hsp-hero-panel"
              aria-label="Wellness centre requirement panel"
            >
              <p className="eyebrow">Centre brief</p>
              <strong>Location · roles · eligibility</strong>
              <dl>
                <div>
                  <dt>Location</dt>
                  <dd>Spa / wellness centre / city</dd>
                </div>
                <div>
                  <dt>Roles</dt>
                  <dd>Service / reception / support</dd>
                </div>
                <div>
                  <dt>Eligibility</dt>
                  <dd>Training · conduct · shifts</dd>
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
        <p className="eyebrow">The hiring reality</p>
        <h2>
          Wellness Services Require Clearly Defined Professional
          Responsibilities.
        </h2>
        <p>
          Wellness businesses may offer different non-medical personal care
          services.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Specialized roles</span>
            <p>
              Some roles require specialized training and practical experience.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Support roles</span>
            <p>
              Others involve reception, customer coordination or operational
              support.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Qualifications</span>
            <p>
              Employers should define the services and qualifications required
              before recruitment.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Compliance</span>
            <p>
              Therapeutic, medical or regulated services must be handled only by
              appropriately qualified personnel.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Define role responsibilities and authorization requirements before
            sourcing candidates.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Workforce categories</p>
          <h2>Recruitment Across Spa & Wellness Operations</h2>
          <p className="dph-section-intro">
            Employers must specify professional conduct, consent, hygiene and
            safety requirements.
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
        <p className="eyebrow">Professional eligibility</p>
        <h2>Recruit for the Service, Training and Work Environment.</h2>
        <p>A wellness hiring brief should include:</p>
        <ul className="pph-checklist">
          {eligibilityItems.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
        <p>
          Employers must verify any required authorization for regulated
          activities.
        </p>
      </section>

      <section className="hsp-location-band">
        <div className="container section dph-block">
          <p className="eyebrow">Location-specific hiring</p>
          <h2>Each Wellness Location Has Its Own Workforce Requirements.</h2>
          <p>A wellness chain may operate several centres.</p>
          <p>
            A hospitality business may recruit for a dedicated spa facility.
          </p>
          <p>A new outlet may need an initial service team.</p>
          <p>
            GigKaro&apos;s hyperlocal recruitment approach helps employers
            define these requirements by location and professional category.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="hiring-builder">
        <p className="eyebrow">Signature module</p>
        <h2>Wellness Centre Workforce Builder</h2>
        <p>
          Capture centre location, service categories, required qualifications,
          experience, headcount, shift conditions and expected joining date.
          This module submits actual employer requirements — it does not display
          candidate availability.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Multi-centre wellness hiring
              requirement
            </h3>
            <p>
              One row per centre and professional category. Totals feed the
              enquiry form.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="Wellness centre workforce builder"
          >
            <div className="hsp-builder-head" role="row">
              <span role="columnheader">City</span>
              <span role="columnheader">Centre location</span>
              <span role="columnheader">Service category</span>
              <span role="columnheader">Qualifications</span>
              <span role="columnheader">Experience</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Shift conditions</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="hsp-builder-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sww-city-${row.id}`}>
                    City {index + 1}
                  </label>
                  <input
                    id={`sww-city-${row.id}`}
                    value={row.city}
                    onChange={(e) =>
                      updateRow(row.id, { city: e.target.value })
                    }
                    placeholder="City"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sww-centre-${row.id}`}>
                    Centre location {index + 1}
                  </label>
                  <input
                    id={`sww-centre-${row.id}`}
                    value={row.centreLocation}
                    onChange={(e) =>
                      updateRow(row.id, { centreLocation: e.target.value })
                    }
                    placeholder="Centre / facility / area"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sww-role-${row.id}`}>
                    Service category {index + 1}
                  </label>
                  <select
                    id={`sww-role-${row.id}`}
                    value={row.serviceCategory}
                    onChange={(e) =>
                      updateRow(row.id, {
                        serviceCategory: e.target.value,
                      })
                    }
                  >
                    <option value="">Select category</option>
                    {spaWellnessRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sww-qual-${row.id}`}>
                    Required qualifications {index + 1}
                  </label>
                  <input
                    id={`sww-qual-${row.id}`}
                    value={row.qualifications}
                    onChange={(e) =>
                      updateRow(row.id, { qualifications: e.target.value })
                    }
                    placeholder="Training / certification"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sww-exp-${row.id}`}>
                    Experience {index + 1}
                  </label>
                  <input
                    id={`sww-exp-${row.id}`}
                    value={row.experience}
                    onChange={(e) =>
                      updateRow(row.id, { experience: e.target.value })
                    }
                    placeholder="e.g. 2+ years"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sww-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`sww-count-${row.id}`}
                    type="number"
                    min={1}
                    max={10000}
                    value={row.headcount}
                    onChange={(e) =>
                      updateRow(row.id, { headcount: e.target.value })
                    }
                    placeholder="e.g. 3"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sww-shift-${row.id}`}>
                    Shift conditions {index + 1}
                  </label>
                  <select
                    id={`sww-shift-${row.id}`}
                    value={row.shiftConditions}
                    onChange={(e) =>
                      updateRow(row.id, { shiftConditions: e.target.value })
                    }
                  >
                    <option value="">Select shift</option>
                    {spaShiftOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sww-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`sww-join-${row.id}`}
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
              Add centre requirement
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
          <h2>Where Spa & Wellness Recruitment Fits</h2>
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
          <h2>From Role Definition to Employer Evaluation</h2>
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
                "share_wellness_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Wellness Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Local Recruitment for Professional Service Environments.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro helps wellness businesses describe hiring needs through role
            requirements and operating locations.
          </li>
          <li>
            The objective is to support relevant local recruitment opportunities
            for clearly defined positions.
          </li>
          <li>
            GigKaro should not be described as certifying wellness professionals
            or guaranteeing service quality.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {spaWellnessStaffHiringFaqs.map((item) => (
            <details key={item.question} name="sww-faq">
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
              Build the Professional Team Behind Your Wellness Experience.
            </h2>
            <p>
              Share the roles, qualifications and locations your business
              requires.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for professional
              suitability, hygiene standards, consent practices and compliance
              unless otherwise agreed.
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
            id="spa-wellness-staff-hiring-form"
            sourcePage={SOURCE}
            roleOptions={spaWellnessRoleOptions}
            submitLabel="Start Spa & Wellness Recruitment"
            draft={draft}
            extraFields={["eligibility", "shiftSchedule"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need spa & wellness staff?</strong>
          <small>Share centre roles and eligibility</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_spa_wellness_cta", "#final-cta")
          }
        >
          Hire Spa Staff
        </a>
      </div>
    </article>
  );
}
