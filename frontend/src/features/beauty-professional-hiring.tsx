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
  beautyEngagementOptions,
  beautyProfessionalHiringFaqs,
  beautyProfessionalHiringPath,
  beautyProfessionalRoleOptions,
} from "@/data/beauty-professional-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = beautyProfessionalHiringPath;

type BuilderRow = {
  id: string;
  serviceCategory: string;
  city: string;
  operatingArea: string;
  experience: string;
  qualifications: string;
  headcount: string;
  engagement: string;
  joiningDate: string;
};

const categories = [
  {
    title: "Beauticians",
    body: "For relevant beauty and personal care services.",
    Icon: Sparkles,
  },
  {
    title: "Hair Stylists",
    body: "For appropriate hair styling and treatment responsibilities.",
    Icon: Scissors,
  },
  {
    title: "Makeup Artists",
    body: "For relevant professional makeup services.",
    Icon: Heart,
  },
  {
    title: "Nail Technicians",
    body: "For suitable nail care and styling services.",
    Icon: Hand,
  },
  {
    title: "Skincare Professionals",
    body: "For non-medical skincare services within their qualifications.",
    Icon: Sparkles,
  },
  {
    title: "Beauty Service Assistants",
    body: "For relevant support responsibilities.",
    Icon: Users,
  },
] as const;

const businessModels = [
  {
    title: "At-Home Beauty Platforms",
    body: "Professional requirements across local service zones.",
  },
  {
    title: "Salon Chains",
    body: "Hiring for outlet-based beauty roles.",
  },
  {
    title: "Independent Beauty Service Operators",
    body: "Local recruitment for relevant professional categories.",
  },
  {
    title: "Wellness Businesses",
    body: "Suitable personal care and wellness workforce requirements.",
  },
  {
    title: "Multi-City Beauty Marketplaces",
    body: "Location-specific professional recruitment.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the service category.",
    body: "Specify the beauty services involved.",
  },
  {
    n: "02",
    title: "Confirm professional requirements.",
    body: "Clarify experience, qualifications and skills.",
  },
  {
    n: "03",
    title: "Share operating locations.",
    body: "Identify cities, neighborhoods and headcount.",
  },
  {
    n: "04",
    title: "Explore candidate channels.",
    body: "GigKaro assesses relevant recruitment opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The business verifies skills, hygiene standards and suitability.",
  },
] as const;

const relatedLinks = [
  {
    label: "At-Home Salon Professional Hiring",
    href: "/at-home-salon-professional-hiring/",
  },
  { label: "Beautician Recruitment", href: "/beautician-recruitment/" },
  { label: "Salon Staff Recruitment", href: "/salon-staff-recruitment/" },
  { label: "Hair Stylist Hiring", href: "/hair-stylist-hiring/" },
  {
    label: "Beauty Services Workforce Expansion",
    href: "/beauty-services-workforce-expansion/",
  },
  {
    label: "Home Services Professional Hiring",
    href: "/home-services-professional-hiring/",
  },
] as const;

function newRow(): BuilderRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    serviceCategory: "",
    city: "",
    operatingArea: "",
    experience: "",
    qualifications: "",
    headcount: "",
    engagement: "",
    joiningDate: "",
  };
}

export function BeautyProfessionalHiringPage() {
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
            "Location TBD",
          row.headcount ? `${row.headcount} professionals` : null,
          row.experience ? `Experience: ${row.experience}` : null,
          row.qualifications
            ? `Qualifications: ${row.qualifications}`
            : null,
          row.engagement ? `Engagement: ${row.engagement}` : null,
          row.joiningDate ? `Joining: ${row.joiningDate}` : null,
        ].filter(Boolean);
        return `Requirement ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      city: primary.city.trim(),
      areaPincode: primary.operatingArea.trim(),
      role: primary.serviceCategory || beautyProfessionalRoleOptions[0],
      headcount:
        totalHeadcount > 0 ? String(totalHeadcount) : primary.headcount.trim(),
      joiningDate: primary.joiningDate,
      eligibility: [
        primary.experience ? `Experience: ${primary.experience}` : null,
        primary.qualifications
          ? `Qualifications: ${primary.qualifications}`
          : null,
        primary.engagement ? `Engagement: ${primary.engagement}` : null,
      ]
        .filter(Boolean)
        .join(" · "),
      additionalRequirements: additional,
    });
    trackEmployerCta(SOURCE, "beauty_workforce_builder_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="hsp-page bph-page">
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
            <Breadcrumb items={[{ label: "Beauty Professional Hiring" }]} />
            <p className="eyebrow">BEAUTY & PERSONAL CARE WORKFORCE</p>
            <h1>
              Behind Every Great Beauty Experience Is a Skilled Professional.
            </h1>
            <p className="dss-lead">
              A beauty appointment may begin with an app, a website or a
              booking.
            </p>
            <p>
              The experience itself depends on the professional delivering the
              service.
            </p>
            <p>
              For beauty businesses expanding across locations and service
              categories, recruitment requires clarity around practical skills,
              professional experience and operating areas.
            </p>
            <p>
              GigKaro helps businesses explore local recruitment for beauty and
              personal care professionals.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_beauty_professionals",
                    "#final-cta",
                  )
                }
              >
                Hire Beauty Professionals
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#categories"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_beauty_workforce_categories",
                    "#categories",
                  )
                }
              >
                Explore Beauty Workforce Categories
              </a>
            </div>
            <p className="dph-support-line">
              Category-specific recruitment | Local service networks |
              Multi-location requirements
            </p>
          </div>
          <div className="hsp-hero-media">
            <figure className="hsp-hero-visual hsp-hero-visual--portrait">
              <img
                src="/images/hiring/beauty-professional-hiring.jpg"
                alt="Modern Indian service environment representing beauty workforce operations"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                Beauty professionals for salon and studio workforce planning.
              </figcaption>
            </figure>
            <aside
              className="hsp-hero-panel"
              aria-label="Beauty workforce brief interface"
            >
              <p className="eyebrow">Workforce brief</p>
              <strong>Category · area · skills</strong>
              <dl>
                <div>
                  <dt>Category</dt>
                  <dd>Beautician / stylist / technician</dd>
                </div>
                <div>
                  <dt>Area</dt>
                  <dd>Outlet / neighborhood / zone</dd>
                </div>
                <div>
                  <dt>Focus</dt>
                  <dd>Skills · hygiene · headcount</dd>
                </div>
              </dl>
              <p>
                Define location, roles and eligibility for your beauty hiring brief.
              </p>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The marketplace reality</p>
        <h2>
          Your Platform Can Create Demand. Professionals Deliver the
          Experience.
        </h2>
        <p>
          Beauty businesses may offer multiple service categories across several
          neighborhoods.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Skill match</span>
            <p>
              But a professional suitable for one service may not be qualified
              for another.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Service scope</span>
            <p>
              Hair styling, skincare, nail services and grooming involve
              different skills, tools and training.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            A recruitment plan must distinguish these requirements. Employers
            should define the services professionals will perform and the
            competence expected.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Beauty workforce categories</p>
          <h2>Recruitment Across Beauty & Personal Care</h2>
          <p className="dph-section-intro">
            Employers should verify qualifications, hygiene practices, service
            competence and applicable legal requirements.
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
          <p className="eyebrow">The hyperlocal opportunity</p>
          <h2>Beauty Services Are Delivered Locally.</h2>
          <p>
            A salon chain may operate through physical outlets.
          </p>
          <p>
            An at-home beauty platform may serve customers across defined
            neighborhoods.
          </p>
          <p>
            Both models depend on suitable professionals being recruited for the
            relevant operating locations. GigKaro&apos;s pincode-level approach
            helps businesses define requirements by city, area, professional
            category and headcount.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="hiring-builder">
        <p className="eyebrow">Signature module</p>
        <h2>Beauty Workforce Requirement Builder</h2>
        <p>
          Capture beauty service category, location, experience, qualifications,
          headcount, engagement and joining date. This module structures the
          brief — it does not display professional availability.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Multi-category hiring
              requirement
            </h3>
            <p>
              One row per beauty category and operating area. Totals feed the
              enquiry form.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="Beauty workforce requirement builder"
          >
            <div className="hsp-builder-head" role="row">
              <span role="columnheader">Beauty service category</span>
              <span role="columnheader">City</span>
              <span role="columnheader">Operating area</span>
              <span role="columnheader">Experience</span>
              <span role="columnheader">Qualifications</span>
              <span role="columnheader">Professionals</span>
              <span role="columnheader">Engagement</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="hsp-builder-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bph-cat-${row.id}`}>
                    Beauty service category {index + 1}
                  </label>
                  <select
                    id={`bph-cat-${row.id}`}
                    value={row.serviceCategory}
                    onChange={(e) =>
                      updateRow(row.id, { serviceCategory: e.target.value })
                    }
                  >
                    <option value="">Select category</option>
                    {beautyProfessionalRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bph-city-${row.id}`}>
                    City {index + 1}
                  </label>
                  <input
                    id={`bph-city-${row.id}`}
                    value={row.city}
                    onChange={(e) =>
                      updateRow(row.id, { city: e.target.value })
                    }
                    placeholder="City"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bph-area-${row.id}`}>
                    Operating area {index + 1}
                  </label>
                  <input
                    id={`bph-area-${row.id}`}
                    value={row.operatingArea}
                    onChange={(e) =>
                      updateRow(row.id, { operatingArea: e.target.value })
                    }
                    placeholder="Outlet / neighborhood"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bph-exp-${row.id}`}>
                    Professional experience {index + 1}
                  </label>
                  <input
                    id={`bph-exp-${row.id}`}
                    value={row.experience}
                    onChange={(e) =>
                      updateRow(row.id, { experience: e.target.value })
                    }
                    placeholder="e.g. 2+ years"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bph-qual-${row.id}`}>
                    Relevant qualifications {index + 1}
                  </label>
                  <input
                    id={`bph-qual-${row.id}`}
                    value={row.qualifications}
                    onChange={(e) =>
                      updateRow(row.id, { qualifications: e.target.value })
                    }
                    placeholder="Training / certification"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bph-count-${row.id}`}>
                    Number of professionals {index + 1}
                  </label>
                  <input
                    id={`bph-count-${row.id}`}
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
                  <label className="sr-only" htmlFor={`bph-eng-${row.id}`}>
                    Engagement conditions {index + 1}
                  </label>
                  <select
                    id={`bph-eng-${row.id}`}
                    value={row.engagement}
                    onChange={(e) =>
                      updateRow(row.id, { engagement: e.target.value })
                    }
                  >
                    <option value="">Select model</option>
                    {beautyEngagementOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bph-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`bph-join-${row.id}`}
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
              Add beauty category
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
          <p className="eyebrow">Business models served</p>
          <h2>Recruitment for Different Beauty Businesses</h2>
          <div className="dss-scenario-grid">
            {businessModels.map((item) => (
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
                "share_beauty_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Beauty Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Local Recruitment for Professional-Led Service Businesses.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro&apos;s hyperlocal workforce positioning helps beauty
            businesses describe hiring requirements in terms of actual service
            categories and operating areas.
          </li>
          <li>
            The objective is to support relevant candidate sourcing for clearly
            defined professional roles.
          </li>
          <li>
            GigKaro should not be presented as certifying beauty professionals,
            providing customer bookings or guaranteeing service quality.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {beautyProfessionalHiringFaqs.map((item) => (
            <details key={item.question} name="bph-faq">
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
              Your Next Beauty Service Starts With the Professional Behind It.
            </h2>
            <p>
              Tell GigKaro what skills your business needs and where those
              professionals are required.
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
            id="beauty-professional-hiring-form"
            sourcePage={SOURCE}
            roleOptions={beautyProfessionalRoleOptions}
            submitLabel="Start Beauty Professional Recruitment"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need beauty professionals?</strong>
          <small>Share category and operating area</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_beauty_cta", "#final-cta")
          }
        >
          Hire Professionals
        </a>
      </div>
    </article>
  );
}
