"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  BedDouble,
  Building2,
  ClipboardList,
  MapPinned,
  Plus,
  Sparkles,
  Trash2,
  Users,
  ConciergeBell,
  Wrench,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  hospitalityDepartmentOptions,
  hospitalityRoleOptions,
  hospitalityShiftOptions,
  hospitalitySupportStaffHiringFaqs,
  hospitalitySupportStaffHiringPath,
} from "@/data/hospitality-support-staff-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = hospitalitySupportStaffHiringPath;

type BuilderRow = {
  id: string;
  propertyLocation: string;
  department: string;
  role: string;
  headcount: string;
  shiftRequirements: string;
  experience: string;
  joiningDate: string;
};

const roles = [
  {
    title: "Housekeeping Personnel",
    body: "For relevant room and common-area cleaning responsibilities.",
    Icon: Sparkles,
  },
  {
    title: "Guest Service Assistants",
    body: "For appropriate guest support tasks.",
    Icon: ConciergeBell,
  },
  {
    title: "Room Attendants",
    body: "For suitable room preparation responsibilities.",
    Icon: BedDouble,
  },
  {
    title: "Public Area Cleaning Staff",
    body: "For relevant common-area maintenance activities.",
    Icon: ClipboardList,
  },
  {
    title: "Hospitality Utility Personnel",
    body: "For operational support requirements.",
    Icon: Wrench,
  },
  {
    title: "Service Coordination Assistants",
    body: "For appropriate scheduling and administrative support.",
    Icon: Users,
  },
] as const;

const useCases = [
  {
    title: "New Property Openings",
    body: "Initial workforce requirements.",
  },
  {
    title: "Hotel Chains",
    body: "Location-specific recruitment.",
  },
  {
    title: "Serviced Apartment Operators",
    body: "Relevant property support roles.",
  },
  {
    title: "Replacement Vacancies",
    body: "Recruitment for existing positions.",
  },
  {
    title: "Additional Operating Shifts",
    body: "Hiring requirements for revised schedules.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Share property locations.",
    body: "Identify reporting addresses.",
  },
  {
    n: "02",
    title: "Define departments and roles.",
    body: "Specify responsibilities and headcount.",
  },
  {
    n: "03",
    title: "Confirm work conditions.",
    body: "Clarify shifts, experience and compensation.",
  },
  {
    n: "04",
    title: "Explore recruitment channels.",
    body: "GigKaro assesses suitable candidate sourcing opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The operator verifies suitability and applicable workplace requirements.",
  },
] as const;

const relatedLinks = [
  {
    label: "Restaurant Staff Hiring",
    href: "/restaurant-staff-hiring/",
  },
  {
    label: "Retail Store Staff Hiring",
    href: "/retail-store-staff-hiring/",
  },
  {
    label: "Store Promoter Hiring",
    href: "/store-promoter-hiring/",
  },
  {
    label: "Field Sales Executive Hiring",
    href: "/field-sales-executive-hiring/",
  },
] as const;

function newRow(): BuilderRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    propertyLocation: "",
    department: "",
    role: "",
    headcount: "",
    shiftRequirements: "",
    experience: "",
    joiningDate: "",
  };
}

export function HospitalitySupportStaffHiringPage() {
  const [rows, setRows] = useState<BuilderRow[]>([newRow()]);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);
  const [heroPanel, setHeroPanel] = useState<{
    department: string;
    location: string;
    headcount: string;
  }>({
    department: hospitalityDepartmentOptions[0],
    location: "",
    headcount: "",
  });

  function updateRow(id: string, patch: Partial<BuilderRow>) {
    setRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function applyHeroPanel() {
    setDraft({
      areaPincode: heroPanel.location.trim(),
      role: hospitalityRoleOptions[0],
      headcount: heroPanel.headcount.trim(),
      additionalRequirements: [
        "Hospitality hero hiring panel:",
        heroPanel.department
          ? `Department: ${heroPanel.department}`
          : null,
        heroPanel.location.trim()
          ? `Property location: ${heroPanel.location.trim()}`
          : null,
      ]
        .filter(Boolean)
        .join("\n"),
      eligibility:
        "Hospitality support staffing. Confirm department, shift, experience, conduct and compensation in the enquiry form.",
    });
    trackEmployerCta(SOURCE, "hospitality_hero_panel_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  function applyBuilder() {
    const filled = rows.filter(
      (row) =>
        row.role ||
        row.propertyLocation.trim() ||
        row.department ||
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
          row.role || "Hospitality role TBD",
          row.department ? `Department: ${row.department}` : null,
          row.propertyLocation.trim() || "Property location TBD",
          row.headcount ? `${row.headcount} openings` : null,
          row.experience ? `Experience: ${row.experience}` : null,
          row.shiftRequirements ? `Shift: ${row.shiftRequirements}` : null,
          row.joiningDate ? `Joining: ${row.joiningDate}` : null,
        ].filter(Boolean);
        return `Property requirement ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      areaPincode: primary.propertyLocation.trim(),
      role: primary.role || hospitalityRoleOptions[0],
      headcount:
        totalHeadcount > 0 ? String(totalHeadcount) : primary.headcount.trim(),
      joiningDate: primary.joiningDate,
      shiftSchedule: primary.shiftRequirements,
      eligibility: [
        primary.department ? `Department: ${primary.department}` : null,
        primary.experience ? `Experience: ${primary.experience}` : null,
        primary.shiftRequirements
          ? `Shift: ${primary.shiftRequirements}`
          : null,
        "Employer confirms workplace conduct, training, safety and shift requirements.",
      ]
        .filter(Boolean)
        .join(" · "),
      additionalRequirements: additional
        ? `Hospitality property hiring planner:\n${additional}`
        : "",
    });
    trackEmployerCta(
      SOURCE,
      "hospitality_property_hiring_planner_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="hssh-page">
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

      <section className="hssh-hero">
        <div className="container hssh-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Hospitality Support Staff Hiring" }]} />
            <p className="eyebrow">HOSPITALITY WORKFORCE RECRUITMENT</p>
            <h1>Every Guest Experience Has a Team Working Behind It.</h1>
            <p className="dss-lead">
              A hospitality business is judged by the experience it delivers.
            </p>
            <p>
              Behind that experience are people preparing rooms, supporting
              guests, maintaining shared spaces and coordinating everyday
              operations.
            </p>
            <p>
              For hospitality operators, workforce requirements vary by
              property, department and shift.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for
              hospitality support personnel.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_hospitality_support_staff",
                    "#final-cta",
                  )
                }
              >
                Hire Hospitality Support Staff
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#roles"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_hospitality_roles",
                    "#roles",
                  )
                }
              >
                Explore Hospitality Roles
              </a>
            </div>
            <p className="dph-support-line">
              Property-level requirements | Frontline recruitment |
              Multi-location hiring
            </p>
          </div>
          <div className="hssh-hero-media">
            <figure className="hssh-hero-visual">
              <img
                src="/images/hiring/hospitality-support-staff-hiring.jpg"
                alt="Indian hospitality support staff preparing a hotel guest room and coordinating housekeeping operations in a professional property corridor"
                width={960}
                height={1200}
                decoding="async"
              />
              <figcaption>
                Hospitality support staffing across hotels and service properties.
              </figcaption>
            </figure>
            <aside
              className="hssh-hero-panel"
              aria-label="Compact property hiring panel"
            >
              <p className="eyebrow">Hiring panel</p>
              <strong>Department · location · headcount</strong>
              <div className="hssh-hero-panel-fields">
                <div className="form-field">
                  <label htmlFor="hssh-hero-department">Department</label>
                  <select
                    id="hssh-hero-department"
                    value={heroPanel.department}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        department: e.target.value,
                      }))
                    }
                  >
                    {hospitalityDepartmentOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field">
                  <label htmlFor="hssh-hero-location">Location</label>
                  <input
                    id="hssh-hero-location"
                    value={heroPanel.location}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        location: e.target.value,
                      }))
                    }
                    placeholder="Property / pincode / locality"
                  />
                </div>
                <div className="form-field">
                  <label htmlFor="hssh-hero-headcount">Headcount</label>
                  <input
                    id="hssh-hero-headcount"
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
                    placeholder="e.g. 8"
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

      <section className="container section dph-block hssh-challenge">
        <p className="eyebrow">The operating challenge</p>
        <h2>A Hospitality Property Runs on More Than Its Front Desk.</h2>
        <p>
          Hospitality operations involve many recurring tasks across the
          property.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Rooms</span>
            <p>Rooms must be prepared.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Common areas</span>
            <p>Common areas require attention.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Guest support</span>
            <p>Guests need assistance.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Shift coordination</span>
            <p>
              Service teams must coordinate responsibilities across shifts.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            When a property opens or vacancies arise, recruitment should reflect
            these specific operational needs. A broad request for hotel manpower
            may not explain the roles, schedules or experience required.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Hospitality workforce categories</p>
          <h2>The People Behind Property Operations</h2>
          <p className="dph-section-intro">
            Employers should define workplace conduct, training, safety and
            shift requirements.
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
        <p className="eyebrow">Property-level workforce planning</p>
        <h2>Every Property Has Different Staffing Requirements.</h2>
        <p>
          A hotel group may operate several properties across a city or region.
          Each property may have different departments, shifts and vacancies.
        </p>
        <p>
          GigKaro&apos;s pincode-level recruitment approach helps employers
          describe workforce needs around actual property locations.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Hospitality Property Hiring
              Planner
            </h3>
            <p>
              Capture property location, department, roles, headcount, shift
              requirements, experience expectations and expected joining date.
              Add multiple property rows within one employer enquiry — this is
              totals feed your multi-property hiring enquiry.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="Hospitality property hiring planner"
          >
            <div className="hsp-builder-head" role="row">
              <span role="columnheader">Property location</span>
              <span role="columnheader">Department</span>
              <span role="columnheader">Required roles</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Shift</span>
              <span role="columnheader">Experience</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="hsp-builder-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hssh-loc-${row.id}`}>
                    Property location {index + 1}
                  </label>
                  <input
                    id={`hssh-loc-${row.id}`}
                    value={row.propertyLocation}
                    onChange={(e) =>
                      updateRow(row.id, {
                        propertyLocation: e.target.value,
                      })
                    }
                    placeholder="Property / pincode / locality"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hssh-dept-${row.id}`}>
                    Department {index + 1}
                  </label>
                  <select
                    id={`hssh-dept-${row.id}`}
                    value={row.department}
                    onChange={(e) =>
                      updateRow(row.id, { department: e.target.value })
                    }
                  >
                    <option value="">Select department</option>
                    {hospitalityDepartmentOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hssh-role-${row.id}`}>
                    Required role {index + 1}
                  </label>
                  <select
                    id={`hssh-role-${row.id}`}
                    value={row.role}
                    onChange={(e) =>
                      updateRow(row.id, { role: e.target.value })
                    }
                  >
                    <option value="">Select role</option>
                    {hospitalityRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hssh-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`hssh-count-${row.id}`}
                    type="number"
                    min={1}
                    max={10000}
                    value={row.headcount}
                    onChange={(e) =>
                      updateRow(row.id, { headcount: e.target.value })
                    }
                    placeholder="e.g. 6"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hssh-shift-${row.id}`}>
                    Shift requirements {index + 1}
                  </label>
                  <select
                    id={`hssh-shift-${row.id}`}
                    value={row.shiftRequirements}
                    onChange={(e) =>
                      updateRow(row.id, {
                        shiftRequirements: e.target.value,
                      })
                    }
                  >
                    <option value="">Select shift</option>
                    {hospitalityShiftOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hssh-exp-${row.id}`}>
                    Experience expectations {index + 1}
                  </label>
                  <input
                    id={`hssh-exp-${row.id}`}
                    value={row.experience}
                    onChange={(e) =>
                      updateRow(row.id, { experience: e.target.value })
                    }
                    placeholder="e.g. hotel housekeeping"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`hssh-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`hssh-join-${row.id}`}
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
                  aria-label={`Remove property row ${index + 1}`}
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
              Add property requirement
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
          <h2>Where Hospitality Support Recruitment Fits</h2>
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
          <h2>From Property Locations to Employer Evaluation</h2>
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
                "share_hospitality_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Hospitality Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>
          Local Recruitment for Hospitality Businesses That Operate Through
          Properties.
        </h2>
        <p>
          GigKaro helps employers organize support staff requirements by
          property, department and role.
        </p>
        <p>
          The objective is to support relevant local candidate sourcing for
          clearly defined vacancies.
        </p>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {hospitalitySupportStaffHiringFaqs.map((item) => (
            <details key={item.question} name="hssh-faq">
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
            <h2>Every Property Needs the People Behind Its Service.</h2>
            <p>
              Tell GigKaro which hospitality roles your business needs and
              where.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for eligibility,
              workplace conduct, training and onboarding decisions unless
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
            id="hospitality-support-staff-hiring-form"
            sourcePage={SOURCE}
            roleOptions={hospitalityRoleOptions}
            submitLabel="Start Hospitality Staff Recruitment"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need hospitality support staff?</strong>
          <small>Share property, department and headcount</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_hospitality_cta", "#final-cta")
          }
        >
          Hire Hospitality Support Staff
        </a>
      </div>
    </article>
  );
}
