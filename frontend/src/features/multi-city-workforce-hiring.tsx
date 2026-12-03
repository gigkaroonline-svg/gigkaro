"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Bike,
  Building2,
  Copy,
  Home,
  Map,
  Package,
  Plus,
  ShoppingBag,
  Store,
  Trash2,
  UtensilsCrossed,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  multiCityShiftOptions,
  multiCityWorkforceHiringFaqs,
  multiCityWorkforceHiringPath,
  multiCityWorkforceHiringRoleOptions,
} from "@/data/multi-city-workforce-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = multiCityWorkforceHiringPath;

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

const framework = [
  {
    stage: "01",
    title: "Select Cities",
    body: "Identify target markets.",
  },
  {
    stage: "02",
    title: "Define Operating Locations",
    body: "List facilities, stores, service areas or territories.",
  },
  {
    stage: "03",
    title: "Identify Roles",
    body: "Specify workforce categories.",
  },
  {
    stage: "04",
    title: "Assign Headcount",
    body: "Define vacancies by location.",
  },
  {
    stage: "05",
    title: "Confirm Conditions",
    body: "Clarify compensation, shifts and eligibility.",
  },
  {
    stage: "06",
    title: "Establish Joining Priorities",
    body: "Set intended joining dates.",
  },
  {
    stage: "07",
    title: "Explore Recruitment Channels",
    body: "Assess relevant sourcing opportunities.",
  },
] as const;

const categories = [
  {
    title: "Logistics and Warehousing",
    body: "Facility-level operational recruitment.",
    Icon: Package,
  },
  {
    title: "Delivery and Quick Commerce",
    body: "Rider and dark store workforce requirements.",
    Icon: Bike,
  },
  {
    title: "Retail and Supermarkets",
    body: "Outlet-level recruitment.",
    Icon: Store,
  },
  {
    title: "Hospitality and Food Services",
    body: "Property and restaurant workforce requirements.",
    Icon: UtensilsCrossed,
  },
  {
    title: "Home Services",
    body: "Professional hiring by service zone.",
    Icon: Home,
  },
  {
    title: "Field Sales",
    body: "Territory-based recruitment.",
    Icon: ShoppingBag,
  },
] as const;

const useCases = [
  {
    title: "National Expansion",
    body: "Frontline hiring requirements across new markets.",
  },
  {
    title: "Regional Operations Growth",
    body: "Additional teams across existing cities.",
  },
  {
    title: "New Facility Launches",
    body: "Workforce requirements for operational sites.",
  },
  {
    title: "Multi-Outlet Networks",
    body: "Recruitment across stores and branches.",
  },
  {
    title: "Replacement Hiring",
    body: "Vacancies across distributed operations.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Share the geographic footprint.",
    body: "Identify cities and work locations.",
  },
  {
    n: "02",
    title: "Define roles and volumes.",
    body: "Specify headcount and eligibility.",
  },
  {
    n: "03",
    title: "Confirm hiring priorities.",
    body: "Clarify joining expectations.",
  },
  {
    n: "04",
    title: "Explore candidate sourcing.",
    body: "GigKaro assesses relevant recruitment opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The business confirms suitability and joining.",
  },
] as const;

const relatedLinks = [
  {
    label: "Hyperlocal Workforce Infrastructure",
    href: "/hyperlocal-workforce-infrastructure/",
  },
  { label: "Bulk Frontline Hiring", href: "/bulk-frontline-hiring/" },
  { label: "Pincode-Level Hiring", href: "/pincode-level-hiring/" },
  {
    label: "Multi-Store Workforce Expansion",
    href: "/multi-store-workforce-expansion/",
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
    label: "Frontline Workforce Attrition Planning",
    href: "/frontline-workforce-attrition-planning/",
  },
] as const;

let rowSeq = 0;

function createRow(seed?: Partial<MatrixRow>): MatrixRow {
  rowSeq += 1;
  return {
    id: `mcwh-row-${rowSeq}`,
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
      id: "mcwh-row-a",
      city: "",
      workLocation: "",
      role: "",
      headcount: "",
      shift: "",
      compensation: "",
      joiningDate: "",
    },
    {
      id: "mcwh-row-b",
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

export function MultiCityWorkforceHiringPage() {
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
    trackEmployerCta(SOURCE, "multi_city_matrix_duplicate_row");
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
        ? `Multi-city workforce hiring plan:\n${planLines.join("\n")}`
        : "",
      eligibility:
        "Multi-city workforce hiring enquiry. City and location rows listed in additional notes.",
    });
    trackEmployerCta(SOURCE, "multi_city_matrix_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="dwe-page mcwh-page">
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
            <Breadcrumb items={[{ label: "Multi-City Workforce Hiring" }]} />
            <p className="eyebrow">MULTI-CITY FRONTLINE RECRUITMENT</p>
            <h1>One Growth Strategy. Many Local Hiring Realities.</h1>
            <p className="dss-lead">
              A business may plan expansion across several cities.
            </p>
            <p>But each city brings its own workforce requirements.</p>
            <p>
              Roles, reporting locations, shifts, compensation and joining
              schedules may differ.
            </p>
            <p>
              GigKaro helps businesses explore location-specific frontline
              recruitment across multiple Indian markets.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "plan_multi_city_hiring",
                    "#final-cta",
                  )
                }
              >
                Plan Multi-City Hiring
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
            <p className="dph-support-line">
              Multi-location recruitment | City-by-city briefs | Frontline
              hiring
            </p>
          </div>
          <aside
            className="dwe-hero-panel dwe-hero-panel-live"
            aria-label="Interactive multi-city hiring brief"
          >
            <div className="dwe-hero-panel-head">
              <Map size={16} aria-hidden />
              <div>
                <strong>Multi-city hiring brief</strong>
                <span>
                  City → location → role → headcount for your multi-city brief
                </span>
              </div>
            </div>
            <div
              className="dwe-hero-table dwe-hero-table-live"
              role="table"
              aria-label="Multi-city hiring brief"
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
                      htmlFor={`mcwh-hero-city-${row.id}`}
                    >
                      City {index + 1}
                    </label>
                    <input
                      id={`mcwh-hero-city-${row.id}`}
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
                      htmlFor={`mcwh-hero-loc-${row.id}`}
                    >
                      Work location {index + 1}
                    </label>
                    <input
                      id={`mcwh-hero-loc-${row.id}`}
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
                      htmlFor={`mcwh-hero-role-${row.id}`}
                    >
                      Role {index + 1}
                    </label>
                    <select
                      id={`mcwh-hero-role-${row.id}`}
                      value={row.role}
                      onChange={(e) =>
                        updateRow(row.id, { role: e.target.value })
                      }
                    >
                      <option value="">Select role</option>
                      {multiCityWorkforceHiringRoleOptions.map((role) => (
                        <option key={role} value={role}>
                          {role}
                        </option>
                      ))}
                    </select>
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`mcwh-hero-count-${row.id}`}
                    >
                      Headcount {index + 1}
                    </label>
                    <input
                      id={`mcwh-hero-count-${row.id}`}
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
                Add city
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
              Structure city-by-city briefs before recruitment conversations —
              without inventing candidate supply.
            </p>
          </aside>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The expansion challenge</p>
        <h2>A National Hiring Target Is Not a Local Hiring Plan.</h2>
        <p>
          An enterprise may need frontline workers across several cities.
        </p>
        <p>
          But the total headcount does not explain where each role is required.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Warehouse</span>
            <p>One market may need warehouse associates.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Delivery</span>
            <p>Another may need delivery personnel.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Retail</span>
            <p>A third may require retail staff.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Planning</span>
            <p>
              Recruitment planning should separate roles, locations and joining
              priorities.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            The objective is to make each local requirement clear before
            sourcing begins.
          </p>
        </aside>
      </section>

      <section className="dwe-framework-band" id="framework">
        <div className="container section dph-block">
          <p className="eyebrow">The multi-city framework</p>
          <h2>Translate Expansion Plans Into Location-Specific Hiring Briefs.</h2>
          <p className="dph-section-intro">
            This is a planning process, not a guarantee of fulfillment.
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

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Industries and roles</p>
          <h2>Workforce Requirements Across Distributed Operations</h2>
          <p className="dph-section-intro">
            Employers should specify role-specific conditions for each city and
            worksite.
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

      <section className="container section dph-block mcwh-visual-band">
        <div className="mswe-visual-grid">
          <figure className="mswe-visual">
            <img
              src="/images/hiring/multi-city-workforce-hiring.jpg"
              alt="Indian professionals reviewing a multi-city hiring plan in an office with a map of India marked by location pins"
              width={1200}
              height={800}
              decoding="async"
            />
            <figcaption>
              Multi-city planning context — geographic motifs for requirement
              structure for multi-city workforce planning.
            </figcaption>
          </figure>
          <div>
            <p className="eyebrow">Location-level planning</p>
            <h2>Every City Contains Multiple Work Locations.</h2>
            <p>
              A business may operate several facilities or stores within one
              city.
            </p>
            <p>
              GigKaro&apos;s pincode-level approach helps employers describe
              recruitment needs beyond the city name.
            </p>
            <p>
              Separate each worksite, role and joining priority so local
              sourcing discussions stay clear.
            </p>
          </div>
        </div>
      </section>

      <section className="container section dph-block" id="hiring-planner">
        <p className="eyebrow">Signature module</p>
        <h2>Multi-City Hiring Planner</h2>
        <p>
          Each row captures city and state, work location or pincode, role
          category, headcount, shift or engagement conditions, compensation and
          expected joining date. Support multiple cities and locations within
          one enquiry.
        </p>

        <div className="dss-brief panel dwe-planner">
          <div className="dss-brief-copy">
            <h3>City, location and role matrix</h3>
            <p>
              Spreadsheet-like multi-row entry with duplicate and remove.
              Combined notes continue into the enquiry form.
            </p>
          </div>
          <div
            className="dwe-planner-table"
            role="table"
            aria-label="Multi-city hiring planner"
          >
            <div className="dwe-planner-head" role="row">
              <span role="columnheader">City / state</span>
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
                  <label className="sr-only" htmlFor={`mcwh-city-${row.id}`}>
                    City {index + 1}
                  </label>
                  <input
                    id={`mcwh-city-${row.id}`}
                    value={row.city}
                    onChange={(e) =>
                      updateRow(row.id, { city: e.target.value })
                    }
                    placeholder="City, state"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`mcwh-loc-${row.id}`}>
                    Work location {index + 1}
                  </label>
                  <input
                    id={`mcwh-loc-${row.id}`}
                    value={row.workLocation}
                    onChange={(e) =>
                      updateRow(row.id, { workLocation: e.target.value })
                    }
                    placeholder="Site / locality / pincode"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`mcwh-role-${row.id}`}>
                    Role {index + 1}
                  </label>
                  <select
                    id={`mcwh-role-${row.id}`}
                    value={row.role}
                    onChange={(e) =>
                      updateRow(row.id, { role: e.target.value })
                    }
                  >
                    <option value="">Select role</option>
                    {multiCityWorkforceHiringRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`mcwh-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`mcwh-count-${row.id}`}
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
                  <label className="sr-only" htmlFor={`mcwh-shift-${row.id}`}>
                    Shift {index + 1}
                  </label>
                  <select
                    id={`mcwh-shift-${row.id}`}
                    value={row.shift}
                    onChange={(e) =>
                      updateRow(row.id, { shift: e.target.value })
                    }
                  >
                    <option value="">Select shift</option>
                    {multiCityShiftOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`mcwh-comp-${row.id}`}>
                    Compensation {index + 1}
                  </label>
                  <input
                    id={`mcwh-comp-${row.id}`}
                    value={row.compensation}
                    onChange={(e) =>
                      updateRow(row.id, { compensation: e.target.value })
                    }
                    placeholder="e.g. INR / day"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`mcwh-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`mcwh-join-${row.id}`}
                    type="date"
                    value={row.joiningDate}
                    onChange={(e) =>
                      updateRow(row.id, { joiningDate: e.target.value })
                    }
                  />
                </div>
                <div className="mcwh-row-actions" role="cell">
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
              Add city / location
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

      <section className="dss-scenarios-band">
        <div className="container section dph-block">
          <p className="eyebrow">Business use cases</p>
          <h2>When Multi-City Workforce Planning Matters</h2>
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
        <h2>From Geographic Footprint to Local Recruitment Briefs</h2>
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
              "share_multi_city_workforce_plan",
              "#final-cta",
            )
          }
        >
          Share Your Multi-City Workforce Plan
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>One Recruitment Conversation. Location-Specific Requirements.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro helps businesses organize distributed frontline hiring needs
            through a consolidated brief.
          </li>
          <li>
            Its hyperlocal positioning is relevant for companies whose
            operational workforce is spread across many physical locations.
          </li>
          <li>
            The objective is to support relevant candidate sourcing discussions
            for each defined requirement.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {multiCityWorkforceHiringFaqs.map((item) => (
            <details key={item.question} name="mcwh-faq">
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
              Your Expansion Plan Deserves a Location-Level Workforce Plan.
            </h2>
            <p>Share your cities, roles and hiring volumes.</p>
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
            id="multi-city-workforce-hiring-form"
            sourcePage={SOURCE}
            roleOptions={multiCityWorkforceHiringRoleOptions}
            submitLabel="Discuss Multi-City Recruitment"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Planning multi-city hiring?</strong>
          <small>Share a city-and-role brief</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_multi_city_cta", "#final-cta")
          }
        >
          Discuss Plan
        </a>
      </div>
    </article>
  );
}
