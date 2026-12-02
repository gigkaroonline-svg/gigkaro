"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  Calculator,
  ClipboardList,
  Map,
  Package,
  Plus,
  ShoppingBag,
  Store,
  Trash2,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  multiStoreFormatOptions,
  multiStoreShiftOptions,
  multiStoreWorkforceExpansionFaqs,
  multiStoreWorkforceExpansionPath,
  multiStoreWorkforceExpansionRoleOptions,
} from "@/data/multi-store-workforce-expansion";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = multiStoreWorkforceExpansionPath;

type ExpansionRow = {
  id: string;
  city: string;
  storeLocation: string;
  storeFormat: string;
  role: string;
  headcount: string;
  shift: string;
  joiningDate: string;
};

const framework = [
  {
    stage: "Stage 1",
    title: "Identify Store Locations",
    body: "List approved outlets and operating areas.",
  },
  {
    stage: "Stage 2",
    title: "Define Store Formats",
    body: "Clarify relevant operating models.",
  },
  {
    stage: "Stage 3",
    title: "Select Workforce Roles",
    body: "Specify customer-facing and operational positions.",
  },
  {
    stage: "Stage 4",
    title: "Assign Headcount",
    body: "Define vacancies by store and role.",
  },
  {
    stage: "Stage 5",
    title: "Confirm Work Conditions",
    body: "Record shifts, experience and compensation.",
  },
  {
    stage: "Stage 6",
    title: "Review Recruitment Opportunities",
    body: "Assess suitable candidate sourcing channels.",
  },
] as const;

const categories = [
  {
    title: "Retail Sales Associates",
    body: "For relevant customer-facing roles.",
    Icon: Users,
  },
  {
    title: "Store Assistants",
    body: "For routine operational support.",
    Icon: Store,
  },
  {
    title: "Cashiers",
    body: "For billing responsibilities.",
    Icon: Calculator,
  },
  {
    title: "Inventory Personnel",
    body: "For suitable stock management support.",
    Icon: ClipboardList,
  },
  {
    title: "Store Promoters",
    body: "For relevant brand engagement roles.",
    Icon: ShoppingBag,
  },
  {
    title: "Retail Merchandisers",
    body: "For appropriate in-store merchandising work.",
    Icon: Package,
  },
] as const;

const useCases = [
  {
    title: "New Store Launches",
    body: "Initial workforce requirements.",
  },
  {
    title: "Retail Chain Expansion",
    body: "Multi-location hiring.",
  },
  {
    title: "Franchise Outlet Growth",
    body: "Relevant outlet-level recruitment.",
  },
  {
    title: "Replacement Vacancies",
    body: "Hiring across existing stores.",
  },
  {
    title: "Regional Workforce Planning",
    body: "Consolidated recruitment requirements across markets.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Share the store footprint.",
    body: "Identify cities and locations.",
  },
  {
    n: "02",
    title: "Define workforce roles.",
    body: "Specify positions and responsibilities.",
  },
  {
    n: "03",
    title: "Confirm headcount and timing.",
    body: "Provide store-level requirements.",
  },
  {
    n: "04",
    title: "Explore recruitment channels.",
    body: "GigKaro assesses relevant candidate sourcing opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer selection.",
    body: "The retailer verifies suitability and confirms joining.",
  },
] as const;

const relatedLinks = [
  {
    label: "Retail Store Staff Hiring",
    href: "/retail-store-staff-hiring/",
  },
  {
    label: "Supermarket Staff Hiring",
    href: "/supermarket-staff-hiring/",
  },
  {
    label: "Store Promoter Hiring",
    href: "/store-promoter-hiring/",
  },
  {
    label: "Retail Merchandiser Hiring",
    href: "/retail-merchandiser-hiring/",
  },
  {
    label: "Multi-City Workforce Hiring",
    href: "/multi-city-workforce-hiring/",
  },
] as const;

function createRow(): ExpansionRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
    city: "",
    storeLocation: "",
    storeFormat: "",
    role: "",
    headcount: "",
    shift: "",
    joiningDate: "",
  };
}

export function MultiStoreWorkforceExpansionPage() {
  const [rows, setRows] = useState<ExpansionRow[]>([createRow(), createRow()]);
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
        row.storeLocation.trim() ||
        row.role ||
        row.headcount.trim(),
    );
    const total = filled.reduce((sum, row) => {
      const n = Number(row.headcount);
      return Number.isFinite(n) && n > 0 ? sum + n : sum;
    }, 0);
    const first = filled[0];
    const planLines = filled.map((row, index) => {
      const parts = [
        `Store ${index + 1}: ${row.city.trim() || "City TBD"}`,
        row.storeLocation.trim()
          ? `location ${row.storeLocation.trim()}`
          : null,
        row.storeFormat ? `format ${row.storeFormat}` : null,
        row.role || "Role TBD",
        row.headcount.trim() ? `${row.headcount.trim()} openings` : null,
        row.shift ? `shift ${row.shift}` : null,
        row.joiningDate ? `joining ${row.joiningDate}` : null,
      ].filter(Boolean);
      return parts.join(" · ");
    });

    setDraft({
      city: first?.city.trim() || "",
      areaPincode:
        first?.storeLocation.trim() || first?.city.trim() || "",
      role: first?.role || "",
      headcount: total > 0 ? String(total) : first?.headcount.trim() || "",
      joiningDate: first?.joiningDate || "",
      shiftSchedule: first?.shift || "",
      additionalRequirements: planLines.length
        ? `Multi-store expansion planner:\n${planLines.join("\n")}`
        : "",
      eligibility:
        "Multi-store retail workforce expansion hiring. Store-level roles and headcount listed in additional notes.",
    });
    trackEmployerCta(
      SOURCE,
      "multi_store_expansion_planner_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="dwe-page mswe-page">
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
              items={[{ label: "Multi-Store Workforce Expansion" }]}
            />
            <p className="eyebrow">MULTI-LOCATION RETAIL WORKFORCE</p>
            <h1>
              Opening More Stores Is a Growth Plan. Staffing Them Is an
              Operating Plan.
            </h1>
            <p className="dss-lead">
              A retail business may plan to expand into new neighborhoods,
              cities or regions.
            </p>
            <p>Each new store creates workforce requirements.</p>
            <p>
              Existing locations may also need replacement personnel or
              additional teams.
            </p>
            <p>
              For retail chains, recruitment must be organized around the
              stores where employees will actually work.
            </p>
            <p>
              GigKaro helps businesses explore location-specific frontline
              recruitment for multi-store operations and expansion.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "plan_multi_store_hiring",
                    "#final-cta",
                  )
                }
              >
                Plan Multi-Store Hiring
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#framework"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_workforce_framework",
                    "#framework",
                  )
                }
              >
                Explore the Workforce Framework
              </a>
            </div>
          </div>
          <aside
            className="dwe-hero-panel dwe-hero-panel-live"
            aria-label="Interactive multi-store expansion planning interface"
          >
            <div className="dwe-hero-panel-head">
              <Map size={16} aria-hidden />
              <div>
                <strong>Multi-store expansion planner</strong>
                <span>
                  City → store → role → headcount → joining — planning brief
                  only
                </span>
              </div>
            </div>
            <div
              className="dwe-hero-table dwe-hero-table-live"
              role="table"
              aria-label="Multi-store expansion planner"
            >
              <div className="dwe-hero-table-head" role="row">
                <span role="columnheader">City</span>
                <span role="columnheader">Store location</span>
                <span role="columnheader">Role</span>
                <span role="columnheader">Headcount</span>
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
                      htmlFor={`mswe-hero-city-${row.id}`}
                    >
                      City {index + 1}
                    </label>
                    <input
                      id={`mswe-hero-city-${row.id}`}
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
                      htmlFor={`mswe-hero-store-${row.id}`}
                    >
                      Store location {index + 1}
                    </label>
                    <input
                      id={`mswe-hero-store-${row.id}`}
                      value={row.storeLocation}
                      onChange={(e) =>
                        updateRow(row.id, { storeLocation: e.target.value })
                      }
                      placeholder="Outlet / locality"
                    />
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`mswe-hero-role-${row.id}`}
                    >
                      Role {index + 1}
                    </label>
                    <select
                      id={`mswe-hero-role-${row.id}`}
                      value={row.role}
                      onChange={(e) =>
                        updateRow(row.id, { role: e.target.value })
                      }
                    >
                      <option value="">Select role</option>
                      {multiStoreWorkforceExpansionRoleOptions.map((role) => (
                        <option key={role} value={role}>
                          {role}
                        </option>
                      ))}
                    </select>
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`mswe-hero-count-${row.id}`}
                    >
                      Headcount {index + 1}
                    </label>
                    <input
                      id={`mswe-hero-count-${row.id}`}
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
                    aria-label={`Remove store row ${index + 1}`}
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
              Structure store-level briefs before recruitment conversations —
              without inventing candidate supply.
            </p>
          </aside>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The expansion challenge</p>
        <h2>A Retail Expansion Plan Becomes Many Local Hiring Requirements.</h2>
        <p>
          A company may plan to open several stores. But the total number of
          new locations does not explain the recruitment requirement.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Store formats</span>
            <p>Different store formats need different roles.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Schedules</span>
            <p>Different locations may operate different schedules.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Launch teams</span>
            <p>
              Some stores may require initial teams while others need
              replacement hiring.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Local briefs</span>
            <p>
              Recruitment planning should therefore be organized by store, role
              and timing.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Turn expansion targets into store-level hiring requirements before
            recruitment conversations begin.
          </p>
        </aside>
      </section>

      <section className="dwe-framework-band" id="framework">
        <div className="container section dph-block">
          <p className="eyebrow">The multi-store hiring framework</p>
          <h2>Turn Expansion Targets Into Clear Workforce Requirements.</h2>
          <p className="dph-section-intro">
            This framework supports planning; it does not guarantee store launch
            readiness.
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
          <p className="eyebrow">Workforce categories</p>
          <h2>Recruitment Across Multi-Store Operations</h2>
          <p className="dph-section-intro">
            Employers should define the role and store-level requirements
            separately.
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

      <section className="container section dph-block mswe-visual-band">
        <div className="mswe-visual-grid">
          <figure className="mswe-visual">
            <img
              src="/images/hiring/multi-store-workforce-expansion.jpg"
              alt="Retail operations leaders reviewing a multi-store workforce expansion plan inside a supermarket aisle"
              width={1200}
              height={800}
              decoding="async"
            />
            <figcaption>
              Retail expansion workforce planning across Indian store networks.
            </figcaption>
          </figure>
          <div>
            <p className="eyebrow">Location-level workforce planning</p>
            <h2>Every Store Is a Recruitment Location.</h2>
            <p>A retailer may operate across several cities.</p>
            <p>
              Within each city, vacancies may be distributed across multiple
              neighborhoods.
            </p>
            <p>
              GigKaro&apos;s pincode-level approach helps employers describe
              these requirements at the relevant local level.
            </p>
          </div>
        </div>
      </section>

      <section className="container section dph-block" id="expansion-planner">
        <p className="eyebrow">Signature module</p>
        <h2>Multi-Store Expansion Planner</h2>
        <p>
          Add multiple cities, store locations, store formats, roles and
          headcount, shift requirements and expected joining dates. This
          interface collects multi-store requirements in one employer enquiry.
        </p>

        <div className="dss-brief panel dwe-planner">
          <div className="dss-brief-copy">
            <h3>City, store and role matrix</h3>
            <p>
              One row per city, outlet and role. Combined notes and totals
              continue into the enquiry form.
            </p>
          </div>
          <div
            className="dwe-planner-table"
            role="table"
            aria-label="Multi-store expansion planner"
          >
            <div className="dwe-planner-head" role="row">
              <span role="columnheader">City</span>
              <span role="columnheader">Store location</span>
              <span role="columnheader">Store format</span>
              <span role="columnheader">Role</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Shift</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="dwe-planner-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`mswe-city-${row.id}`}>
                    City {index + 1}
                  </label>
                  <input
                    id={`mswe-city-${row.id}`}
                    value={row.city}
                    onChange={(e) =>
                      updateRow(row.id, { city: e.target.value })
                    }
                    placeholder="City"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`mswe-store-${row.id}`}>
                    Store location {index + 1}
                  </label>
                  <input
                    id={`mswe-store-${row.id}`}
                    value={row.storeLocation}
                    onChange={(e) =>
                      updateRow(row.id, { storeLocation: e.target.value })
                    }
                    placeholder="Outlet / locality / pincode"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`mswe-format-${row.id}`}>
                    Store format {index + 1}
                  </label>
                  <select
                    id={`mswe-format-${row.id}`}
                    value={row.storeFormat}
                    onChange={(e) =>
                      updateRow(row.id, { storeFormat: e.target.value })
                    }
                  >
                    <option value="">Select format</option>
                    {multiStoreFormatOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`mswe-role-${row.id}`}>
                    Role {index + 1}
                  </label>
                  <select
                    id={`mswe-role-${row.id}`}
                    value={row.role}
                    onChange={(e) =>
                      updateRow(row.id, { role: e.target.value })
                    }
                  >
                    <option value="">Select role</option>
                    {multiStoreWorkforceExpansionRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`mswe-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`mswe-count-${row.id}`}
                    type="number"
                    min={1}
                    max={10000}
                    value={row.headcount}
                    onChange={(e) =>
                      updateRow(row.id, { headcount: e.target.value })
                    }
                    placeholder="e.g. 8"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`mswe-shift-${row.id}`}>
                    Shift requirements {index + 1}
                  </label>
                  <select
                    id={`mswe-shift-${row.id}`}
                    value={row.shift}
                    onChange={(e) =>
                      updateRow(row.id, { shift: e.target.value })
                    }
                  >
                    <option value="">Select shift</option>
                    {multiStoreShiftOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`mswe-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`mswe-join-${row.id}`}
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
          <div className="dwe-planner-actions">
            <button
              type="button"
              className="button button-outline"
              onClick={() => setRows((prev) => [...prev, createRow()])}
            >
              <Plus size={16} aria-hidden />
              Add city / store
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
          <h2>Expansion Plans Need Store-Level Hiring Briefs.</h2>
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
        <h2>One Expansion Plan. Store-Specific Requirements.</h2>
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
              "share_multi_store_hiring_plan",
              "#final-cta",
            )
          }
        >
          Share Your Multi-Store Hiring Plan
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>National Retail Ambition. Local Workforce Requirements.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro&apos;s hyperlocal recruitment positioning aligns with the
            operating needs of distributed retail businesses.
          </li>
          <li>
            The objective is to help employers organize workforce recruitment
            around actual store locations and roles.
          </li>
          <li>
            GigKaro does not claim to manage retail expansion, guarantee
            staffing or operate stores.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {multiStoreWorkforceExpansionFaqs.map((item) => (
            <details key={item.question} name="mswe-faq">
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
              Your Next Store Opening Needs a Workforce Plan Behind It.
            </h2>
            <p>
              Turn your retail expansion requirements into clear local
              recruitment briefs.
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
            id="multi-store-workforce-expansion-form"
            sourcePage={SOURCE}
            roleOptions={multiStoreWorkforceExpansionRoleOptions}
            submitLabel="Discuss Multi-Store Workforce Hiring"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Planning multi-store hiring?</strong>
          <small>Share a store-level expansion brief</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_multi_store_cta", "#final-cta")
          }
        >
          Plan Hiring
        </a>
      </div>
    </article>
  );
}
