"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  Flower2,
  Hand,
  Heart,
  Map,
  Plus,
  Scissors,
  Sparkles,
  Trash2,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  beautyServicesWorkforceExpansionFaqs,
  beautyServicesWorkforceExpansionPath,
  beautyServicesWorkforceExpansionRoleOptions,
} from "@/data/beauty-services-workforce-expansion";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = beautyServicesWorkforceExpansionPath;

type ExpansionRow = {
  id: string;
  city: string;
  outletOrZone: string;
  beautyCategory: string;
  headcount: string;
  experience: string;
  joiningDate: string;
};

const framework = [
  {
    stage: "Stage 1",
    title: "Identify Markets",
    body: "Select cities and operating areas.",
  },
  {
    stage: "Stage 2",
    title: "Define the Service Model",
    body: "Clarify salon-based, at-home or other relevant operations.",
  },
  {
    stage: "Stage 3",
    title: "Select Beauty Categories",
    body: "Identify the professional specializations required.",
  },
  {
    stage: "Stage 4",
    title: "Establish Eligibility",
    body: "Specify skills, experience and training.",
  },
  {
    stage: "Stage 5",
    title: "Set Hiring Volumes",
    body: "Assign headcount by location and category.",
  },
  {
    stage: "Stage 6",
    title: "Review Recruitment Options",
    body: "Assess suitable candidate sourcing opportunities.",
  },
] as const;

const categories = [
  {
    title: "Beauticians",
    body: "For suitable beauty and personal care services.",
    Icon: Sparkles,
  },
  {
    title: "Hair Stylists",
    body: "For relevant hair services.",
    Icon: Scissors,
  },
  {
    title: "Nail Technicians",
    body: "For nail care and styling.",
    Icon: Hand,
  },
  {
    title: "Makeup Professionals",
    body: "For appropriate makeup services.",
    Icon: Heart,
  },
  {
    title: "Wellness Personnel",
    body: "For relevant non-medical wellness roles.",
    Icon: Flower2,
  },
  {
    title: "Salon Support Staff",
    body: "For operational and administrative assistance.",
    Icon: Users,
  },
] as const;

const useCases = [
  {
    title: "New City Launches",
    body: "Initial beauty workforce requirements.",
  },
  {
    title: "Salon Chain Expansion",
    body: "Hiring for additional outlets.",
  },
  {
    title: "At-Home Service Coverage",
    body: "Professional recruitment for new neighborhoods.",
  },
  {
    title: "New Beauty Categories",
    body: "Hiring for added services.",
  },
  {
    title: "Replacement Recruitment",
    body: "Vacancies across established operations.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Share the expansion footprint.",
    body: "Identify cities, outlets and service areas.",
  },
  {
    n: "02",
    title: "Define beauty categories.",
    body: "Specify professional roles and skills.",
  },
  {
    n: "03",
    title: "Confirm hiring volumes.",
    body: "Provide location-specific headcount and joining dates.",
  },
  {
    n: "04",
    title: "Explore recruitment channels.",
    body: "GigKaro assesses relevant candidate sourcing opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The business verifies skills and professional suitability.",
  },
] as const;

const relatedLinks = [
  {
    label: "Beauty Professional Recruitment",
    href: "/beauty-professional-hiring/",
  },
  {
    label: "At-Home Salon Hiring",
    href: "/at-home-salon-professional-hiring/",
  },
  { label: "Salon Staff Recruitment", href: "/salon-staff-recruitment/" },
  { label: "Hair Stylist Hiring", href: "/hair-stylist-hiring/" },
  { label: "Nail Technician Hiring", href: "/nail-technician-hiring/" },
  {
    label: "Multi-City Workforce Hiring",
    href: "/multi-city-workforce-hiring/",
  },
  {
    label: "Spa & Wellness Staff Recruitment",
    href: "/spa-wellness-staff-hiring/",
  },
] as const;

function createRow(): ExpansionRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
    city: "",
    outletOrZone: "",
    beautyCategory: "",
    headcount: "",
    experience: "",
    joiningDate: "",
  };
}

export function BeautyServicesWorkforceExpansionPage() {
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
        row.beautyCategory ||
        row.outletOrZone.trim() ||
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
        row.outletOrZone.trim()
          ? `outlet/zone ${row.outletOrZone.trim()}`
          : null,
        row.beautyCategory || "Category TBD",
        row.headcount.trim()
          ? `${row.headcount.trim()} professionals`
          : null,
        row.experience.trim() ? `experience ${row.experience.trim()}` : null,
        row.joiningDate ? `joining ${row.joiningDate}` : null,
      ].filter(Boolean);
      return parts.join(" · ");
    });

    setDraft({
      city: first?.city.trim() || "",
      areaPincode:
        first?.outletOrZone.trim() || first?.city.trim() || "",
      role: first?.beautyCategory || "",
      headcount: total > 0 ? String(total) : first?.headcount.trim() || "",
      joiningDate: first?.joiningDate || "",
      additionalRequirements: planLines.length
        ? `Beauty workforce expansion planner:\n${planLines.join("\n")}`
        : "",
      eligibility: [
        "Multi-city beauty services expansion hiring. Location-level categories and headcount listed in additional notes.",
        first?.experience.trim()
          ? `Experience focus: ${first.experience.trim()}.`
          : null,
        "Beauty services workforce expansion hiring. Location-level categories and headcount listed in additional notes.",
      ]
        .filter(Boolean)
        .join(" "),
    });
    trackEmployerCta(
      SOURCE,
      "beauty_expansion_planner_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="dwe-page bswe-page">
      <div className="dph-employer-bar">
        <div className="container dph-employer-bar-inner">
          <span>
            <Building2 size={15} aria-hidden />
            Employer hiring
          </span>
          <nav aria-label="Related employer pages">
            {relatedLinks.slice(0, 5).map((link) => (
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
              items={[{ label: "Beauty Services Workforce Expansion" }]}
            />
            <p className="eyebrow">BEAUTY SERVICE NETWORK EXPANSION</p>
            <h1>
              Your Beauty Brand Can Grow Across Cities. Your Professional
              Network Must Grow With It.
            </h1>
            <p className="dss-lead">
              Expanding a beauty business requires more than opening outlets or
              introducing new service areas.
            </p>
            <p>
              Every location needs professionals with the appropriate skills to
              deliver the services offered.
            </p>
            <p>A salon chain may recruit by branch.</p>
            <p>An at-home beauty platform may recruit by neighborhood.</p>
            <p>
              GigKaro helps businesses explore location-specific beauty
              workforce recruitment as they plan expansion.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "plan_beauty_workforce_expansion",
                    "#final-cta",
                  )
                }
              >
                Plan Your Beauty Workforce Expansion
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#framework"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_beauty_hiring_framework",
                    "#framework",
                  )
                }
              >
                Explore the Hiring Framework
              </a>
            </div>
          </div>
          <aside
            className="dwe-hero-panel dwe-hero-panel-live"
            aria-label="Interactive beauty workforce expansion planner"
          >
            <div className="dwe-hero-panel-head">
              <Map size={16} aria-hidden />
              <div>
                <strong>Beauty expansion planner</strong>
                <span>
                  City → outlet or zone → category → professionals — planning
                  brief only
                </span>
              </div>
            </div>
            <div
              className="dwe-hero-table dwe-hero-table-live"
              role="table"
              aria-label="Beauty workforce expansion planner"
            >
              <div className="dwe-hero-table-head" role="row">
                <span role="columnheader">City</span>
                <span role="columnheader">Outlet / service zone</span>
                <span role="columnheader">Beauty category</span>
                <span role="columnheader">Professionals required</span>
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
                    <label
                      className="sr-only"
                      htmlFor={`bswe-hero-city-${row.id}`}
                    >
                      City {index + 1}
                    </label>
                    <input
                      id={`bswe-hero-city-${row.id}`}
                      value={row.city}
                      onChange={(e) =>
                        updateRow(row.id, { city: e.target.value })
                      }
                      placeholder="City"
                    />
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`bswe-hero-zone-${row.id}`}
                    >
                      Outlet or service zone {index + 1}
                    </label>
                    <input
                      id={`bswe-hero-zone-${row.id}`}
                      value={row.outletOrZone}
                      onChange={(e) =>
                        updateRow(row.id, { outletOrZone: e.target.value })
                      }
                      placeholder="Outlet / neighborhood"
                    />
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`bswe-hero-cat-${row.id}`}
                    >
                      Beauty category {index + 1}
                    </label>
                    <select
                      id={`bswe-hero-cat-${row.id}`}
                      value={row.beautyCategory}
                      onChange={(e) =>
                        updateRow(row.id, { beautyCategory: e.target.value })
                      }
                    >
                      <option value="">Select category</option>
                      {beautyServicesWorkforceExpansionRoleOptions.map(
                        (role) => (
                          <option key={role} value={role}>
                            {role}
                          </option>
                        ),
                      )}
                    </select>
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`bswe-hero-count-${row.id}`}
                    >
                      Professionals required {index + 1}
                    </label>
                    <input
                      id={`bswe-hero-count-${row.id}`}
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
        <p className="eyebrow">The expansion challenge</p>
        <h2>
          A New Location Creates Multiple Professional Hiring Requirements.
        </h2>
        <p>
          A beauty business may expand into a new city with several service
          categories.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Skill sets</span>
            <p>Each category may require different skills and experience.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Salon outlets</span>
            <p>
              A new salon outlet may need stylists, beauticians and support
              staff.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">At-home coverage</span>
            <p>
              An at-home service platform may need professionals across multiple
              neighborhoods.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Separate briefs</span>
            <p>
              Recruitment planning should separate these requirements instead of
              treating them as one general vacancy.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Turn expansion targets into category-level hiring requirements before
            recruitment conversations begin.
          </p>
        </aside>
      </section>

      <section className="dwe-framework-band" id="framework">
        <div className="container section dph-block">
          <p className="eyebrow">The beauty expansion framework</p>
          <h2>Plan the Market. Define the Professionals. Build the Hiring Brief.</h2>
          <p className="dph-section-intro">
            This is a planning framework, not a guarantee of workforce
            availability.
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
          <p className="eyebrow">Professional categories</p>
          <h2>Different Services Require Different Professional Networks.</h2>
          <p className="dph-section-intro">
            Employers must verify the required competence for each category.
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

      <section className="container section dph-block bswe-visual-band">
        <div className="bswe-visual-grid">
          <figure className="bswe-visual">
            <img
              src="/images/hiring/beauty-services-workforce-expansion.jpg"
              alt="Beauty workforce training session covering multi-city expansion and professional recruitment planning"
              width={1200}
              height={800}
              decoding="async"
            />
            <figcaption>
              Beauty workforce training and multi-outlet expansion planning.
            </figcaption>
          </figure>
          <div>
            <p className="eyebrow">Hyperlocal expansion</p>
            <h2>
              City-Level Growth Depends on Local Workforce Requirements.
            </h2>
            <p>A company may announce a new market launch.</p>
            <p>
              Actual service operations take place through outlets,
              neighborhoods and defined service zones.
            </p>
            <p>
              GigKaro&apos;s pincode-level approach helps employers describe
              recruitment needs at these local levels.
            </p>
          </div>
        </div>
      </section>

      <section className="container section dph-block" id="expansion-planner">
        <p className="eyebrow">Signature module</p>
        <h2>Beauty Workforce Expansion Planner</h2>
        <p>
          Add multiple cities, outlet or service-zone locations, beauty
          categories, headcount by category, experience requirements and
          expected joining dates. Submit categories, headcount, experience and joining dates in one employer enquiry.
        </p>

        <div className="dss-brief panel dwe-planner">
          <div className="dss-brief-copy">
            <h3>Location and category matrix</h3>
            <p>
              One row per city, outlet or zone and beauty category. Combined
              notes and totals continue into the enquiry form.
            </p>
          </div>
          <div
            className="dwe-planner-table"
            role="table"
            aria-label="Beauty workforce expansion planner"
          >
            <div className="dwe-planner-head" role="row">
              <span role="columnheader">City</span>
              <span role="columnheader">Outlet / service zone</span>
              <span role="columnheader">Beauty category</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Experience</span>
              <span role="columnheader">Joining date</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="dwe-planner-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bswe-city-${row.id}`}>
                    City {index + 1}
                  </label>
                  <input
                    id={`bswe-city-${row.id}`}
                    value={row.city}
                    onChange={(e) =>
                      updateRow(row.id, { city: e.target.value })
                    }
                    placeholder="City"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bswe-zone-${row.id}`}>
                    Outlet or service zone {index + 1}
                  </label>
                  <input
                    id={`bswe-zone-${row.id}`}
                    value={row.outletOrZone}
                    onChange={(e) =>
                      updateRow(row.id, { outletOrZone: e.target.value })
                    }
                    placeholder="Outlet / neighborhood"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bswe-cat-${row.id}`}>
                    Beauty category {index + 1}
                  </label>
                  <select
                    id={`bswe-cat-${row.id}`}
                    value={row.beautyCategory}
                    onChange={(e) =>
                      updateRow(row.id, { beautyCategory: e.target.value })
                    }
                  >
                    <option value="">Select category</option>
                    {beautyServicesWorkforceExpansionRoleOptions.map(
                      (role) => (
                        <option key={role} value={role}>
                          {role}
                        </option>
                      ),
                    )}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bswe-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`bswe-count-${row.id}`}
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
                  <label className="sr-only" htmlFor={`bswe-exp-${row.id}`}>
                    Experience {index + 1}
                  </label>
                  <input
                    id={`bswe-exp-${row.id}`}
                    value={row.experience}
                    onChange={(e) =>
                      updateRow(row.id, { experience: e.target.value })
                    }
                    placeholder="e.g. 2+ years"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bswe-joining-${row.id}`}>
                    Joining date {index + 1}
                  </label>
                  <input
                    id={`bswe-joining-${row.id}`}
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
        <p className="eyebrow">How GigKaro works</p>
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
              "share_beauty_expansion_hiring_plan",
              "#final-cta",
            )
          }
        >
          Share Your Beauty Expansion Hiring Plan
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>
          Hyperlocal Recruitment for Multi-Location Beauty Businesses.
        </h2>
        <ul className="dph-point-list">
          <li>
            GigKaro&apos;s workforce positioning aligns with the local operating
            requirements of beauty marketplaces and salon networks.
          </li>
          <li>
            The objective is to help businesses organize professional
            recruitment by service category and location.
          </li>
          <li>
            GigKaro should not claim to manage market launches, guarantee
            service coverage or certify beauty professionals.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {beautyServicesWorkforceExpansionFaqs.map((item) => (
            <details key={item.question} name="bswe-faq">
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
              Your Next Market Needs More Than a Launch Plan. It Needs the
              People Behind the Service.
            </h2>
            <p>
              Turn beauty expansion priorities into clear local recruitment
              requirements.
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
            id="beauty-services-workforce-expansion-form"
            sourcePage={SOURCE}
            roleOptions={beautyServicesWorkforceExpansionRoleOptions}
            submitLabel="Discuss Beauty Workforce Expansion"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Planning beauty workforce expansion?</strong>
          <small>Share a multi-city hiring brief</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(
              SOURCE,
              "sticky_beauty_expansion_cta",
              "#final-cta",
            )
          }
        >
          Discuss Expansion
        </a>
      </div>
    </article>
  );
}
