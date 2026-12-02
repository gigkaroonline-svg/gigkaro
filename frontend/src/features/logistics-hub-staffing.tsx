"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Boxes,
  Building2,
  ClipboardList,
  Package,
  Plus,
  ScanBarcode,
  Trash2,
  Truck,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  logisticsHubRoleOptions,
  logisticsHubStaffingFaqs,
  logisticsHubStaffingPath,
} from "@/data/logistics-hub-staffing";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = logisticsHubStaffingPath;

type HubRow = {
  id: string;
  facility: string;
  role: string;
  headcount: string;
  joiningDate: string;
};

const opsFlow = ["Inbound", "Sorting", "Staging", "Dispatch"] as const;

const roles = [
  {
    title: "Sorting Associates",
    body: "Support parcel classification and movement.",
    Icon: Boxes,
  },
  {
    title: "Loading and Unloading Personnel",
    body: "Handle relevant goods movement tasks under workplace procedures.",
    Icon: Truck,
  },
  {
    title: "Dispatch Assistants",
    body: "Support shipment preparation and handoff.",
    Icon: Package,
  },
  {
    title: "Scanning and Documentation Associates",
    body: "Work with relevant parcel records and operational documentation.",
    Icon: ScanBarcode,
  },
  {
    title: "Inventory and Storage Assistants",
    body: "Support storage organization and material handling.",
    Icon: ClipboardList,
  },
  {
    title: "Hub Operations Support",
    body: "Assist with routine operational coordination.",
    Icon: Users,
  },
] as const;

const hubTypes = [
  {
    title: "Regional Sorting Centres",
    body: "May require teams organized around sorting and shipment movement.",
  },
  {
    title: "Local Distribution Hubs",
    body: "May focus on dispatch and delivery coordination.",
  },
  {
    title: "Parcel Processing Facilities",
    body: "May require scanning, handling and documentation support.",
  },
  {
    title: "Multi-Location Logistics Networks",
    body: "May need separate workforce plans for different facilities.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Share facility requirements.",
    body: "Identify hubs, locations and vacancies.",
  },
  {
    n: "02",
    title: "Define job conditions.",
    body: "Specify roles, shifts, compensation and eligibility.",
  },
  {
    n: "03",
    title: "Explore candidate channels.",
    body: "GigKaro assesses suitable recruitment opportunities.",
  },
  {
    n: "04",
    title: "Complete employer evaluation.",
    body: "The employer reviews candidates and conducts mandatory checks.",
  },
  {
    n: "05",
    title: "Coordinate selection and joining.",
    body: "Proceed according to the agreed service scope.",
  },
] as const;

const relatedLinks = [
  {
    label: "E-Commerce Fulfillment Hiring",
    href: "/ecommerce-fulfillment-hiring/",
  },
  { label: "Picker & Packer Hiring", href: "/picker-packer-hiring/" },
  { label: "Last-Mile Delivery Hiring", href: "/last-mile-delivery-hiring/" },
  {
    label: "Delivery Workforce Expansion",
    href: "/delivery-workforce-expansion/",
  },
] as const;

function createRow(): HubRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
    facility: "",
    role: "",
    headcount: "",
    joiningDate: "",
  };
}

export function LogisticsHubStaffingPage() {
  const [rows, setRows] = useState<HubRow[]>([createRow()]);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function updateRow(id: string, patch: Partial<HubRow>) {
    setRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function applyMatrix() {
    const filled = rows.filter(
      (row) => row.facility.trim() || row.role || row.headcount.trim(),
    );
    const total = filled.reduce((sum, row) => {
      const n = Number(row.headcount);
      return Number.isFinite(n) && n > 0 ? sum + n : sum;
    }, 0);
    const first = filled[0];
    const matrixLines = filled.map((row, index) => {
      const parts = [
        `Hub ${index + 1}: ${row.facility.trim() || "Facility TBD"}`,
        row.role || "Role TBD",
        row.headcount.trim() ? `${row.headcount.trim()} openings` : null,
        row.joiningDate ? `joining ${row.joiningDate}` : null,
      ].filter(Boolean);
      return parts.join(" · ");
    });

    setDraft({
      areaPincode: first?.facility.trim() || "",
      role: first?.role || "",
      headcount: total > 0 ? String(total) : first?.headcount.trim() || "",
      joiningDate: first?.joiningDate || "",
      additionalRequirements: matrixLines.length
        ? `Hub workforce matrix:\n${matrixLines.join("\n")}`
        : "",
      eligibility:
        "Facility-level logistics hub requirements. Roles and headcount listed in additional notes.",
    });
    trackEmployerCta(SOURCE, "hub_workforce_matrix_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="lhs-page">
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

      <section className="lhs-hero">
        <div className="container lhs-hero-grid">
          <div className="lhs-hero-copy">
            <Breadcrumb items={[{ label: "Logistics Hub Staffing" }]} />
            <p className="eyebrow">LOGISTICS HUB WORKFORCE</p>
            <h1>Parcels Move Through Networks. People Keep Them Moving.</h1>
            <p className="dss-lead">
              A logistics hub connects shipments, routes, vehicles and
              destinations.
            </p>
            <p>
              But every stage of sorting, handling and dispatch depends on people
              performing defined operational tasks.
            </p>
            <p>
              When a hub opens, expands or needs replacement workers, recruitment
              becomes part of maintaining its operating capacity.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps logistics employers explore local recruitment for
              hub and sorting-centre workforce requirements.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_logistics_hub_staff",
                    "#final-cta",
                  )
                }
              >
                Hire Logistics Hub Staff
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#roles"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_hub_workforce_roles",
                    "#roles",
                  )
                }
              >
                Explore Hub Workforce Roles
              </a>
            </div>
          </div>
          <div className="lhs-hero-media">
            <figure className="lhs-hero-visual">
              <img
                src="/images/hiring/logistics-hub-staffing.jpg"
                alt="Workers scanning and sorting parcels at tables inside an Indian logistics hub"
                width={960}
                height={720}
                decoding="async"
              />
              <ol className="lhs-ops-flow" aria-label="Employer operational flow">
                {opsFlow.map((step, index) => (
                  <li key={step}>
                    <span>{String(index + 1).padStart(2, "0")}</span>
                    <strong>{step}</strong>
                  </li>
                ))}
              </ol>
            </figure>
            <p className="lhs-ops-note">
              Illustrates the employer&apos;s hub operations — not a GigKaro
              technology product.
            </p>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The operational problem</p>
        <h2>A Logistics Network Is Only as Coordinated as Its Hubs.</h2>
        <p>
          Distribution networks may operate across several cities, but each hub
          has its own staffing requirements.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Hub variance</span>
            <p>
              A regional sorting centre may need personnel for parcel
              classification. A smaller local hub may need dispatch support.
              Another facility may require workers for inbound handling or
              additional shifts.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Site briefs</span>
            <p>
              Recruitment should reflect the tasks, location and work conditions
              of each site.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            A broad request for logistics manpower may not provide enough detail
            to identify suitable candidates.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Workforce categories</p>
          <h2>Frontline Roles Across Logistics Hubs</h2>
          <p className="dph-section-intro">
            Equipment operation and safety-sensitive tasks require appropriate
            qualifications, training and authorization.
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

      <section className="dss-scenarios-band">
        <div className="container section dph-block">
          <p className="eyebrow">Hiring by hub type</p>
          <h2>Different Hubs. Different Workforce Requirements.</h2>
          <div className="dss-scenario-grid">
            {hubTypes.map((item) => (
              <article key={item.title}>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
          <p className="dph-section-intro">
            Employers should define responsibilities and eligibility for each
            facility rather than assuming one staffing model applies everywhere.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="hub-matrix">
        <p className="eyebrow">Location-based recruitment</p>
        <h2>The Hub Address Is Part of the Hiring Requirement.</h2>
        <p>
          For logistics workers, the facility location and shift schedule can
          influence candidate suitability.
        </p>
        <p>
          Employers should identify the exact reporting location, working hours
          and physical requirements where relevant.
        </p>
        <p>
          GigKaro&apos;s hyperlocal recruitment approach helps businesses
          structure workforce requirements around actual facilities.
        </p>

        <div className="dss-brief panel lhs-matrix">
          <div className="dss-brief-copy">
            <h3>Hub Workforce Matrix</h3>
            <p>
              Working requirement-entry component. Rows represent facilities;
              columns represent roles, headcount and joining dates — not a
              coverage dashboard.
            </p>
          </div>
          <div className="lhs-matrix-table" role="table" aria-label="Hub workforce matrix">
            <div className="lhs-matrix-head" role="row">
              <span role="columnheader">Facility / hub</span>
              <span role="columnheader">Role</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Joining date</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="lhs-matrix-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label
                    className="sr-only"
                    htmlFor={`lhs-facility-${row.id}`}
                  >
                    Facility {index + 1}
                  </label>
                  <input
                    id={`lhs-facility-${row.id}`}
                    value={row.facility}
                    onChange={(e) =>
                      updateRow(row.id, { facility: e.target.value })
                    }
                    placeholder="Hub / pincode"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`lhs-role-${row.id}`}>
                    Role {index + 1}
                  </label>
                  <select
                    id={`lhs-role-${row.id}`}
                    value={row.role}
                    onChange={(e) =>
                      updateRow(row.id, { role: e.target.value })
                    }
                  >
                    <option value="">Select role</option>
                    {logisticsHubRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label
                    className="sr-only"
                    htmlFor={`lhs-count-${row.id}`}
                  >
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`lhs-count-${row.id}`}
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
                    htmlFor={`lhs-joining-${row.id}`}
                  >
                    Joining date {index + 1}
                  </label>
                  <input
                    id={`lhs-joining-${row.id}`}
                    type="date"
                    value={row.joiningDate}
                    onChange={(e) =>
                      updateRow(row.id, { joiningDate: e.target.value })
                    }
                  />
                </div>
                <button
                  type="button"
                  className="lhs-matrix-remove"
                  aria-label={`Remove hub row ${index + 1}`}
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
          <div className="lhs-matrix-actions">
            <button
              type="button"
              className="button button-outline"
              onClick={() => setRows((prev) => [...prev, createRow()])}
            >
              <Plus size={16} aria-hidden />
              Add another hub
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

      <section className="container section dph-block" id="how-it-works">
        <p className="eyebrow">The GigKaro process</p>
        <h2>From Hub Requirement to Recruitment Coordination</h2>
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
              "submit_logistics_workforce_requirements",
              "#final-cta",
            )
          }
        >
          Submit Logistics Workforce Requirements
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Recruitment That Recognizes the Local Nature of Logistics.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro focuses on frontline hiring requirements across local
            operating areas.
          </li>
          <li>
            For logistics businesses, this creates a clearer way to discuss
            staffing by facility rather than only by company-wide headcount.
          </li>
          <li>
            The recruitment proposition is oriented toward actual joining
            outcomes, subject to agreed terms.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {logisticsHubStaffingFaqs.map((item) => (
            <details key={item.question} name="lhs-faq">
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
              Your Logistics Network Has Hubs. Give Each One a Workforce Plan.
            </h2>
            <p>Share the facilities, roles and headcount you need.</p>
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
            id="logistics-hub-staffing-form"
            sourcePage={SOURCE}
            roleOptions={logisticsHubRoleOptions}
            submitLabel="Start Logistics Hub Recruitment"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need hub staff?</strong>
          <small>Share a facility-level workforce matrix</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_logistics_hub_cta", "#final-cta")
          }
        >
          Hire Staff
        </a>
      </div>
    </article>
  );
}
