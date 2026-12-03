"use client";

import { useMemo, useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  Copy,
  Home,
  MapPinned,
  Package,
  Plus,
  ShoppingBag,
  Store,
  Trash2,
  Truck,
  UtensilsCrossed,
  Warehouse,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  hyperlocalWorkforceInfrastructureCategoryOptions,
  hyperlocalWorkforceInfrastructureFaqs,
  hyperlocalWorkforceInfrastructurePath,
  hyperlocalWorkforceInfrastructureRoleOptions,
  hyperlocalWorkforceShiftOptions,
} from "@/data/hyperlocal-workforce-infrastructure";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = hyperlocalWorkforceInfrastructurePath;

const PINCODE_RE = /^[1-9]\d{5}$/;

type BriefRow = {
  id: string;
  category: string;
  pincode: string;
  cityState: string;
  workLocation: string;
  role: string;
  headcount: string;
  shift: string;
  joiningDate: string;
};

const structuralPoints = [
  {
    tag: "Delivery",
    body: "A delivery network needs people across service areas.",
  },
  {
    tag: "Retail",
    body: "A retailer needs employees at individual outlets.",
  },
  {
    tag: "Logistics",
    body: "A logistics business needs workers at facilities.",
  },
  {
    tag: "Home services",
    body: "A home-services platform needs professionals across neighborhoods.",
  },
] as const;

const dimensions = [
  {
    title: "Location",
    body: "Where the work happens.",
  },
  {
    title: "Role",
    body: "What the worker is expected to do.",
  },
  {
    title: "Eligibility",
    body: "What qualifications or conditions apply.",
  },
  {
    title: "Capacity",
    body: "How many workers are required.",
  },
  {
    title: "Timing",
    body: "When the employer needs people to join.",
  },
] as const;

const categories = [
  {
    title: "Delivery and Quick Commerce",
    body: "Riders, delivery partners and relevant dark store roles.",
    href: "/delivery-partner-hiring/",
    Icon: Truck,
  },
  {
    title: "Logistics and Warehousing",
    body: "Warehouse associates, pickers, packers and support personnel.",
    href: "/ecommerce-fulfillment-hiring/",
    Icon: Warehouse,
  },
  {
    title: "Retail and Supermarkets",
    body: "Store associates, cashiers and inventory support roles.",
    href: "/retail-store-staff-hiring/",
    Icon: Store,
  },
  {
    title: "Food Service and Hospitality",
    body: "Restaurant, kitchen and property support personnel.",
    href: "/restaurant-staff-hiring/",
    Icon: UtensilsCrossed,
  },
  {
    title: "Home Services",
    body: "Relevant trade and service professionals.",
    href: "/home-services-professional-hiring/",
    Icon: Home,
  },
  {
    title: "Field Operations",
    body: "Field sales, retail promoters and merchandising personnel.",
    href: "/field-sales-executive-hiring/",
    Icon: ShoppingBag,
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the Role",
    body: "Identify the frontline position.",
  },
  {
    n: "02",
    title: "Specify the Location",
    body: "Share the worksite, service area or pincode.",
  },
  {
    n: "03",
    title: "Confirm Requirements",
    body: "Clarify headcount, eligibility and working conditions.",
  },
  {
    n: "04",
    title: "Explore Local Recruitment",
    body: "GigKaro assesses relevant sourcing opportunities.",
  },
  {
    n: "05",
    title: "Evaluate and Hire",
    body: "The employer conducts selection and confirms joining under agreed terms.",
  },
] as const;

const businessValue = [
  "Recruit across multiple physical locations.",
  "Define workforce requirements by role and area.",
  "Plan frontline hiring for new markets.",
  "Organize high-volume recruitment briefs.",
  "Explore local candidate sourcing opportunities.",
] as const;

const relatedLinks = [
  { label: "Delivery Partner Hiring", href: "/delivery-partner-hiring/" },
  { label: "Quick Commerce Hiring", href: "/quick-commerce-hiring/" },
  { label: "Bulk Frontline Hiring", href: "/bulk-frontline-hiring/" },
  { label: "Pincode-Level Hiring", href: "/pincode-level-hiring/" },
  {
    label: "Multi-City Workforce Hiring",
    href: "/multi-city-workforce-hiring/",
  },
  {
    label: "Gig Workforce Planner",
    href: "/tools/gig-workforce-planner/",
  },
  { label: "About GigKaro & EarlyJobs", href: "/about/" },
] as const;

let rowSeq = 0;

function createRow(seed?: Partial<BriefRow>): BriefRow {
  rowSeq += 1;
  return {
    id: `hwi-row-${rowSeq}`,
    category: seed?.category || "",
    pincode: seed?.pincode || "",
    cityState: seed?.cityState || "",
    workLocation: seed?.workLocation || "",
    role: seed?.role || "",
    headcount: seed?.headcount || "",
    shift: seed?.shift || "",
    joiningDate: seed?.joiningDate || "",
  };
}

function initialRows(): BriefRow[] {
  return [
    {
      id: "hwi-row-a",
      category: "",
      pincode: "",
      cityState: "",
      workLocation: "",
      role: "",
      headcount: "",
      shift: "",
      joiningDate: "",
    },
    {
      id: "hwi-row-b",
      category: "",
      pincode: "",
      cityState: "",
      workLocation: "",
      role: "",
      headcount: "",
      shift: "",
      joiningDate: "",
    },
  ];
}

function normalizePincode(value: string) {
  return value.replace(/\D/g, "").slice(0, 6);
}

export function HyperlocalWorkforceInfrastructurePage() {
  const [rows, setRows] = useState<BriefRow[]>(initialRows);
  const [heroCategory, setHeroCategory] = useState("");
  const [heroPincode, setHeroPincode] = useState("");
  const [heroRole, setHeroRole] = useState("");
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  const heroPincodeValid =
    heroPincode.length === 0 || PINCODE_RE.test(heroPincode);

  const rowValidity = useMemo(
    () =>
      Object.fromEntries(
        rows.map((row) => [
          row.id,
          row.pincode.length === 0 || PINCODE_RE.test(row.pincode),
        ]),
      ) as Record<string, boolean>,
    [rows],
  );

  function updateRow(id: string, patch: Partial<BriefRow>) {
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
          category: source.category,
          pincode: source.pincode,
          cityState: source.cityState,
          workLocation: source.workLocation,
          role: source.role,
          headcount: source.headcount,
          shift: source.shift,
          joiningDate: source.joiningDate,
        }),
      );
      return next;
    });
    trackEmployerCta(SOURCE, "workforce_selector_duplicate_row");
  }

  function applyBrief(fromHero = false) {
    let working = rows;
    if (fromHero && (heroCategory || heroPincode || heroRole)) {
      const seeded = createRow({
        category: heroCategory,
        pincode: heroPincode,
        role: heroRole,
      });
      working = [
        seeded,
        ...rows.filter(
          (row) =>
            row.category || row.pincode || row.role || row.workLocation,
        ),
      ];
      setRows(working);
    }

    const filled = working.filter(
      (row) =>
        row.category ||
        row.pincode.trim() ||
        row.cityState.trim() ||
        row.workLocation.trim() ||
        row.role ||
        row.headcount.trim(),
    );
    const invalid = filled.find(
      (row) => row.pincode.trim() && !PINCODE_RE.test(row.pincode.trim()),
    );
    if (invalid) {
      trackEmployerCta(SOURCE, "workforce_selector_invalid");
      document.getElementById("workforce-selector")?.scrollIntoView({
        behavior: "smooth",
        block: "start",
      });
      return;
    }

    const total = filled.reduce((sum, row) => {
      const n = Number(row.headcount);
      return Number.isFinite(n) && n > 0 ? sum + n : sum;
    }, 0);
    const first = filled[0];
    const planLines = filled.map((row, index) => {
      const parts = [
        `Requirement ${index + 1}`,
        row.category || null,
        row.pincode.trim() ? `pincode ${row.pincode.trim()}` : null,
        row.cityState.trim() || null,
        row.workLocation.trim()
          ? `location ${row.workLocation.trim()}`
          : null,
        row.role || "Role TBD",
        row.headcount.trim() ? `${row.headcount.trim()} openings` : null,
        row.shift ? `shift ${row.shift}` : null,
        row.joiningDate ? `joining ${row.joiningDate}` : null,
      ].filter(Boolean);
      return parts.join(" · ");
    });

    setDraft({
      city: first?.cityState.trim() || "",
      areaPincode: first?.pincode.trim() || first?.workLocation.trim() || "",
      role: first?.role || heroRole || "",
      headcount: total > 0 ? String(total) : first?.headcount.trim() || "",
      joiningDate: first?.joiningDate || "",
      shiftSchedule: first?.shift || "",
      additionalRequirements: planLines.length
        ? `Hyperlocal workforce infrastructure brief:\n${planLines.join("\n")}`
        : "",
      eligibility:
        "Hyperlocal workforce infrastructure enquiry. Category and location rows listed in additional notes. Pincode validation confirms format.",
    });
    trackEmployerCta(
      SOURCE,
      fromHero ? "hero_selector_continue" : "workforce_selector_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="dwe-page hwi-page">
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
              items={[{ label: "Hyperlocal Workforce Infrastructure" }]}
            />
            <p className="eyebrow">GIGKARO · BY EARLYJOBS</p>
            <h1>
              India&apos;s Frontline Economy Runs Locally. Its Hiring Network
              Should Too.
            </h1>
            <p className="dss-lead">Delivery happens in neighborhoods.</p>
            <p>Retail operates through stores.</p>
            <p>Warehousing depends on facilities.</p>
            <p>Home services reach customers at their addresses.</p>
            <p>
              Across these industries, work takes place in specific locations.
            </p>
            <p>
              GigKaro is building its positioning around a simple idea: connect
              businesses with relevant local workforce recruitment opportunities
              through a pincode-level gig and frontline hiring network.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_workforce_hiring",
                    "#final-cta",
                  )
                }
              >
                Explore Workforce Hiring
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#approach"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "understand_gigkaro_approach",
                    "#approach",
                  )
                }
              >
                Understand the GigKaro Approach
              </a>
            </div>
            <p className="dph-support-line">Good Work. Closer to Home.</p>
          </div>
          <aside
            className="dwe-hero-panel hwi-hero-panel"
            aria-label="Workforce category and location selector"
          >
            <div className="dwe-hero-panel-head">
              <MapPinned size={16} aria-hidden />
              <div>
                <strong>Category + location</strong>
                <span>
                  Start an employer enquiry with category and location rows
                </span>
              </div>
            </div>
            <div className="hwi-hero-fields">
              <div className="form-field">
                <label htmlFor="hwi-hero-category">Workforce category</label>
                <select
                  id="hwi-hero-category"
                  value={heroCategory}
                  onChange={(e) => setHeroCategory(e.target.value)}
                >
                  <option value="">Select category</option>
                  {hyperlocalWorkforceInfrastructureCategoryOptions.map(
                    (category) => (
                      <option key={category} value={category}>
                        {category}
                      </option>
                    ),
                  )}
                </select>
              </div>
              <div className="form-field">
                <label htmlFor="hwi-hero-pincode">Pincode / area</label>
                <input
                  id="hwi-hero-pincode"
                  inputMode="numeric"
                  autoComplete="postal-code"
                  maxLength={6}
                  value={heroPincode}
                  onChange={(e) =>
                    setHeroPincode(normalizePincode(e.target.value))
                  }
                  placeholder="6-digit Indian pincode"
                  aria-invalid={!heroPincodeValid}
                />
                {!heroPincodeValid ? (
                  <small className="hwi-field-error">
                    Enter a valid 6-digit Indian pincode.
                  </small>
                ) : null}
              </div>
              <div className="form-field">
                <label htmlFor="hwi-hero-role">Role</label>
                <select
                  id="hwi-hero-role"
                  value={heroRole}
                  onChange={(e) => setHeroRole(e.target.value)}
                >
                  <option value="">Select role</option>
                  {hyperlocalWorkforceInfrastructureRoleOptions.map((role) => (
                    <option key={role} value={role}>
                      {role}
                    </option>
                  ))}
                </select>
              </div>
            </div>
            <div className="dwe-hero-panel-actions">
              <button
                type="button"
                className="button button-primary"
                disabled={!heroPincodeValid}
                onClick={() => applyBrief(true)}
              >
                Continue to enquiry
                <ArrowRight size={15} aria-hidden />
              </button>
            </div>
            <p>
              This selector captures category and location for recruitment
              assessment. It does not show candidate density or guaranteed
              availability.
            </p>
          </aside>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The structural problem</p>
        <h2>
          India&apos;s Frontline Workforce Requirements Are Distributed Across
          Thousands of Locations.
        </h2>
        <p>
          Businesses may operate nationally, but their workforce requirements
          are local.
        </p>
        <ul className="dph-challenge-points">
          {structuralPoints.map((item) => (
            <li key={item.tag}>
              <span className="dph-challenge-tag">{item.tag}</span>
              <p>{item.body}</p>
            </li>
          ))}
        </ul>
        <p className="dph-callout">
          The hiring challenge is not merely identifying job categories. It is
          connecting each role to its actual operating location.
        </p>
      </section>

      <section className="dwe-framework-band" id="approach">
        <div className="container section dph-block">
          <p className="eyebrow">The infrastructure idea</p>
          <h2>From Broad Job Listings to Location-Specific Hiring Requirements.</h2>
          <p className="dph-section-intro">
            A useful frontline recruitment model should recognize five
            dimensions. Together, these form a more useful workforce requirement
            than a broad job title alone.
          </p>
          <div className="dwe-framework-grid">
            {dimensions.map((item, index) => (
              <article key={item.title}>
                <span>{String(index + 1).padStart(2, "0")}</span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="container section dph-block hwi-visual-band">
        <div className="mswe-visual-grid">
          <figure className="mswe-visual">
            <img
              src="/images/hiring/hyperlocal-workforce-infrastructure.jpg"
              alt="Indian frontline professionals from delivery, retail, warehousing and home services standing near a decorative map of India"
              width={1200}
              height={800}
              decoding="async"
            />
            <figcaption>
              Hyperlocal frontline hiring across neighbourhoods and pincodes.
            </figcaption>
          </figure>
          <div>
            <p className="eyebrow">The GigKaro positioning</p>
            <h2>A Pincode-Level Gig &amp; Frontline Hiring Network.</h2>
            <p>
              GigKaro&apos;s stated positioning covers 19,000+ pincodes across
              India.
            </p>
            <p>
              Its focus includes gig and frontline roles in delivery, logistics,
              warehousing, retail, field operations and relevant service
              categories.
            </p>
            <p>The network is built by EarlyJobs.</p>
            <p>
              The 19,000+ pincode figure should be published only as an approved
              brand claim and must not be interpreted as live candidate
              availability in every location.
            </p>
          </div>
        </div>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">The workforce categories</p>
          <h2>One Hiring Network. Multiple Frontline Industries.</h2>
          <p className="dph-section-intro">
            Every category has distinct eligibility, workplace and recruitment
            requirements.
          </p>
          <div className="dss-role-grid">
            {categories.map(({ title, body, href, Icon }) => (
              <article key={title}>
                <span className="icon-tile blue" aria-hidden>
                  <Icon size={18} />
                </span>
                <h3>{title}</h3>
                <p>{body}</p>
                <Link href={href} prefetch={false}>
                  Explore category
                  <ArrowRight size={14} aria-hidden />
                </Link>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="container section dph-block" id="workforce-selector">
        <p className="eyebrow">Signature module</p>
        <h2>Workforce Category &amp; Location Selector</h2>
        <p>
          Capture category, pincode or area, worksite, role, headcount, shift
          conditions and expected joining date. Use this as an employer enquiry
          entry point for structured hyperlocal hiring requirements.
        </p>

        <div className="dss-brief panel dwe-planner">
          <div className="dss-brief-copy">
            <h3>Interactive hiring requirement builder</h3>
            <p>
              Six-digit Indian pincode format is validated. Validation does not
              imply live candidate availability.
            </p>
          </div>
          <div
            className="dwe-planner-table"
            role="table"
            aria-label="Workforce category and location selector"
          >
            <div className="dwe-planner-head" role="row">
              <span role="columnheader">Category</span>
              <span role="columnheader">Pincode</span>
              <span role="columnheader">City / state</span>
              <span role="columnheader">Work location</span>
              <span role="columnheader">Role</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Shift</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Actions
              </span>
            </div>
            {rows.map((row, index) => {
              const valid = rowValidity[row.id] !== false;
              return (
                <div className="dwe-planner-row" role="row" key={row.id}>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`hwi-cat-${row.id}`}
                    >
                      Category {index + 1}
                    </label>
                    <select
                      id={`hwi-cat-${row.id}`}
                      value={row.category}
                      onChange={(e) =>
                        updateRow(row.id, { category: e.target.value })
                      }
                    >
                      <option value="">Select category</option>
                      {hyperlocalWorkforceInfrastructureCategoryOptions.map(
                        (category) => (
                          <option key={category} value={category}>
                            {category}
                          </option>
                        ),
                      )}
                    </select>
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`hwi-pin-${row.id}`}
                    >
                      Pincode {index + 1}
                    </label>
                    <input
                      id={`hwi-pin-${row.id}`}
                      inputMode="numeric"
                      autoComplete="postal-code"
                      maxLength={6}
                      value={row.pincode}
                      onChange={(e) =>
                        updateRow(row.id, {
                          pincode: normalizePincode(e.target.value),
                        })
                      }
                      placeholder="560001"
                      aria-invalid={!valid}
                    />
                    {!valid ? (
                      <small className="hwi-field-error">Invalid pincode</small>
                    ) : null}
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`hwi-city-${row.id}`}
                    >
                      City and state {index + 1}
                    </label>
                    <input
                      id={`hwi-city-${row.id}`}
                      value={row.cityState}
                      onChange={(e) =>
                        updateRow(row.id, { cityState: e.target.value })
                      }
                      placeholder="Bengaluru, KA"
                    />
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`hwi-loc-${row.id}`}
                    >
                      Work location {index + 1}
                    </label>
                    <input
                      id={`hwi-loc-${row.id}`}
                      value={row.workLocation}
                      onChange={(e) =>
                        updateRow(row.id, { workLocation: e.target.value })
                      }
                      placeholder="Outlet / hub / zone"
                    />
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`hwi-role-${row.id}`}
                    >
                      Role {index + 1}
                    </label>
                    <select
                      id={`hwi-role-${row.id}`}
                      value={row.role}
                      onChange={(e) =>
                        updateRow(row.id, { role: e.target.value })
                      }
                    >
                      <option value="">Select role</option>
                      {hyperlocalWorkforceInfrastructureRoleOptions.map(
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
                      htmlFor={`hwi-count-${row.id}`}
                    >
                      Headcount {index + 1}
                    </label>
                    <input
                      id={`hwi-count-${row.id}`}
                      type="number"
                      min={1}
                      max={10000}
                      value={row.headcount}
                      onChange={(e) =>
                        updateRow(row.id, { headcount: e.target.value })
                      }
                      placeholder="e.g. 12"
                    />
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`hwi-shift-${row.id}`}
                    >
                      Shift {index + 1}
                    </label>
                    <select
                      id={`hwi-shift-${row.id}`}
                      value={row.shift}
                      onChange={(e) =>
                        updateRow(row.id, { shift: e.target.value })
                      }
                    >
                      <option value="">Select shift</option>
                      {hyperlocalWorkforceShiftOptions.map((option) => (
                        <option key={option} value={option}>
                          {option}
                        </option>
                      ))}
                    </select>
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`hwi-join-${row.id}`}
                    >
                      Expected joining date {index + 1}
                    </label>
                    <input
                      id={`hwi-join-${row.id}`}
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
              );
            })}
          </div>
          <div className="dwe-planner-actions">
            <button
              type="button"
              className="button button-outline"
              onClick={() => setRows((prev) => [...prev, createRow()])}
            >
              <Plus size={16} aria-hidden />
              Add requirement
            </button>
            <button
              type="button"
              className="button button-primary"
              onClick={() => applyBrief(false)}
            >
              Continue to enquiry form
              <ArrowRight size={16} aria-hidden />
            </button>
          </div>
        </div>
      </section>

      <section className="container section dph-block" id="how-it-works">
        <p className="eyebrow">How the approach works</p>
        <h2>Start With the Employer&apos;s Actual Workforce Requirement.</h2>
        <p className="dph-section-intro">
          This is the stated recruitment approach, not a claim of automated
          matching or guaranteed candidate supply.
        </p>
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
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why hyperlocal matters</p>
        <h2>The Work Location Is Part of the Hiring Requirement.</h2>
        <p>
          For many frontline roles, the job cannot be separated from its
          physical operating area.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Warehouse</span>
            <p>A worker may need to report to a specific warehouse.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Outlet</span>
            <p>A store employee must work at an assigned outlet.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Territory</span>
            <p>
              A field sales representative may cover a defined territory.
            </p>
          </li>
        </ul>
        <p>
          Recruitment that reflects these conditions can create clearer employer
          requirements. It does not remove the need to evaluate candidate
          suitability or local availability.
        </p>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The business value</p>
        <h2>Designed Around Distributed Workforce Requirements.</h2>
        <p>
          GigKaro&apos;s positioning is relevant to employers that need to:
        </p>
        <ul className="dph-challenge-points">
          {businessValue.map((item) => (
            <li key={item}>
              <span className="dph-challenge-tag" aria-hidden>
                <Package size={14} />
              </span>
              <p>{item}</p>
            </li>
          ))}
        </ul>
        <p className="dph-callout">
          The value proposition remains focused on recruitment rather than
          unverified workforce management capabilities.
        </p>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Built by EarlyJobs</p>
        <h2>Part of a Broader Hiring Infrastructure Vision.</h2>
        <p>GigKaro is built by EarlyJobs.</p>
        <p>
          Within that broader vision, GigKaro focuses on the local gig and
          frontline workforce segment.
        </p>
        <p>
          This relationship explains brand ownership without implying that all
          EarlyJobs products or capabilities are automatically available through
          GigKaro.
        </p>
        <Link
          className="button button-outline hwi-about-cta"
          href="/about/"
          prefetch={false}
        >
          Learn about GigKaro &amp; EarlyJobs
          <ArrowRight size={16} aria-hidden />
        </Link>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {hyperlocalWorkforceInfrastructureFaqs.map((item) => (
            <details key={item.question} name="hwi-faq">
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
            <h2>One Hiring Network. Thousands of Local Workforce Requirements.</h2>
            <p>
              Wherever your frontline operations are growing, start by defining
              the people and locations behind that growth.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Network positioning across 19,000+ pincodes is not a
              guarantee of live candidate supply in every area.
            </p>
            <p className="dph-support-line">
              GigKaro — Good Work. Closer to Home.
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
            id="hyperlocal-workforce-infrastructure-form"
            sourcePage={SOURCE}
            roleOptions={hyperlocalWorkforceInfrastructureRoleOptions}
            submitLabel="Discuss Frontline Workforce Hiring"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Planning hyperlocal hiring?</strong>
          <small>Explore GigKaro hiring solutions</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_infrastructure_cta", "#final-cta")
          }
        >
          Discuss Hiring
        </a>
      </div>
    </article>
  );
}
