"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  CreditCard,
  Headphones,
  MapPinned,
  Package,
  Plus,
  ShoppingBag,
  Trash2,
  Users,
  Warehouse,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  retailStoreFormatOptions,
  retailStoreRoleOptions,
  retailStoreShiftOptions,
  retailStoreStaffHiringFaqs,
  retailStoreStaffHiringPath,
} from "@/data/retail-store-staff-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = retailStoreStaffHiringPath;

type BuilderRow = {
  id: string;
  storeLocation: string;
  storeFormat: string;
  role: string;
  headcount: string;
  shiftRequirements: string;
  experience: string;
  joiningDate: string;
};

const roles = [
  {
    title: "Retail Sales Associates",
    body: "Support customer assistance and product sales.",
    Icon: ShoppingBag,
  },
  {
    title: "Store Assistants",
    body: "Support routine store activities.",
    Icon: Users,
  },
  {
    title: "Cashiers",
    body: "Handle relevant billing and payment responsibilities.",
    Icon: CreditCard,
  },
  {
    title: "Stockroom Personnel",
    body: "Support stock handling and organization.",
    Icon: Warehouse,
  },
  {
    title: "Inventory Assistants",
    body: "Assist with counts, records and replenishment.",
    Icon: Package,
  },
  {
    title: "Customer Service Personnel",
    body: "Support relevant in-store customer enquiries.",
    Icon: Headphones,
  },
] as const;

const useCases = [
  {
    title: "New Store Openings",
    body: "Initial recruitment for new retail locations.",
  },
  {
    title: "Multi-Store Chains",
    body: "Separate requirements across outlets.",
  },
  {
    title: "Replacement Vacancies",
    body: "Recruitment for existing positions.",
  },
  {
    title: "Additional Shifts",
    body: "Hiring for revised operating schedules.",
  },
  {
    title: "Regional Expansion",
    body: "Workforce requirements for new markets.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Identify store locations.",
    body: "Share outlets and reporting addresses.",
  },
  {
    n: "02",
    title: "Define workforce roles.",
    body: "Specify responsibilities and headcount.",
  },
  {
    n: "03",
    title: "Confirm working conditions.",
    body: "Clarify shifts, experience and compensation.",
  },
  {
    n: "04",
    title: "Explore recruitment channels.",
    body: "GigKaro assesses relevant candidate sourcing opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The retailer verifies candidate suitability and confirms joining.",
  },
] as const;

const relatedLinks = [
  {
    label: "Retail Merchandiser Hiring",
    href: "/retail-merchandiser-hiring/",
  },
  {
    label: "Multi-Store Workforce Expansion",
    href: "/multi-store-workforce-expansion/",
  },
  {
    label: "Store Promoter Hiring",
    href: "/store-promoter-hiring/",
  },
  {
    label: "Supermarket Staff Hiring",
    href: "/supermarket-staff-hiring/",
  },
] as const;

function newRow(): BuilderRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    storeLocation: "",
    storeFormat: "",
    role: "",
    headcount: "",
    shiftRequirements: "",
    experience: "",
    joiningDate: "",
  };
}

export function RetailStoreStaffHiringPage() {
  const [rows, setRows] = useState<BuilderRow[]>([newRow()]);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);
  const [heroPanel, setHeroPanel] = useState<{
    storeLocation: string;
    role: string;
    headcount: string;
  }>({
    storeLocation: "",
    role: retailStoreRoleOptions[0],
    headcount: "",
  });

  function updateRow(id: string, patch: Partial<BuilderRow>) {
    setRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function applyHeroPanel() {
    setDraft({
      areaPincode: heroPanel.storeLocation.trim(),
      role: heroPanel.role,
      headcount: heroPanel.headcount.trim(),
      additionalRequirements: heroPanel.storeLocation.trim()
        ? `Retail hero hiring panel:\nStore location: ${heroPanel.storeLocation.trim()}`
        : "Retail hero hiring panel",
      eligibility:
        "Retail store staffing. Confirm shift, experience and compensation in the enquiry form.",
    });
    trackEmployerCta(SOURCE, "retail_hero_panel_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  function applyBuilder() {
    const filled = rows.filter(
      (row) =>
        row.role ||
        row.storeLocation.trim() ||
        row.storeFormat ||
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
          row.role || "Retail role TBD",
          row.storeLocation.trim() || "Store location TBD",
          row.storeFormat ? `Format: ${row.storeFormat}` : null,
          row.headcount ? `${row.headcount} openings` : null,
          row.experience ? `Experience: ${row.experience}` : null,
          row.shiftRequirements ? `Shift: ${row.shiftRequirements}` : null,
          row.joiningDate ? `Joining: ${row.joiningDate}` : null,
        ].filter(Boolean);
        return `Store requirement ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      areaPincode: primary.storeLocation.trim(),
      role: primary.role || retailStoreRoleOptions[0],
      headcount:
        totalHeadcount > 0 ? String(totalHeadcount) : primary.headcount.trim(),
      joiningDate: primary.joiningDate,
      shiftSchedule: primary.shiftRequirements,
      eligibility: [
        primary.storeFormat ? `Store format: ${primary.storeFormat}` : null,
        primary.experience ? `Experience: ${primary.experience}` : null,
        primary.shiftRequirements
          ? `Shift: ${primary.shiftRequirements}`
          : null,
      ]
        .filter(Boolean)
        .join(" · "),
      additionalRequirements: additional
        ? `Retail store hiring planner:\n${additional}`
        : "",
    });
    trackEmployerCta(
      SOURCE,
      "retail_store_hiring_planner_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="rss-page">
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

      <section className="rss-hero">
        <div className="container rss-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Retail Store Staff Hiring" }]} />
            <p className="eyebrow">RETAIL WORKFORCE RECRUITMENT</p>
            <h1>Every Store Opening Needs More Than Shelves and Signage.</h1>
            <p className="dss-lead">
              A retail business can secure a location, build an attractive store
              and prepare its inventory.
            </p>
            <p>
              But opening the doors also requires people who can support
              customers, manage merchandise and keep daily operations moving.
            </p>
            <p>
              For retailers operating across one or multiple locations,
              recruitment must reflect the responsibilities and workforce
              requirements of each store.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for retail
              store personnel.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_retail_store_staff",
                    "#final-cta",
                  )
                }
              >
                Hire Retail Store Staff
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#roles"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_retail_workforce_roles",
                    "#roles",
                  )
                }
              >
                Explore Retail Workforce Roles
              </a>
            </div>
            <p className="dph-support-line">
              Store-level requirements | Frontline recruitment | Multi-location
              hiring
            </p>
          </div>
          <div className="rss-hero-media">
            <figure className="rss-hero-visual">
              <img
                src="/images/hiring/retail-store-staff-hiring.jpg"
                alt="Retail staff participating in a store onboarding session inside a modern Indian supermarket aisle"
                width={960}
                height={1200}
                decoding="async"
              />
              <figcaption>
                Retail store floor staffing across Indian outlets.
              </figcaption>
            </figure>
            <aside
              className="rss-hero-panel"
              aria-label="Compact retail hiring panel"
            >
              <p className="eyebrow">Hiring panel</p>
              <strong>Store location · role · headcount</strong>
              <div className="rss-hero-panel-fields">
                <div className="form-field">
                  <label htmlFor="rss-hero-location">Store location</label>
                  <input
                    id="rss-hero-location"
                    value={heroPanel.storeLocation}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        storeLocation: e.target.value,
                      }))
                    }
                    placeholder="Store / pincode / locality"
                  />
                </div>
                <div className="form-field">
                  <label htmlFor="rss-hero-role">Role</label>
                  <select
                    id="rss-hero-role"
                    value={heroPanel.role}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        role: e.target.value,
                      }))
                    }
                  >
                    {retailStoreRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field">
                  <label htmlFor="rss-hero-headcount">Headcount</label>
                  <input
                    id="rss-hero-headcount"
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
                    placeholder="e.g. 6"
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
        <p className="eyebrow">The operating problem</p>
        <h2>A Store Is a Location. Its Workforce Is an Operating Requirement.</h2>
        <p>
          Retail staffing requirements vary by format, store size, customer
          activity and operating schedule.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Launch teams</span>
            <p>A new store may need an initial team.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Replacements</span>
            <p>An established location may require replacement personnel.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Shift coverage</span>
            <p>
              Another outlet may need additional associates for a revised shift.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Distinct briefs</span>
            <p>These are distinct recruitment requirements.</p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            A broad request for retail manpower may not explain the roles,
            schedules or experience needed. Recruitment should begin with the
            actual store.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Retail workforce categories</p>
          <h2>The People Behind Store Operations</h2>
          <p className="dph-section-intro">
            Employers should define experience, equipment familiarity, shift
            requirements and compensation.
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

      <section className="rss-location-band">
        <div className="container section dph-block">
          <p className="eyebrow">Store-level hiring</p>
          <h2>One Retail Brand. Different Workforce Requirements.</h2>
          <p>
            A multi-store retailer may have vacancies across different
            neighborhoods or cities.
          </p>
          <p>
            Each store can have different roles and headcount requirements.
          </p>
          <p>
            GigKaro&apos;s pincode-level recruitment approach helps employers
            describe vacancies around actual store locations.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="hiring-planner">
        <p className="eyebrow">Signature module</p>
        <h2>Retail Store Hiring Planner</h2>
        <p>
          Capture store location or pincode, store format, required roles,
          headcount by role, shift requirements, experience expectations and
          expected joining date. Add multiple store rows when hiring across
          outlets.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Multi-store retail workforce
              requirement
            </h3>
            <p>
              One row per store and role. Totals feed the enquiry form — this is
              totals feed your multi-property hiring enquiry.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="Retail store hiring planner"
          >
            <div className="hsp-builder-head" role="row">
              <span role="columnheader">Store location / pincode</span>
              <span role="columnheader">Store format</span>
              <span role="columnheader">Required role</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Shift requirements</span>
              <span role="columnheader">Experience</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="hsp-builder-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rss-loc-${row.id}`}>
                    Store location or pincode {index + 1}
                  </label>
                  <input
                    id={`rss-loc-${row.id}`}
                    value={row.storeLocation}
                    onChange={(e) =>
                      updateRow(row.id, { storeLocation: e.target.value })
                    }
                    placeholder="Store / pincode / locality"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rss-format-${row.id}`}>
                    Store format {index + 1}
                  </label>
                  <select
                    id={`rss-format-${row.id}`}
                    value={row.storeFormat}
                    onChange={(e) =>
                      updateRow(row.id, { storeFormat: e.target.value })
                    }
                  >
                    <option value="">Select format</option>
                    {retailStoreFormatOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rss-role-${row.id}`}>
                    Required role {index + 1}
                  </label>
                  <select
                    id={`rss-role-${row.id}`}
                    value={row.role}
                    onChange={(e) =>
                      updateRow(row.id, { role: e.target.value })
                    }
                  >
                    <option value="">Select role</option>
                    {retailStoreRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rss-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`rss-count-${row.id}`}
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
                  <label className="sr-only" htmlFor={`rss-shift-${row.id}`}>
                    Shift requirements {index + 1}
                  </label>
                  <select
                    id={`rss-shift-${row.id}`}
                    value={row.shiftRequirements}
                    onChange={(e) =>
                      updateRow(row.id, {
                        shiftRequirements: e.target.value,
                      })
                    }
                  >
                    <option value="">Select shift</option>
                    {retailStoreShiftOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rss-exp-${row.id}`}>
                    Experience expectations {index + 1}
                  </label>
                  <input
                    id={`rss-exp-${row.id}`}
                    value={row.experience}
                    onChange={(e) =>
                      updateRow(row.id, { experience: e.target.value })
                    }
                    placeholder="e.g. 1+ year retail"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rss-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`rss-join-${row.id}`}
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
                  aria-label={`Remove store row ${index + 1}`}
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
              Add store requirement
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
          <h2>Where Retail Store Recruitment Fits</h2>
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
          <h2>From Store Locations to Employer Evaluation</h2>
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
                "share_retail_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Retail Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>
          Local Recruitment for Retail Businesses That Operate Through Stores.
        </h2>
        <ul className="dph-point-list">
          <li>
            GigKaro focuses on gig and frontline workforce requirements.
          </li>
          <li>
            For retail businesses, this means organizing recruitment around the
            stores where work actually takes place.
          </li>
          <li>
            The objective is to support relevant local candidate sourcing for
            defined store vacancies.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {retailStoreStaffHiringFaqs.map((item) => (
            <details key={item.question} name="rss-faq">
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
            <h2>Your Next Store Needs the People Behind Its Operations.</h2>
            <p>
              Tell GigKaro where your stores operate and which roles you need to
              fill.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for eligibility,
              training and onboarding decisions unless otherwise agreed.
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
            id="retail-store-staff-hiring-form"
            sourcePage={SOURCE}
            roleOptions={retailStoreRoleOptions}
            submitLabel="Start Retail Staff Recruitment"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need retail store staff?</strong>
          <small>Share store roles and headcount</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_retail_store_cta", "#final-cta")
          }
        >
          Hire Retail Staff
        </a>
      </div>
    </article>
  );
}
