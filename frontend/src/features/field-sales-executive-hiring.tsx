"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  BriefcaseBusiness,
  Building2,
  Handshake,
  MapPinned,
  Navigation,
  Plus,
  Store,
  Trash2,
  Users,
  Wallet,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  fieldSalesCompensationOptions,
  fieldSalesExecutiveHiringFaqs,
  fieldSalesExecutiveHiringPath,
  fieldSalesIndustryOptions,
  fieldSalesRoleOptions,
  fieldSalesTravelOptions,
} from "@/data/field-sales-executive-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = fieldSalesExecutiveHiringPath;

type BuilderRow = {
  id: string;
  territory: string;
  role: string;
  industry: string;
  headcount: string;
  experience: string;
  travel: string;
  compensation: string;
  joiningDate: string;
};

const roles = [
  {
    title: "Field Sales Executives",
    body: "For relevant customer or business acquisition responsibilities.",
    Icon: BriefcaseBusiness,
  },
  {
    title: "Territory Sales Representatives",
    body: "For assigned geographic market coverage.",
    Icon: Navigation,
  },
  {
    title: "Retail Sales Representatives",
    body: "For appropriate retailer-facing sales activities.",
    Icon: Store,
  },
  {
    title: "Local Business Development Executives",
    body: "For relevant business outreach.",
    Icon: Handshake,
  },
  {
    title: "Channel Sales Support Personnel",
    body: "For suitable distribution or channel support roles.",
    Icon: Users,
  },
  {
    title: "Sales Activation Assistants",
    body: "For relevant field execution support.",
    Icon: Wallet,
  },
] as const;

const useCases = [
  {
    title: "New Market Entry",
    body: "Recruitment for initial field sales coverage.",
  },
  {
    title: "Territory Expansion",
    body: "Additional sales personnel across areas.",
  },
  {
    title: "Distributor Networks",
    body: "Relevant retailer-facing sales requirements.",
  },
  {
    title: "Consumer Brands",
    body: "Local sales execution roles.",
  },
  {
    title: "Replacement Vacancies",
    body: "Recruitment for existing field positions.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define sales responsibilities.",
    body: "Describe the customer or business segment.",
  },
  {
    n: "02",
    title: "Identify territories.",
    body: "Share geographic coverage requirements.",
  },
  {
    n: "03",
    title: "Confirm eligibility and conditions.",
    body: "Specify experience, travel and compensation.",
  },
  {
    n: "04",
    title: "Explore candidate channels.",
    body: "GigKaro assesses relevant recruitment opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The business verifies suitability and role-specific requirements.",
  },
] as const;

const relatedLinks = [
  {
    label: "Store Promoter Hiring",
    href: "/store-promoter-hiring/",
  },
  {
    label: "Retail Merchandiser Hiring",
    href: "/retail-merchandiser-hiring/",
  },
  {
    label: "Retail Store Staff Hiring",
    href: "/retail-store-staff-hiring/",
  },
  {
    label: "Supermarket Staff Hiring",
    href: "/supermarket-staff-hiring/",
  },
] as const;

function newRow(): BuilderRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    territory: "",
    role: "",
    industry: "",
    headcount: "",
    experience: "",
    travel: "",
    compensation: "",
    joiningDate: "",
  };
}

export function FieldSalesExecutiveHiringPage() {
  const [rows, setRows] = useState<BuilderRow[]>([newRow()]);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);
  const [heroPanel, setHeroPanel] = useState<{
    territory: string;
    role: string;
    headcount: string;
  }>({
    territory: "",
    role: fieldSalesRoleOptions[0],
    headcount: "",
  });

  function updateRow(id: string, patch: Partial<BuilderRow>) {
    setRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function applyHeroPanel() {
    setDraft({
      areaPincode: heroPanel.territory.trim(),
      role: heroPanel.role,
      headcount: heroPanel.headcount.trim(),
      additionalRequirements: [
        "Field sales territory hiring panel:",
        heroPanel.territory.trim()
          ? `Territory: ${heroPanel.territory.trim()}`
          : null,
        heroPanel.role ? `Sales role: ${heroPanel.role}` : null,
      ]
        .filter(Boolean)
        .join("\n"),
      eligibility:
        "Field sales staffing. Confirm experience, travel or vehicle requirements, compensation and any regulated-sales eligibility in the enquiry form.",
    });
    trackEmployerCta(
      SOURCE,
      "field_sales_hero_panel_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  function applyBuilder() {
    const filled = rows.filter(
      (row) =>
        row.role ||
        row.territory.trim() ||
        row.industry ||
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
          row.role || "Field sales role TBD",
          row.territory.trim() || "Territory TBD",
          row.industry ? `Industry: ${row.industry}` : null,
          row.headcount ? `${row.headcount} openings` : null,
          row.experience ? `Experience: ${row.experience}` : null,
          row.travel ? `Travel: ${row.travel}` : null,
          row.compensation ? `Compensation: ${row.compensation}` : null,
          row.joiningDate ? `Joining: ${row.joiningDate}` : null,
        ].filter(Boolean);
        return `Territory requirement ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      areaPincode: primary.territory.trim(),
      role: primary.role || fieldSalesRoleOptions[0],
      headcount:
        totalHeadcount > 0 ? String(totalHeadcount) : primary.headcount.trim(),
      joiningDate: primary.joiningDate,
      vehicleCategory: primary.travel,
      eligibility: [
        primary.industry ? `Industry: ${primary.industry}` : null,
        primary.experience ? `Experience: ${primary.experience}` : null,
        primary.compensation
          ? `Compensation: ${primary.compensation}`
          : null,
        "Employer confirms product knowledge, travel conditions and any regulated-sales eligibility.",
      ]
        .filter(Boolean)
        .join(" · "),
      additionalRequirements: additional
        ? `Field sales territory planner:\n${additional}`
        : "",
    });
    trackEmployerCta(
      SOURCE,
      "field_sales_territory_planner_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="fseh-page">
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

      <section className="fseh-hero">
        <div className="container fseh-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Field Sales Executive Hiring" }]} />
            <p className="eyebrow">FIELD SALES WORKFORCE RECRUITMENT</p>
            <h1>Markets Are Built Through Conversations on the Ground.</h1>
            <p className="dss-lead">
              A business can create a sales strategy from its headquarters.
            </p>
            <p>
              But field execution depends on people meeting retailers,
              customers and business prospects across actual territories.
            </p>
            <p>
              For companies expanding regional sales operations, recruitment
              must reflect market coverage, role responsibilities and local
              operating requirements.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for field
              sales executives and relevant on-ground sales personnel.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_field_sales_executives",
                    "#final-cta",
                  )
                }
              >
                Hire Field Sales Executives
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#hiring-planner"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "define_sales_territories",
                    "#hiring-planner",
                  )
                }
              >
                Define Sales Territories
              </a>
            </div>
            <p className="dph-support-line">
              Territory-level hiring | Travel conditions | Local sales coverage
            </p>
          </div>
          <div className="fseh-hero-media">
            <figure className="fseh-hero-visual">
              <img
                src="/images/hiring/field-sales-executive-hiring.jpg"
                alt="Indian field sales executive meeting a retailer at a neighborhood shop during a territory visit"
                width={960}
                height={1200}
                decoding="async"
              />
              <figcaption>
                Field sales executives covering local territories and outlets.
              </figcaption>
            </figure>
            <aside
              className="fseh-hero-panel"
              aria-label="Territory hiring interface"
            >
              <p className="eyebrow">Territory hiring</p>
              <strong>Territory · role · headcount</strong>
              <div className="fseh-hero-panel-fields">
                <div className="form-field">
                  <label htmlFor="fseh-hero-territory">
                    City or territory
                  </label>
                  <input
                    id="fseh-hero-territory"
                    value={heroPanel.territory}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        territory: e.target.value,
                      }))
                    }
                    placeholder="City / district / zone / pincode"
                  />
                </div>
                <div className="form-field">
                  <label htmlFor="fseh-hero-role">Sales role</label>
                  <select
                    id="fseh-hero-role"
                    value={heroPanel.role}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        role: e.target.value,
                      }))
                    }
                  >
                    {fieldSalesRoleOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field">
                  <label htmlFor="fseh-hero-headcount">Headcount</label>
                  <input
                    id="fseh-hero-headcount"
                    type="number"
                    min={1}
                    max={10000}
                    value={heroPanel.headcount}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        headcount: e.target.value,
                      }))
                    }
                    placeholder="e.g. 5"
                  />
                </div>
              </div>
              <button
                type="button"
                className="button button-primary"
                onClick={applyHeroPanel}
              >
                Continue to enquiry
                <ArrowRight size={15} aria-hidden />
              </button>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The sales operating challenge</p>
        <h2>A Sales Territory Is More Than a Name on a Map.</h2>
        <p>
          Field sales responsibilities vary by business, territory and operating
          conditions.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Role variation</span>
            <p>Field sales responsibilities vary by business.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Retailer visits</span>
            <p>Some roles involve visiting retailers.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Business development</span>
            <p>
              Others focus on direct customer acquisition or local business
              development.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Travel &amp; knowledge</span>
            <p>
              Travel expectations, product knowledge and communication
              requirements may differ.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Employers should define the actual territory and responsibilities
            before recruitment. A generic field sales job description may not
            explain the conditions of the role.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Field sales role categories</p>
          <h2>Recruitment Across On-Ground Sales Operations</h2>
          <p className="dph-section-intro">
            Employers should define product knowledge, travel requirements,
            compensation and any regulated-sales eligibility.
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

      <section className="container section dph-block" id="hiring-planner">
        <p className="eyebrow">Territory-level hiring</p>
        <h2>Recruit Around the Market Your Team Will Cover.</h2>
        <p>
          A company may require sales executives across several districts or
          city zones.
        </p>
        <p>
          Each territory can have different responsibilities and travel
          conditions.
        </p>
        <p>
          GigKaro&apos;s pincode-level approach helps employers describe
          requirements by geographic operating area.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Field Sales Territory Planner
            </h3>
            <p>
              Capture city or territory, sales role, product or industry
              category, headcount, experience expectations, travel or vehicle
              requirements, compensation structure and expected joining date.
              Add multiple territory rows within one employer enquiry.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="Field sales territory planner"
          >
            <div className="hsp-builder-head" role="row">
              <span role="columnheader">City / territory</span>
              <span role="columnheader">Sales role</span>
              <span role="columnheader">Industry</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Experience</span>
              <span role="columnheader">Travel / vehicle</span>
              <span role="columnheader">Compensation</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="hsp-builder-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`fseh-terr-${row.id}`}>
                    City or territory {index + 1}
                  </label>
                  <input
                    id={`fseh-terr-${row.id}`}
                    value={row.territory}
                    onChange={(e) =>
                      updateRow(row.id, { territory: e.target.value })
                    }
                    placeholder="City / district / zone"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`fseh-role-${row.id}`}>
                    Sales role {index + 1}
                  </label>
                  <select
                    id={`fseh-role-${row.id}`}
                    value={row.role}
                    onChange={(e) =>
                      updateRow(row.id, { role: e.target.value })
                    }
                  >
                    <option value="">Select role</option>
                    {fieldSalesRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`fseh-ind-${row.id}`}>
                    Product or industry category {index + 1}
                  </label>
                  <select
                    id={`fseh-ind-${row.id}`}
                    value={row.industry}
                    onChange={(e) =>
                      updateRow(row.id, { industry: e.target.value })
                    }
                  >
                    <option value="">Select industry</option>
                    {fieldSalesIndustryOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`fseh-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`fseh-count-${row.id}`}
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
                  <label className="sr-only" htmlFor={`fseh-exp-${row.id}`}>
                    Experience expectations {index + 1}
                  </label>
                  <input
                    id={`fseh-exp-${row.id}`}
                    value={row.experience}
                    onChange={(e) =>
                      updateRow(row.id, { experience: e.target.value })
                    }
                    placeholder="e.g. 1+ year FMCG"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`fseh-travel-${row.id}`}>
                    Travel or vehicle requirements {index + 1}
                  </label>
                  <select
                    id={`fseh-travel-${row.id}`}
                    value={row.travel}
                    onChange={(e) =>
                      updateRow(row.id, { travel: e.target.value })
                    }
                  >
                    <option value="">Select travel</option>
                    {fieldSalesTravelOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`fseh-comp-${row.id}`}>
                    Compensation structure {index + 1}
                  </label>
                  <select
                    id={`fseh-comp-${row.id}`}
                    value={row.compensation}
                    onChange={(e) =>
                      updateRow(row.id, { compensation: e.target.value })
                    }
                  >
                    <option value="">Select structure</option>
                    {fieldSalesCompensationOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`fseh-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`fseh-join-${row.id}`}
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
                  aria-label={`Remove territory row ${index + 1}`}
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
              Add territory requirement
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
          <h2>Where Field Sales Recruitment Fits</h2>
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
          <h2>From Territory Coverage to Employer Evaluation</h2>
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
                "share_field_sales_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Field Sales Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Hyperlocal Recruitment for Territory-Based Sales Teams.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro helps businesses describe field sales hiring requirements in
            terms of actual market coverage and responsibilities.
          </li>
          <li>
            The objective is to support relevant local candidate sourcing for
            clearly defined roles.
          </li>
          <li>
            GigKaro does not manage sales teams or guarantee revenue outcomes.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {fieldSalesExecutiveHiringFaqs.map((item) => (
            <details key={item.question} name="fseh-faq">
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
              Your Next Market Needs People Who Can Work on the Ground.
            </h2>
            <p>Share your sales territories and workforce requirements.</p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for eligibility,
              product training and onboarding decisions unless otherwise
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
            id="field-sales-executive-hiring-form"
            sourcePage={SOURCE}
            roleOptions={fieldSalesRoleOptions}
            submitLabel="Start Field Sales Recruitment"
            draft={draft}
            extraFields={["eligibility", "vehicleCategory"]}
            vehicleOptions={fieldSalesTravelOptions}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need field sales executives?</strong>
          <small>Share territories and headcount</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_field_sales_cta", "#final-cta")
          }
        >
          Hire Field Sales Executives
        </a>
      </div>
    </article>
  );
}
