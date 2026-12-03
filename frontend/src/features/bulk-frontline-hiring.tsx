"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Bike,
  Building2,
  ClipboardList,
  Copy,
  Map,
  Package,
  Plus,
  ShoppingBag,
  Store,
  Trash2,
  Truck,
  Users,
  UtensilsCrossed,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  bulkFrontlineHiringFaqs,
  bulkFrontlineHiringPath,
  bulkFrontlineHiringRoleOptions,
  bulkFrontlineShiftOptions,
} from "@/data/bulk-frontline-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = bulkFrontlineHiringPath;

type MatrixRow = {
  id: string;
  city: string;
  workLocation: string;
  role: string;
  headcount: string;
  shift: string;
  compensation: string;
  joiningDate: string;
};

const categories = [
  {
    title: "Delivery Partners and Riders",
    body: "For relevant last-mile and hyperlocal delivery requirements.",
    Icon: Bike,
  },
  {
    title: "Warehouse Associates",
    body: "For suitable warehouse and logistics operations.",
    Icon: Package,
  },
  {
    title: "Pickers and Packers",
    body: "For relevant fulfillment activities.",
    Icon: ClipboardList,
  },
  {
    title: "Retail Store Personnel",
    body: "For customer-facing and operational store roles.",
    Icon: Store,
  },
  {
    title: "Drivers",
    body: "For appropriate transport roles, subject to required licensing and eligibility.",
    Icon: Truck,
  },
  {
    title: "Field Sales Personnel",
    body: "For relevant on-ground sales responsibilities.",
    Icon: ShoppingBag,
  },
  {
    title: "Hospitality and Food-Service Staff",
    body: "For suitable restaurant, kitchen and hospitality support roles.",
    Icon: UtensilsCrossed,
  },
] as const;

const framework = [
  {
    stage: "01",
    title: "Define the Roles",
    body: "List each frontline job category.",
  },
  {
    stage: "02",
    title: "Map the Locations",
    body: "Identify work sites and operating areas.",
  },
  {
    stage: "03",
    title: "Assign Headcount",
    body: "Specify required numbers by role and location.",
  },
  {
    stage: "04",
    title: "Confirm Eligibility",
    body: "Clarify experience, documentation and other job conditions.",
  },
  {
    stage: "05",
    title: "Establish Joining Priorities",
    body: "Identify expected joining dates.",
  },
  {
    stage: "06",
    title: "Explore Recruitment Channels",
    body: "GigKaro assesses relevant candidate sourcing opportunities.",
  },
] as const;

const useCases = [
  {
    title: "Warehouse Network Expansion",
    body: "Recruitment across logistics facilities.",
  },
  {
    title: "Delivery Operations Growth",
    body: "Rider and delivery workforce requirements.",
  },
  {
    title: "Retail Store Rollouts",
    body: "Store-level frontline recruitment.",
  },
  {
    title: "Seasonal Business Requirements",
    body: "Hiring plans for defined operating periods.",
  },
  {
    title: "Multi-City Operations",
    body: "Consolidated workforce requirements across markets.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Share your bulk hiring requirement.",
    body: "Provide roles, locations and headcount.",
  },
  {
    n: "02",
    title: "Confirm the working conditions.",
    body: "Specify compensation, eligibility and joining expectations.",
  },
  {
    n: "03",
    title: "Review recruitment feasibility.",
    body: "GigKaro assesses relevant sourcing opportunities.",
  },
  {
    n: "04",
    title: "Evaluate candidates.",
    body: "The employer confirms suitability through its selection process.",
  },
  {
    n: "05",
    title: "Confirm hiring outcomes.",
    body: "Commercial terms and joining confirmation follow the agreed engagement.",
  },
] as const;

const relatedLinks = [
  {
    label: "Hyperlocal Workforce Infrastructure",
    href: "/hyperlocal-workforce-infrastructure/",
  },
  { label: "Pincode-Level Hiring", href: "/pincode-level-hiring/" },
  {
    label: "Multi-City Workforce Hiring",
    href: "/multi-city-workforce-hiring/",
  },
  {
    label: "Frontline Hiring Cost Calculator",
    href: "/tools/frontline-hiring-cost-calculator/",
  },
  {
    label: "Gig Workforce Planner",
    href: "/tools/gig-workforce-planner/",
  },
  {
    label: "Frontline Recruitment vs Staffing",
    href: "/compare/frontline-recruitment-vs-staffing/",
  },
  {
    label: "Frontline Workforce Attrition Planning",
    href: "/frontline-workforce-attrition-planning/",
  },
] as const;

let rowSeq = 0;

function createRow(seed?: Partial<MatrixRow>): MatrixRow {
  rowSeq += 1;
  return {
    id: `bfh-row-${rowSeq}`,
    city: seed?.city || "",
    workLocation: seed?.workLocation || "",
    role: seed?.role || "",
    headcount: seed?.headcount || "",
    shift: seed?.shift || "",
    compensation: seed?.compensation || "",
    joiningDate: seed?.joiningDate || "",
  };
}

function initialRows(): MatrixRow[] {
  return [
    {
      id: "bfh-row-a",
      city: "",
      workLocation: "",
      role: "",
      headcount: "",
      shift: "",
      compensation: "",
      joiningDate: "",
    },
    {
      id: "bfh-row-b",
      city: "",
      workLocation: "",
      role: "",
      headcount: "",
      shift: "",
      compensation: "",
      joiningDate: "",
    },
  ];
}

export function BulkFrontlineHiringPage() {
  const [rows, setRows] = useState<MatrixRow[]>(initialRows);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function updateRow(id: string, patch: Partial<MatrixRow>) {
    setRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function duplicateRow(id: string) {
    const source = rows.find((row) => row.id === id);
    if (!source) return;
    setRows((prev) => {
      const index = prev.findIndex((row) => row.id === id);
      const next = [...prev];
      next.splice(
        index + 1,
        0,
        createRow({
          city: source.city,
          workLocation: source.workLocation,
          role: source.role,
          headcount: source.headcount,
          shift: source.shift,
          compensation: source.compensation,
          joiningDate: source.joiningDate,
        }),
      );
      return next;
    });
    trackEmployerCta(SOURCE, "bulk_matrix_duplicate_row");
  }

  function applyMatrix() {
    const filled = rows.filter(
      (row) =>
        row.city.trim() ||
        row.workLocation.trim() ||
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
        `Row ${index + 1}: ${row.city.trim() || "City TBD"}`,
        row.workLocation.trim()
          ? `location ${row.workLocation.trim()}`
          : null,
        row.role || "Role TBD",
        row.headcount.trim() ? `${row.headcount.trim()} openings` : null,
        row.shift ? `shift ${row.shift}` : null,
        row.compensation.trim()
          ? `compensation ${row.compensation.trim()}`
          : null,
        row.joiningDate ? `joining ${row.joiningDate}` : null,
      ].filter(Boolean);
      return parts.join(" · ");
    });

    setDraft({
      city: first?.city.trim() || "",
      areaPincode:
        first?.workLocation.trim() || first?.city.trim() || "",
      role: first?.role || "",
      headcount: total > 0 ? String(total) : first?.headcount.trim() || "",
      joiningDate: first?.joiningDate || "",
      shiftSchedule: first?.shift || "",
      additionalRequirements: planLines.length
        ? `Bulk hiring requirement matrix:\n${planLines.join("\n")}`
        : "",
      eligibility:
        "Bulk frontline hiring enquiry. Role and location rows listed in additional notes.",
    });
    trackEmployerCta(SOURCE, "bulk_matrix_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="dwe-page bfh-page">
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
            <Breadcrumb items={[{ label: "Bulk Frontline Hiring" }]} />
            <p className="eyebrow">HIGH-VOLUME FRONTLINE RECRUITMENT</p>
            <h1>
              Hiring One Person Is Recruitment. Hiring Across Locations Is an
              Operating Challenge.
            </h1>
            <p className="dss-lead">
              When a business needs frontline employees across several
              locations, the challenge extends beyond posting vacancies.
            </p>
            <p>
              Each site may have different roles, headcount, shift conditions
              and joining requirements.
            </p>
            <p>A warehouse needs operational personnel.</p>
            <p>A delivery business needs riders.</p>
            <p>A retail chain needs store-level teams.</p>
            <p>
              GigKaro helps businesses explore location-specific recruitment for
              bulk frontline workforce requirements.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "submit_bulk_hiring_requirement",
                    "#final-cta",
                  )
                }
              >
                Submit a Bulk Hiring Requirement
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#categories"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_frontline_categories",
                    "#categories",
                  )
                }
              >
                Explore Frontline Workforce Categories
              </a>
            </div>
            <p className="dph-support-line">
              Multi-role hiring | Location-specific requirements | Frontline
              recruitment
            </p>
          </div>
          <aside
            className="dwe-hero-panel dwe-hero-panel-live"
            aria-label="Interactive bulk hiring brief"
          >
            <div className="dwe-hero-panel-head">
              <Map size={16} aria-hidden />
              <div>
                <strong>Bulk hiring brief</strong>
                <span>
                  Location → role → headcount for your bulk hiring brief
                </span>
              </div>
            </div>
            <div
              className="dwe-hero-table dwe-hero-table-live"
              role="table"
              aria-label="Bulk hiring brief"
            >
              <div className="dwe-hero-table-head" role="row">
                <span role="columnheader">City</span>
                <span role="columnheader">Location</span>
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
                      htmlFor={`bfh-hero-city-${row.id}`}
                    >
                      City {index + 1}
                    </label>
                    <input
                      id={`bfh-hero-city-${row.id}`}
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
                      htmlFor={`bfh-hero-loc-${row.id}`}
                    >
                      Work location {index + 1}
                    </label>
                    <input
                      id={`bfh-hero-loc-${row.id}`}
                      value={row.workLocation}
                      onChange={(e) =>
                        updateRow(row.id, { workLocation: e.target.value })
                      }
                      placeholder="Site / pincode"
                    />
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`bfh-hero-role-${row.id}`}
                    >
                      Role {index + 1}
                    </label>
                    <select
                      id={`bfh-hero-role-${row.id}`}
                      value={row.role}
                      onChange={(e) =>
                        updateRow(row.id, { role: e.target.value })
                      }
                    >
                      <option value="">Select role</option>
                      {bulkFrontlineHiringRoleOptions.map((role) => (
                        <option key={role} value={role}>
                          {role}
                        </option>
                      ))}
                    </select>
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`bfh-hero-count-${row.id}`}
                    >
                      Headcount {index + 1}
                    </label>
                    <input
                      id={`bfh-hero-count-${row.id}`}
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
                    aria-label={`Remove row ${index + 1}`}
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
                  trackEmployerCta(SOURCE, "hero_brief_add_row");
                }}
              >
                <Plus size={15} aria-hidden />
                Add row
              </button>
              <button
                type="button"
                className="button button-primary"
                onClick={applyMatrix}
              >
                Continue to enquiry
                <ArrowRight size={15} aria-hidden />
              </button>
            </div>
            <p>
              Structure multi-location briefs before recruitment conversations —
              without inventing candidate supply.
            </p>
          </aside>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The bulk hiring problem</p>
        <h2>High-Volume Hiring Is Not One Large Vacancy.</h2>
        <p>
          A company may require hundreds of workers across several locations.
        </p>
        <p>
          But each role and location creates a distinct recruitment requirement.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Delivery</span>
            <p>
              A delivery role may involve vehicle and license conditions.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Warehouse</span>
            <p>
              A warehouse position may require specific shift arrangements.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Retail</span>
            <p>
              A retail role may involve customer-facing responsibilities.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Planning</span>
            <p>
              Combining every vacancy into one generic requirement can obscure
              important differences.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Effective recruitment planning begins by breaking the requirement
            into clear, actionable groups.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Frontline workforce categories</p>
          <h2>Bulk Recruitment Across Operational Roles</h2>
          <p className="dph-section-intro">
            Employers should specify role-specific qualifications, working
            conditions and applicable legal requirements.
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

      <section className="container section dph-block bfh-visual-band">
        <div className="mswe-visual-grid">
          <figure className="mswe-visual">
            <img
              src="/images/hiring/bulk-frontline-hiring.jpg"
              alt="Frontline hiring facilitator and worker reviewing a bulk frontline hiring whiteboard at a recruitment event"
              width={1200}
              height={800}
              decoding="async"
            />
            <figcaption>
              Frontline hiring planning and onboarding discussion.
            </figcaption>
          </figure>
          <div>
            <p className="eyebrow">The location matrix</p>
            <h2>Headcount Without Location Is an Incomplete Hiring Plan.</h2>
            <p>
              A business may need 40 people in one city and 15 in another.
            </p>
            <p>
              Even within the same city, requirements may be distributed across
              warehouses, stores or delivery zones.
            </p>
            <p>
              GigKaro&apos;s pincode-level recruitment positioning helps
              employers describe these requirements at the relevant local level.
            </p>
          </div>
        </div>
      </section>

      <section className="container section dph-block" id="hiring-matrix">
        <p className="eyebrow">Signature module</p>
        <h2>Bulk Hiring Requirement Matrix</h2>
        <p>
          Each row captures city, work location or pincode, role, required
          headcount, shift or engagement conditions, compensation and expected
          joining date. Add multiple rows and submit one consolidated enquiry.
        </p>

        <div className="dss-brief panel dwe-planner">
          <div className="dss-brief-copy">
            <h3>Location, role and headcount matrix</h3>
            <p>
              Spreadsheet-like multi-row entry with duplicate and remove.
              Combined notes continue into the enquiry form.
            </p>
          </div>
          <div
            className="dwe-planner-table"
            role="table"
            aria-label="Bulk hiring requirement matrix"
          >
            <div className="dwe-planner-head" role="row">
              <span role="columnheader">City</span>
              <span role="columnheader">Work location / pincode</span>
              <span role="columnheader">Role</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Shift</span>
              <span role="columnheader">Compensation</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Actions
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="dwe-planner-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bfh-city-${row.id}`}>
                    City {index + 1}
                  </label>
                  <input
                    id={`bfh-city-${row.id}`}
                    value={row.city}
                    onChange={(e) =>
                      updateRow(row.id, { city: e.target.value })
                    }
                    placeholder="City"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bfh-loc-${row.id}`}>
                    Work location {index + 1}
                  </label>
                  <input
                    id={`bfh-loc-${row.id}`}
                    value={row.workLocation}
                    onChange={(e) =>
                      updateRow(row.id, { workLocation: e.target.value })
                    }
                    placeholder="Site / locality / pincode"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bfh-role-${row.id}`}>
                    Role {index + 1}
                  </label>
                  <select
                    id={`bfh-role-${row.id}`}
                    value={row.role}
                    onChange={(e) =>
                      updateRow(row.id, { role: e.target.value })
                    }
                  >
                    <option value="">Select role</option>
                    {bulkFrontlineHiringRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bfh-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`bfh-count-${row.id}`}
                    type="number"
                    min={1}
                    max={10000}
                    value={row.headcount}
                    onChange={(e) =>
                      updateRow(row.id, { headcount: e.target.value })
                    }
                    placeholder="e.g. 40"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bfh-shift-${row.id}`}>
                    Shift {index + 1}
                  </label>
                  <select
                    id={`bfh-shift-${row.id}`}
                    value={row.shift}
                    onChange={(e) =>
                      updateRow(row.id, { shift: e.target.value })
                    }
                  >
                    <option value="">Select shift</option>
                    {bulkFrontlineShiftOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bfh-comp-${row.id}`}>
                    Compensation {index + 1}
                  </label>
                  <input
                    id={`bfh-comp-${row.id}`}
                    value={row.compensation}
                    onChange={(e) =>
                      updateRow(row.id, { compensation: e.target.value })
                    }
                    placeholder="e.g. INR / day"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`bfh-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`bfh-join-${row.id}`}
                    type="date"
                    value={row.joiningDate}
                    onChange={(e) =>
                      updateRow(row.id, { joiningDate: e.target.value })
                    }
                  />
                </div>
                <div className="bfh-row-actions" role="cell">
                  <button
                    type="button"
                    className="dwe-planner-remove"
                    aria-label={`Duplicate row ${index + 1}`}
                    onClick={() => duplicateRow(row.id)}
                  >
                    <Copy size={16} aria-hidden />
                  </button>
                  <button
                    type="button"
                    className="dwe-planner-remove"
                    aria-label={`Remove row ${index + 1}`}
                    disabled={rows.length === 1}
                    onClick={() =>
                      setRows((prev) =>
                        prev.filter((item) => item.id !== row.id),
                      )
                    }
                  >
                    <Trash2 size={16} aria-hidden />
                  </button>
                </div>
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
              Add location / role
            </button>
            <button
              type="button"
              className="button button-primary"
              onClick={applyMatrix}
            >
              Continue to enquiry form
              <ArrowRight size={16} aria-hidden />
            </button>
          </div>
        </div>
      </section>

      <section className="dwe-framework-band" id="framework">
        <div className="container section dph-block">
          <p className="eyebrow">Bulk hiring framework</p>
          <h2>Turn a Large Hiring Target Into Clear Recruitment Requirements.</h2>
          <p className="dph-section-intro">
            The framework supports planning; it does not guarantee fulfillment.
          </p>
          <div className="dwe-framework-grid">
            {framework.map((item) => (
              <article key={item.stage}>
                <span>{item.stage}</span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="dss-scenarios-band">
        <div className="container section dph-block">
          <p className="eyebrow">Business use cases</p>
          <h2>High-Volume Frontline Needs Across Operations</h2>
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
        <h2>From Bulk Target to Local Recruitment Briefs</h2>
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
              "discuss_bulk_frontline_recruitment",
              "#final-cta",
            )
          }
        >
          Discuss Bulk Frontline Recruitment
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>A Hyperlocal Approach to High-Volume Recruitment.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro focuses on gig and frontline workforce requirements.
          </li>
          <li>
            Its pincode-level positioning is relevant for businesses whose
            hiring demand is distributed across multiple work locations.
          </li>
          <li>
            The objective is to help employers organize bulk recruitment around
            actual operating requirements and explore suitable local candidate
            sourcing.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {bulkFrontlineHiringFaqs.map((item) => (
            <details key={item.question} name="bfh-faq">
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
            <h2>Large Hiring Targets Need Clear Local Recruitment Plans.</h2>
            <p>
              Share your frontline workforce requirements by role and location.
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
            id="bulk-frontline-hiring-form"
            sourcePage={SOURCE}
            roleOptions={bulkFrontlineHiringRoleOptions}
            submitLabel="Submit Your Bulk Hiring Plan"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Planning bulk frontline hiring?</strong>
          <small>Share a role-and-location brief</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_bulk_cta", "#final-cta")
          }
        >
          Submit Plan
        </a>
      </div>
    </article>
  );
}
