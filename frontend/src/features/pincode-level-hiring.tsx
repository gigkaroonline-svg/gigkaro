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
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  pincodeLevelHiringFaqs,
  pincodeLevelHiringPath,
  pincodeLevelHiringRoleOptions,
  pincodeLevelShiftOptions,
} from "@/data/pincode-level-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = pincodeLevelHiringPath;

const PINCODE_RE = /^[1-9]\d{5}$/;

type BriefRow = {
  id: string;
  pincode: string;
  cityState: string;
  workLocation: string;
  role: string;
  headcount: string;
  shift: string;
  joiningDate: string;
};

const approach = [
  {
    title: "Work Location",
    body: "Identify the actual reporting address or service area.",
  },
  {
    title: "Job Category",
    body: "Specify the frontline role.",
  },
  {
    title: "Eligibility",
    body: "Clarify required skills, experience and documentation.",
  },
  {
    title: "Work Conditions",
    body: "Describe shifts, travel and engagement requirements.",
  },
  {
    title: "Hiring Volume",
    body: "Provide the required headcount.",
  },
  {
    title: "Joining Expectations",
    body: "Share the intended joining date.",
  },
] as const;

const industries = [
  {
    title: "Delivery and Logistics",
    body: "Roles tied to service areas and facilities.",
    Icon: Truck,
  },
  {
    title: "Retail",
    body: "Outlet-level hiring requirements.",
    Icon: Store,
  },
  {
    title: "Quick Commerce",
    body: "Dark store and delivery workforce needs.",
    Icon: Package,
  },
  {
    title: "Home Services",
    body: "Professional requirements by operating zone.",
    Icon: Home,
  },
  {
    title: "Hospitality",
    body: "Property-level support staffing.",
    Icon: UtensilsCrossed,
  },
  {
    title: "Field Sales",
    body: "Territory-based recruitment.",
    Icon: ShoppingBag,
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Identify the work location.",
    body: "Share the pincode and reporting address.",
  },
  {
    n: "02",
    title: "Define the role.",
    body: "Specify responsibilities and eligibility.",
  },
  {
    n: "03",
    title: "Confirm headcount and conditions.",
    body: "Provide workforce requirements.",
  },
  {
    n: "04",
    title: "Explore recruitment opportunities.",
    body: "GigKaro assesses relevant candidate sourcing channels.",
  },
  {
    n: "05",
    title: "Conduct employer selection.",
    body: "The business verifies suitability and confirms joining.",
  },
] as const;

const relatedLinks = [
  {
    label: "Hyperlocal Workforce Infrastructure",
    href: "/hyperlocal-workforce-infrastructure/",
  },
  { label: "Bulk Frontline Hiring", href: "/bulk-frontline-hiring/" },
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
] as const;

let rowSeq = 0;

function createRow(seed?: Partial<BriefRow>): BriefRow {
  rowSeq += 1;
  return {
    id: `plh-row-${rowSeq}`,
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
      id: "plh-row-a",
      pincode: "",
      cityState: "",
      workLocation: "",
      role: "",
      headcount: "",
      shift: "",
      joiningDate: "",
    },
    {
      id: "plh-row-b",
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

export function PincodeLevelHiringPage() {
  const [rows, setRows] = useState<BriefRow[]>(initialRows);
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
    trackEmployerCta(SOURCE, "pincode_brief_duplicate_row");
  }

  function applyBrief(fromHero = false) {
    let working = rows;
    if (fromHero && (heroPincode || heroRole)) {
      const seeded = createRow({
        pincode: heroPincode,
        role: heroRole,
      });
      working = [seeded, ...rows.filter((row) => row.pincode || row.role)];
      setRows(working);
    }

    const filled = working.filter(
      (row) =>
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
      trackEmployerCta(SOURCE, "pincode_brief_invalid");
      document.getElementById("hyperlocal-brief")?.scrollIntoView({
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
        `Pincode ${index + 1}: ${row.pincode.trim() || "TBD"}`,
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
        ? `Hyperlocal hiring brief:\n${planLines.join("\n")}`
        : "",
      eligibility:
        "Pincode-level hiring enquiry. Local rows listed in additional notes. Pincode validation confirms format.",
    });
    trackEmployerCta(
      SOURCE,
      fromHero ? "hero_pincode_continue" : "pincode_brief_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="dwe-page plh-page">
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

      <section className="dwe-hero">
        <div className="container dwe-hero-grid">
          <div className="dwe-hero-copy">
            <Breadcrumb items={[{ label: "Pincode-Level Hiring" }]} />
            <p className="eyebrow">HYPERLOCAL WORKFORCE RECRUITMENT</p>
            <h1>Work Happens Locally. Hiring Should Start There.</h1>
            <p className="dss-lead">
              A business may operate across India.
            </p>
            <p>But every frontline job has a physical location.</p>
            <p>A delivery partner works within a service area.</p>
            <p>A store associate reports to an outlet.</p>
            <p>A warehouse worker reports to a facility.</p>
            <p>
              GigKaro is built around the idea that frontline recruitment should
              begin with the actual place where work happens.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_workers_by_location",
                    "#final-cta",
                  )
                }
              >
                Hire Workers by Location
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#hyperlocal-brief"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_hyperlocal_hiring",
                    "#hyperlocal-brief",
                  )
                }
              >
                Explore Hyperlocal Hiring
              </a>
            </div>
            <p className="dph-support-line">
              Built by EarlyJobs | Pincode-level workforce positioning
            </p>
          </div>
          <aside
            className="dwe-hero-panel plh-hero-panel"
            aria-label="Location requirement interface"
          >
            <div className="dwe-hero-panel-head">
              <MapPinned size={16} aria-hidden />
              <div>
                <strong>Location requirement</strong>
                <span>
                  Enter a pincode and role to start a local hiring enquiry.
                </span>
              </div>
            </div>
            <div
              className="dwe-planner-table"
              role="table"
              aria-label="Hyperlocal hiring brief"
            >
            <div className="dwe-planner-head" role="row">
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
                      htmlFor={`plh-pin-${row.id}`}
                    >
                      Pincode {index + 1}
                    </label>
                    <input
                      id={`plh-pin-${row.id}`}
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
                      <small className="plh-field-error">Invalid pincode</small>
                    ) : null}
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`plh-city-${row.id}`}
                    >
                      City and state {index + 1}
                    </label>
                    <input
                      id={`plh-city-${row.id}`}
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
                      htmlFor={`plh-loc-${row.id}`}
                    >
                      Work location {index + 1}
                    </label>
                    <input
                      id={`plh-loc-${row.id}`}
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
                      htmlFor={`plh-role-${row.id}`}
                    >
                      Role {index + 1}
                    </label>
                    <select
                      id={`plh-role-${row.id}`}
                      value={row.role}
                      onChange={(e) =>
                        updateRow(row.id, { role: e.target.value })
                      }
                    >
                      <option value="">Select role</option>
                      {pincodeLevelHiringRoleOptions.map((role) => (
                        <option key={role} value={role}>
                          {role}
                        </option>
                      ))}
                    </select>
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`plh-count-${row.id}`}
                    >
                      Headcount {index + 1}
                    </label>
                    <input
                      id={`plh-count-${row.id}`}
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
                      htmlFor={`plh-shift-${row.id}`}
                    >
                      Shift {index + 1}
                    </label>
                    <select
                      id={`plh-shift-${row.id}`}
                      value={row.shift}
                      onChange={(e) =>
                        updateRow(row.id, { shift: e.target.value })
                      }
                    >
                      <option value="">Select shift</option>
                      {pincodeLevelShiftOptions.map((option) => (
                        <option key={option} value={option}>
                          {option}
                        </option>
                      ))}
                    </select>
                  </div>
                  <div className="form-field" role="cell">
                    <label
                      className="sr-only"
                      htmlFor={`plh-join-${row.id}`}
                    >
                      Expected joining date {index + 1}
                    </label>
                    <input
                      id={`plh-join-${row.id}`}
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
              Add pincode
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
          </aside>
        </div>
      </section>

      <section className="dss-roles-band" id="industries">
        <div className="container section dph-block">
          <p className="eyebrow">Industries that need local recruitment</p>
          <h2>Frontline Work Tied to Place</h2>
          <div className="dss-role-grid">
            {industries.map(({ title, body, Icon }) => (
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

      <section className="container section dph-block" id="how-it-works">
        <p className="eyebrow">How GigKaro works</p>
        <h2>From Local Place to Recruitment Conversation</h2>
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
              "share_pincode_level_requirement",
              "#final-cta",
            )
          }
        >
          Share Your Pincode-Level Hiring Requirement
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>National Workforce Ambition. Local Recruitment Requirements.</h2>
        <p>
          GigKaro&apos;s positioning connects nationwide workforce ambitions
          with the local nature of frontline employment.
        </p>
        <p>
          The objective is to help businesses approach recruitment through
          actual operating locations rather than broad geographic labels alone.
        </p>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {pincodeLevelHiringFaqs.map((item) => (
            <details key={item.question} name="plh-faq">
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
            <h2>Your Workforce Requirement Has a Location. Start There.</h2>
            <p>
              Share the pincodes, roles and headcount your business needs.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Network positioning across 19,000+ pincodes is not a
              guarantee of live candidate supply in every area.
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
            id="pincode-level-hiring-form"
            sourcePage={SOURCE}
            roleOptions={pincodeLevelHiringRoleOptions}
            submitLabel="Start Hyperlocal Recruitment"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Hiring by pincode?</strong>
          <small>Share a location-specific brief</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_pincode_cta", "#final-cta")
          }
        >
          Start Hiring
        </a>
      </div>
    </article>
  );
}
