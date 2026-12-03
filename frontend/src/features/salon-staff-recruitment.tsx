"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  CalendarClock,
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
  salonEngagementOptions,
  salonStaffRecruitmentFaqs,
  salonStaffRecruitmentPath,
  salonStaffRoleOptions,
} from "@/data/salon-staff-recruitment";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = salonStaffRecruitmentPath;

type BuilderRow = {
  id: string;
  city: string;
  outletLocation: string;
  professionalCategory: string;
  headcount: string;
  experience: string;
  serviceSpecialization: string;
  engagement: string;
  joiningDate: string;
};

const categories = [
  {
    title: "Hair Stylists",
    body: "For relevant cutting, styling and hair service responsibilities.",
    Icon: Scissors,
  },
  {
    title: "Beauticians",
    body: "For suitable beauty and personal care services.",
    Icon: Sparkles,
  },
  {
    title: "Nail Technicians",
    body: "For relevant nail care and styling requirements.",
    Icon: Hand,
  },
  {
    title: "Makeup Professionals",
    body: "For appropriate makeup services.",
    Icon: Heart,
  },
  {
    title: "Salon Assistants",
    body: "For relevant support responsibilities.",
    Icon: Users,
  },
  {
    title: "Salon Reception and Coordination Staff",
    body: "For customer coordination, scheduling and front-desk activities.",
    Icon: CalendarClock,
  },
] as const;

const useCases = [
  {
    title: "New Salon Openings",
    body: "Recruitment planning for an initial team.",
  },
  {
    title: "Multi-Outlet Chains",
    body: "Location-specific workforce requirements.",
  },
  {
    title: "Service Category Expansion",
    body: "Hiring for additional beauty services.",
  },
  {
    title: "Replacement Vacancies",
    body: "Recruitment for existing positions.",
  },
  {
    title: "Salon Franchise Networks",
    body: "Separate hiring requirements across participating outlets.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Share outlet details.",
    body: "Identify locations and vacancies.",
  },
  {
    n: "02",
    title: "Define professional categories.",
    body: "Specify the skills required.",
  },
  {
    n: "03",
    title: "Confirm experience and conditions.",
    body: "Clarify qualifications, schedules and compensation.",
  },
  {
    n: "04",
    title: "Explore candidate channels.",
    body: "GigKaro assesses suitable recruitment opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The salon verifies skills and professional suitability.",
  },
] as const;

const relatedLinks = [
  {
    label: "Beauty Professional Recruitment",
    href: "/beauty-professional-hiring/",
  },
  { label: "Beautician Recruitment", href: "/beautician-recruitment/" },
  { label: "Hair Stylist Hiring", href: "/hair-stylist-hiring/" },
  { label: "Nail Technician Hiring", href: "/nail-technician-hiring/" },
  {
    label: "Beauty Workforce Expansion",
    href: "/beauty-services-workforce-expansion/",
  },
  {
    label: "At-Home Salon Professional Hiring",
    href: "/at-home-salon-professional-hiring/",
  },
] as const;

function newRow(): BuilderRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    city: "",
    outletLocation: "",
    professionalCategory: "",
    headcount: "",
    experience: "",
    serviceSpecialization: "",
    engagement: "",
    joiningDate: "",
  };
}

export function SalonStaffRecruitmentPage() {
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
        row.professionalCategory ||
        row.city.trim() ||
        row.outletLocation.trim() ||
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
          row.professionalCategory || "Salon role TBD",
          [row.city, row.outletLocation].filter(Boolean).join(" / ") ||
            "Outlet TBD",
          row.headcount ? `${row.headcount} professionals` : null,
          row.experience ? `Experience: ${row.experience}` : null,
          row.serviceSpecialization
            ? `Specialization: ${row.serviceSpecialization}`
            : null,
          row.engagement ? `Engagement: ${row.engagement}` : null,
          row.joiningDate ? `Joining: ${row.joiningDate}` : null,
        ].filter(Boolean);
        return `Outlet requirement ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      city: primary.city.trim(),
      areaPincode: primary.outletLocation.trim(),
      role: primary.professionalCategory || salonStaffRoleOptions[0],
      headcount:
        totalHeadcount > 0 ? String(totalHeadcount) : primary.headcount.trim(),
      joiningDate: primary.joiningDate,
      eligibility: [
        primary.experience ? `Experience: ${primary.experience}` : null,
        primary.serviceSpecialization
          ? `Specialization: ${primary.serviceSpecialization}`
          : null,
        primary.engagement ? `Engagement: ${primary.engagement}` : null,
      ]
        .filter(Boolean)
        .join(" · "),
      additionalRequirements: additional,
    });
    trackEmployerCta(SOURCE, "salon_outlet_hiring_builder_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="hsp-page ssr-page">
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
            <Breadcrumb items={[{ label: "Salon Staff Recruitment" }]} />
            <p className="eyebrow">SALON WORKFORCE RECRUITMENT</p>
            <h1>
              Your Salon Experience Is Only as Strong as the Team Behind It.
            </h1>
            <p className="dss-lead">
              A salon can invest in interiors, equipment, branding and customer
              acquisition.
            </p>
            <p>
              But the experience customers receive depends on the professionals
              delivering the services.
            </p>
            <p>
              For salons operating across one or multiple locations, recruitment
              requires clarity around skills, service categories and
              outlet-level workforce requirements.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for salon
              professionals and relevant support staff.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(SOURCE, "hire_salon_staff", "#final-cta")
                }
              >
                Hire Salon Staff
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#categories"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_salon_workforce_roles",
                    "#categories",
                  )
                }
              >
                Explore Salon Workforce Roles
              </a>
            </div>
            <p className="dph-support-line">
              Outlet-specific hiring | Beauty professionals | Local recruitment
            </p>
          </div>
          <div className="hsp-hero-media">
            <figure className="hsp-hero-visual hsp-hero-visual--portrait">
              <img
                src="/images/hiring/salon-staff-recruitment.jpg"
                alt="Indian salon professionals working in a premium service environment"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                Salon floor staffing for stylists, assistants and front-desk roles.
              </figcaption>
            </figure>
            <aside
              className="hsp-hero-panel"
              aria-label="Outlet requirement panel"
            >
              <p className="eyebrow">Outlet brief</p>
              <strong>Location · roles · headcount</strong>
              <dl>
                <div>
                  <dt>Location</dt>
                  <dd>Salon / outlet / city</dd>
                </div>
                <div>
                  <dt>Roles</dt>
                  <dd>Stylist / beautician / support</dd>
                </div>
                <div>
                  <dt>Headcount</dt>
                  <dd>By category and outlet</dd>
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
        <p className="eyebrow">The business problem</p>
        <h2>An Empty Salon Chair Is More Than an Empty Position.</h2>
        <p>
          Salon businesses depend on people with the appropriate skills to
          deliver the services offered.
        </p>
        <p>One outlet may need an experienced hair stylist.</p>
        <p>Another may need additional beauticians.</p>
        <p>
          A new branch may require several different professional categories
          before opening.
        </p>
        <p>These are distinct recruitment requirements.</p>
        <aside className="dph-callout">
          <p>
            A broad request for salon staff may not explain the skills,
            experience or location needed. Hiring should begin with the actual
            service and outlet requirements.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Workforce categories</p>
          <h2>The People Behind Salon Operations</h2>
          <p className="dph-section-intro">
            Employers should define qualifications, hygiene requirements and
            experience for each role.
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
          <p className="eyebrow">Outlet-level recruitment</p>
          <h2>Every Salon Location Has Its Own Workforce Plan.</h2>
          <p>
            A multi-outlet salon business may have different requirements across
            branches.
          </p>
          <p>One location may be expanding its service menu.</p>
          <p>Another may be recruiting for replacement vacancies.</p>
          <p>A new outlet may require an initial team.</p>
          <p>
            GigKaro&apos;s hyperlocal recruitment approach helps employers
            describe these needs by outlet, city and professional category.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="hiring-builder">
        <p className="eyebrow">Signature module</p>
        <h2>Salon Outlet Hiring Builder</h2>
        <p>
          Capture salon or outlet location, professional categories, headcount,
          experience, service specializations, engagement conditions and
          expected joining date. This module submits actual employer
          requirements — it does not display candidate availability.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Multi-outlet salon hiring
              requirement
            </h3>
            <p>
              One row per outlet and professional category. Totals feed the
              enquiry form.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="Salon outlet hiring builder"
          >
            <div className="hsp-builder-head" role="row">
              <span role="columnheader">City</span>
              <span role="columnheader">Salon / outlet</span>
              <span role="columnheader">Professional category</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Experience</span>
              <span role="columnheader">Service specialization</span>
              <span role="columnheader">Engagement</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="hsp-builder-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ssr-city-${row.id}`}>
                    City {index + 1}
                  </label>
                  <input
                    id={`ssr-city-${row.id}`}
                    value={row.city}
                    onChange={(e) =>
                      updateRow(row.id, { city: e.target.value })
                    }
                    placeholder="City"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ssr-outlet-${row.id}`}>
                    Salon or outlet location {index + 1}
                  </label>
                  <input
                    id={`ssr-outlet-${row.id}`}
                    value={row.outletLocation}
                    onChange={(e) =>
                      updateRow(row.id, { outletLocation: e.target.value })
                    }
                    placeholder="Outlet / branch / area"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ssr-role-${row.id}`}>
                    Professional category {index + 1}
                  </label>
                  <select
                    id={`ssr-role-${row.id}`}
                    value={row.professionalCategory}
                    onChange={(e) =>
                      updateRow(row.id, {
                        professionalCategory: e.target.value,
                      })
                    }
                  >
                    <option value="">Select category</option>
                    {salonStaffRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ssr-count-${row.id}`}>
                    Headcount by category {index + 1}
                  </label>
                  <input
                    id={`ssr-count-${row.id}`}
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
                  <label className="sr-only" htmlFor={`ssr-exp-${row.id}`}>
                    Experience expectations {index + 1}
                  </label>
                  <input
                    id={`ssr-exp-${row.id}`}
                    value={row.experience}
                    onChange={(e) =>
                      updateRow(row.id, { experience: e.target.value })
                    }
                    placeholder="e.g. 2+ years"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ssr-spec-${row.id}`}>
                    Service specializations {index + 1}
                  </label>
                  <input
                    id={`ssr-spec-${row.id}`}
                    value={row.serviceSpecialization}
                    onChange={(e) =>
                      updateRow(row.id, {
                        serviceSpecialization: e.target.value,
                      })
                    }
                    placeholder="e.g. colour / bridal"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ssr-eng-${row.id}`}>
                    Employment or engagement conditions {index + 1}
                  </label>
                  <select
                    id={`ssr-eng-${row.id}`}
                    value={row.engagement}
                    onChange={(e) =>
                      updateRow(row.id, { engagement: e.target.value })
                    }
                  >
                    <option value="">Select model</option>
                    {salonEngagementOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`ssr-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`ssr-join-${row.id}`}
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
              Add outlet requirement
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
          <h2>Where Salon Staff Recruitment Fits</h2>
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
          <h2>From Outlet Details to Employer Evaluation</h2>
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
                "share_salon_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Salon Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>
          Local Recruitment for Beauty Businesses That Operate Through People.
        </h2>
        <ul className="dph-point-list">
          <li>
            GigKaro focuses on local gig and frontline workforce requirements.
          </li>
          <li>
            For salon businesses, this means recruitment discussions built
            around individual outlets and professional categories.
          </li>
          <li>
            The objective is to support relevant candidate sourcing for clearly
            defined vacancies.
          </li>
          <li>
            GigKaro should not be presented as certifying salon professionals,
            guaranteeing hiring timelines or verifying every practical skill
            unless that scope is separately confirmed.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {salonStaffRecruitmentFaqs.map((item) => (
            <details key={item.question} name="ssr-faq">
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
            <h2>Every Salon Location Deserves the Right Team.</h2>
            <p>
              Tell GigKaro which professionals your outlets need and where they
              are required.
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
            id="salon-staff-recruitment-form"
            sourcePage={SOURCE}
            roleOptions={salonStaffRoleOptions}
            submitLabel="Start Salon Staff Recruitment"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need salon staff?</strong>
          <small>Share outlet roles and headcount</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_salon_staff_cta", "#final-cta")
          }
        >
          Hire Salon Staff
        </a>
      </div>
    </article>
  );
}
