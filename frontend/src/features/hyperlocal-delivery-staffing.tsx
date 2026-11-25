"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Bike,
  Building2,
  MapPinned,
  Package,
  Plus,
  ShoppingBasket,
  Store,
  Trash2,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  hyperlocalDeliveryRoleOptions,
  hyperlocalDeliveryStaffingFaqs,
  hyperlocalDeliveryStaffingPath,
} from "@/data/hyperlocal-delivery-staffing";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = hyperlocalDeliveryStaffingPath;

type ZoneRow = {
  id: string;
  city: string;
  serviceArea: string;
  pincode: string;
  role: string;
  headcount: string;
  shiftSchedule: string;
  joiningDate: string;
};

const heroChain = [
  { label: "City", value: "Operating city" },
  { label: "Service area", value: "Neighborhood / zone" },
  { label: "Role", value: "Delivery category" },
  { label: "Headcount", value: "Approved vacancies" },
] as const;

const roles = [
  {
    title: "Neighborhood Delivery Partners",
    body: "For businesses serving defined local areas.",
    Icon: MapPinned,
  },
  {
    title: "Two-Wheeler Delivery Riders",
    body: "For relevant motorcycle-based delivery operations.",
    Icon: Bike,
  },
  {
    title: "Grocery Delivery Personnel",
    body: "For store-linked grocery delivery requirements.",
    Icon: ShoppingBasket,
  },
  {
    title: "Parcel Delivery Associates",
    body: "For local package distribution.",
    Icon: Package,
  },
  {
    title: "Store-to-Customer Delivery Staff",
    body: "For retailers offering local delivery services.",
    Icon: Store,
  },
  {
    title: "Delivery Coordination Support",
    body: "For relevant dispatch and operational assistance.",
    Icon: Users,
  },
] as const;

const pincodeInputs = [
  "Reporting store or hub.",
  "City and operating area.",
  "Relevant pincode.",
  "Delivery role.",
  "Required headcount.",
  "Shift and working conditions.",
  "Expected joining period.",
] as const;

const useCases = [
  {
    title: "New Neighborhood Launches",
    body: "Define workforce needs before extending service coverage.",
  },
  {
    title: "Existing Delivery Zones",
    body: "Recruit for additional operating requirements.",
  },
  {
    title: "Store-Linked Delivery",
    body: "Organize hiring around individual retail locations.",
  },
  {
    title: "Replacement Vacancies",
    body: "Describe vacancies created by workforce departures.",
  },
  {
    title: "Multi-Zone Operations",
    body: "Submit separate requirements for several neighborhoods.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the location.",
    body: "Share the hub, store or delivery zone.",
  },
  {
    n: "02",
    title: "Specify the role.",
    body: "Clarify duties, vehicle conditions and eligibility.",
  },
  {
    n: "03",
    title: "Confirm headcount.",
    body: "Provide vacancies and expected joining dates.",
  },
  {
    n: "04",
    title: "Explore candidate channels.",
    body: "GigKaro assesses relevant recruitment opportunities.",
  },
  {
    n: "05",
    title: "Employer evaluation and joining.",
    body: "The employer completes suitability checks and confirms selection.",
  },
] as const;

const relatedLinks = [
  { label: "Delivery Partner Hiring", href: "/delivery-partner-hiring/" },
  { label: "Bike Rider Recruitment", href: "/bike-rider-recruitment/" },
  { label: "Grocery Delivery Hiring", href: "/grocery-delivery-hiring/" },
  {
    label: "Delivery Workforce Expansion",
    href: "/delivery-workforce-expansion/",
  },
] as const;

function createRow(): ZoneRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
    city: "",
    serviceArea: "",
    pincode: "",
    role: "",
    headcount: "",
    shiftSchedule: "",
    joiningDate: "",
  };
}

export function HyperlocalDeliveryStaffingPage() {
  const [rows, setRows] = useState<ZoneRow[]>([createRow()]);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function updateRow(id: string, patch: Partial<ZoneRow>) {
    setRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function applyZoneBuilder() {
    const filled = rows.filter(
      (row) =>
        row.city.trim() ||
        row.serviceArea.trim() ||
        row.pincode.trim() ||
        row.role ||
        row.headcount.trim(),
    );
    const total = filled.reduce((sum, row) => {
      const n = Number(row.headcount);
      return Number.isFinite(n) && n > 0 ? sum + n : sum;
    }, 0);
    const first = filled[0];
    const zoneLines = filled.map((row, index) => {
      const parts = [
        `Zone ${index + 1}: ${row.serviceArea.trim() || row.city.trim() || "Service area TBD"}`,
        row.city.trim() ? `city ${row.city.trim()}` : null,
        row.pincode.trim() ? `pincode ${row.pincode.trim()}` : null,
        row.role || "Role TBD",
        row.headcount.trim() ? `${row.headcount.trim()} openings` : null,
        row.shiftSchedule.trim() ? `shift ${row.shiftSchedule.trim()}` : null,
        row.joiningDate ? `joining ${row.joiningDate}` : null,
      ].filter(Boolean);
      return parts.join(" · ");
    });

    setDraft({
      city: first?.city.trim() || "",
      areaPincode:
        first?.pincode.trim() ||
        first?.serviceArea.trim() ||
        first?.city.trim() ||
        "",
      role: first?.role || "",
      headcount: total > 0 ? String(total) : first?.headcount.trim() || "",
      shiftSchedule: first?.shiftSchedule.trim() || "",
      joiningDate: first?.joiningDate || "",
      additionalRequirements: zoneLines.length
        ? `Service zone hiring builder:\n${zoneLines.join("\n")}`
        : "",
      eligibility:
        "Neighborhood / service-zone delivery hiring. Vehicle arrangements, licenses and employment conditions to be confirmed by employer.",
    });
    trackEmployerCta(SOURCE, "service_zone_builder_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="hds-page">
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

      <section className="hds-hero">
        <div className="container hds-hero-grid">
          <div className="hds-hero-copy">
            <Breadcrumb items={[{ label: "Hyperlocal Delivery Staffing" }]} />
            <p className="eyebrow">HYPERLOCAL DELIVERY WORKFORCE</p>
            <h1>Your Business Serves Neighborhoods. Your Hiring Should Too.</h1>
            <p className="dss-lead">
              A delivery requirement is rarely just about a city.
            </p>
            <p>
              It is about the store, hub, neighborhood or service zone where
              orders need to be fulfilled.
            </p>
            <p>
              A rider available in one part of a city may not be suitable for a
              vacancy in another.
            </p>
            <p>
              GigKaro helps businesses explore local delivery recruitment through
              a pincode-level frontline hiring network.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_hyperlocal_delivery_staff",
                    "#final-cta",
                  )
                }
              >
                Hire Hyperlocal Delivery Staff
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#zone-builder"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_location_based_hiring",
                    "#zone-builder",
                  )
                }
              >
                Explore Location-Based Hiring
              </a>
            </div>
            <p className="dph-support-line">
              Neighborhood-specific requirements · Delivery workforce ·
              Success-based recruitment
            </p>
          </div>
          <div className="hds-hero-media">
            <figure className="hds-hero-visual">
              <img
                src="/images/hiring/hyperlocal-delivery-staffing.jpg"
                alt="Hyperlocal delivery partner handing packages to a customer at a residential doorway"
                width={960}
                height={720}
                decoding="async"
              />
              <figcaption>
                Neighbourhood delivery riders for hyperlocal routes.
              </figcaption>
            </figure>
            <aside
              className="hds-hero-chain"
              aria-label="Location hiring sequence"
            >
              <p className="hds-hero-chain-label">Requirement sequence</p>
              <ol>
                {heroChain.map((item) => (
                  <li key={item.label}>
                    <span>{item.label}</span>
                    <strong>{item.value}</strong>
                  </li>
                ))}
              </ol>
              <p>
                City → neighbourhood → role → headcount for your delivery brief.
              </p>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The business reality</p>
        <h2>A City-Wide Hiring Campaign Cannot Explain Every Local Vacancy.</h2>
        <p>
          Consider a business operating delivery services across several
          neighborhoods.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Local variance</span>
            <p>
              One location may need riders for evening operations. Another may
              be opening a new delivery hub. A third may require replacement
              workers.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Distinct vacancies</span>
            <p>
              These requirements may belong to the same business, but they are
              not identical. Each vacancy has its own location, schedule and
              operating conditions.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Hyperlocal recruitment begins by making those differences visible.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Who businesses can hire</p>
          <h2>Delivery Roles Across Local Commerce</h2>
          <p className="dph-section-intro">
            Employers must define vehicle arrangements, licenses, employment
            conditions and any mandatory eligibility.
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

      <section className="hds-pincode-band">
        <div className="container section dph-block">
          <p className="eyebrow">The pincode-first approach</p>
          <h2>Start With Where the Work Happens.</h2>
          <p>
            GigKaro&apos;s hyperlocal positioning places location at the centre
            of recruitment planning.
          </p>
          <p>
            Instead of asking only for a total number of workers, employers can
            describe:
          </p>
          <ul className="hds-checklist">
            {pincodeInputs.map((item) => (
              <li key={item}>{item}</li>
            ))}
          </ul>
          <p className="dph-section-intro">
            This helps turn a broad hiring request into a more specific
            recruitment brief.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="zone-builder">
        <p className="eyebrow">Signature module</p>
        <h2>Service Zone Hiring Builder</h2>
        <p>
          A working employer form that accepts multiple service areas and role
          requirements. The module does not imply confirmed candidate supply.
        </p>

        <div className="dss-brief panel hds-builder">
          <div className="dss-brief-copy">
            <h3>Multi-zone hiring requirement</h3>
            <p>
              Add one row per neighborhood, hub or service area. Totals feed the
              enquiry form — not a coverage or availability dashboard.
            </p>
          </div>
          <div
            className="hds-builder-table"
            role="table"
            aria-label="Service zone hiring builder"
          >
            <div className="hds-builder-head" role="row">
              <span role="columnheader">City</span>
              <span role="columnheader">Service area</span>
              <span role="columnheader">Pincode</span>
              <span role="columnheader">Role</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Shift</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="hds-builder-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hds-city-${row.id}`}>
                    City {index + 1}
                  </label>
                  <input
                    id={`hds-city-${row.id}`}
                    value={row.city}
                    onChange={(e) =>
                      updateRow(row.id, { city: e.target.value })
                    }
                    placeholder="City"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hds-area-${row.id}`}>
                    Service area {index + 1}
                  </label>
                  <input
                    id={`hds-area-${row.id}`}
                    value={row.serviceArea}
                    onChange={(e) =>
                      updateRow(row.id, { serviceArea: e.target.value })
                    }
                    placeholder="Hub / neighborhood"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hds-pin-${row.id}`}>
                    Pincode {index + 1}
                  </label>
                  <input
                    id={`hds-pin-${row.id}`}
                    value={row.pincode}
                    onChange={(e) =>
                      updateRow(row.id, { pincode: e.target.value })
                    }
                    placeholder="e.g. 560034"
                    inputMode="numeric"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hds-role-${row.id}`}>
                    Role {index + 1}
                  </label>
                  <select
                    id={`hds-role-${row.id}`}
                    value={row.role}
                    onChange={(e) =>
                      updateRow(row.id, { role: e.target.value })
                    }
                  >
                    <option value="">Select role</option>
                    {hyperlocalDeliveryRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hds-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`hds-count-${row.id}`}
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
                  <label className="sr-only" htmlFor={`hds-shift-${row.id}`}>
                    Shift {index + 1}
                  </label>
                  <input
                    id={`hds-shift-${row.id}`}
                    value={row.shiftSchedule}
                    onChange={(e) =>
                      updateRow(row.id, { shiftSchedule: e.target.value })
                    }
                    placeholder="Evening / full-day"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hds-joining-${row.id}`}>
                    Joining date {index + 1}
                  </label>
                  <input
                    id={`hds-joining-${row.id}`}
                    type="date"
                    value={row.joiningDate}
                    onChange={(e) =>
                      updateRow(row.id, { joiningDate: e.target.value })
                    }
                  />
                </div>
                <button
                  type="button"
                  className="hds-builder-remove"
                  aria-label={`Remove service zone ${index + 1}`}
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
          <div className="hds-builder-actions">
            <button
              type="button"
              className="button button-outline"
              onClick={() => setRows((prev) => [...prev, createRow()])}
            >
              <Plus size={16} aria-hidden />
              Add another service area
            </button>
            <button
              type="button"
              className="button button-primary"
              onClick={applyZoneBuilder}
            >
              Continue to enquiry form
              <ArrowRight size={16} aria-hidden />
            </button>
          </div>
        </div>
      </section>

      <section className="dss-scenarios-band">
        <div className="container section dph-block">
          <p className="eyebrow">Use cases</p>
          <h2>Built for Businesses Operating Locally</h2>
          <div className="dss-scenario-grid hds-usecase-grid">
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
        <h2>From Service Area to Recruitment Requirement.</h2>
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
              "share_hyperlocal_hiring_requirement",
              "#final-cta",
            )
          }
        >
          Share Your Hyperlocal Hiring Requirement
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Hyperlocal Hiring Is More Than a Geographic Filter.</h2>
        <ul className="dph-point-list">
          <li>
            A location-first recruitment approach recognizes that frontline work
            happens in specific places.
          </li>
          <li>
            GigKaro focuses on local gig and frontline hiring requirements
            rather than treating all vacancies within a city as interchangeable.
          </li>
          <li>
            For employers, the value is a clearer way to define workforce needs
            and explore relevant candidate sourcing.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {hyperlocalDeliveryStaffingFaqs.map((item) => (
            <details key={item.question} name="hds-faq">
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
            <h2>Every Service Zone Has a Workforce Requirement.</h2>
            <p>Tell GigKaro where your business needs delivery personnel.</p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for eligibility,
              vehicle arrangements, licenses and onboarding decisions unless
              otherwise agreed.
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
            id="hyperlocal-delivery-staffing-form"
            sourcePage={SOURCE}
            roleOptions={hyperlocalDeliveryRoleOptions}
            submitLabel="Start Hyperlocal Delivery Hiring"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need neighborhood delivery staff?</strong>
          <small>Share a service-zone hiring brief</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_hyperlocal_cta", "#final-cta")
          }
        >
          Hire Staff
        </a>
      </div>
    </article>
  );
}
