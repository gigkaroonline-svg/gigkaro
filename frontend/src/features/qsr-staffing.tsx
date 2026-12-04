"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  CreditCard,
  MapPinned,
  Package,
  Plus,
  Sparkles,
  Trash2,
  Users,
  UtensilsCrossed,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  qsrRoleOptions,
  qsrShiftOptions,
  qsrStaffingFaqs,
  qsrStaffingPath,
} from "@/data/qsr-staffing";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = qsrStaffingPath;

type BuilderRow = {
  id: string;
  outletLocation: string;
  role: string;
  headcount: string;
  shift: string;
  experience: string;
  compensation: string;
  joiningDate: string;
};

const roles = [
  {
    title: "QSR Crew Members",
    body: "For relevant counter and routine outlet responsibilities.",
    Icon: Users,
  },
  {
    title: "Kitchen Assistants",
    body: "For appropriate food preparation support.",
    Icon: UtensilsCrossed,
  },
  {
    title: "Counter Service Staff",
    body: "For customer service and order handling.",
    Icon: Building2,
  },
  {
    title: "Cashiers",
    body: "For relevant billing responsibilities.",
    Icon: CreditCard,
  },
  {
    title: "Packing and Handoff Personnel",
    body: "For suitable order packing and coordination.",
    Icon: Package,
  },
  {
    title: "Cleaning and Utility Staff",
    body: "For outlet cleaning and operational support.",
    Icon: Sparkles,
  },
] as const;

const useCases = [
  {
    title: "New QSR Outlet Openings",
    body: "Initial workforce recruitment.",
  },
  {
    title: "Multi-Outlet Chains",
    body: "Location-specific staffing requirements.",
  },
  {
    title: "Franchise Operations",
    body: "Relevant hiring needs for individual outlets.",
  },
  {
    title: "Replacement Recruitment",
    body: "Hiring for existing positions.",
  },
  {
    title: "Additional Operating Shifts",
    body: "Workforce requirements for revised schedules.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Identify outlets.",
    body: "Share locations and reporting addresses.",
  },
  {
    n: "02",
    title: "Define crew requirements.",
    body: "Specify roles and headcount.",
  },
  {
    n: "03",
    title: "Confirm job conditions.",
    body: "Clarify shifts, training and compensation.",
  },
  {
    n: "04",
    title: "Explore recruitment channels.",
    body: "GigKaro assesses relevant candidate sourcing opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The operator verifies suitability and required food safety compliance.",
  },
] as const;

const relatedLinks = [
  {
    label: "Restaurant Staff Hiring",
    href: "/restaurant-staff-hiring/",
  },
  {
    label: "Cloud Kitchen Staff Hiring",
    href: "/cloud-kitchen-staff-hiring/",
  },
  {
    label: "Hospitality Support Staff Hiring",
    href: "/hospitality-support-staff-hiring/",
  },
  {
    label: "Retail Store Staff Hiring",
    href: "/retail-store-staff-hiring/",
  },
] as const;

function newRow(): BuilderRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    outletLocation: "",
    role: "",
    headcount: "",
    shift: "",
    experience: "",
    compensation: "",
    joiningDate: "",
  };
}

export function QsrStaffingPage() {
  const [rows, setRows] = useState<BuilderRow[]>([newRow()]);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);
  const [outletPanel, setOutletPanel] = useState<{
    outletLocation: string;
    role: string;
    headcount: string;
  }>({
    outletLocation: "",
    role: qsrRoleOptions[0],
    headcount: "",
  });

  function updateRow(id: string, patch: Partial<BuilderRow>) {
    setRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function applyOutletPanel() {
    setDraft({
      areaPincode: outletPanel.outletLocation.trim(),
      role: outletPanel.role,
      headcount: outletPanel.headcount.trim(),
      additionalRequirements: outletPanel.outletLocation.trim()
        ? `QSR outlet staffing panel:\nOutlet location: ${outletPanel.outletLocation.trim()}`
        : "QSR outlet staffing panel",
      eligibility:
        "QSR outlet staffing. Confirm shift, training, food safety and compensation in the enquiry form.",
    });
    trackEmployerCta(SOURCE, "qsr_outlet_panel_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  function applyBuilder() {
    const filled = rows.filter(
      (row) =>
        row.role ||
        row.outletLocation.trim() ||
        row.headcount.trim() ||
        row.compensation.trim(),
    );
    const primary = filled[0] || rows[0];
    const totalHeadcount = filled.reduce((sum, row) => {
      const n = Number(row.headcount);
      return sum + (Number.isFinite(n) ? n : 0);
    }, 0);

    const additional = filled
      .map((row, index) => {
        const parts = [
          row.role || "Role TBD",
          row.outletLocation.trim() || "Outlet location TBD",
          row.headcount ? `${row.headcount} openings` : null,
          row.experience ? `Experience: ${row.experience}` : null,
          row.shift ? `Shift: ${row.shift}` : null,
          row.compensation ? `Compensation: ${row.compensation}` : null,
          row.joiningDate ? `Joining: ${row.joiningDate}` : null,
        ].filter(Boolean);
        return `Outlet requirement ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      areaPincode: primary.outletLocation.trim(),
      role: primary.role || qsrRoleOptions[0],
      headcount:
        totalHeadcount > 0 ? String(totalHeadcount) : primary.headcount.trim(),
      joiningDate: primary.joiningDate,
      shiftSchedule: primary.shift,
      eligibility: [
        primary.experience ? `Experience: ${primary.experience}` : null,
        primary.compensation
          ? `Compensation: ${primary.compensation}`
          : null,
        primary.shift ? `Shift: ${primary.shift}` : null,
        "Food safety, hygiene and training requirements to be confirmed by employer.",
      ]
        .filter(Boolean)
        .join(" · "),
      additionalRequirements: additional
        ? `QSR outlet staffing matrix:\n${additional}`
        : "",
    });
    trackEmployerCta(SOURCE, "qsr_outlet_matrix_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="qsrs-page">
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

      <section className="qsrs-hero">
        <div className="container qsrs-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "QSR Staffing" }]} />
            <p className="eyebrow">QUICK-SERVICE RESTAURANT WORKFORCE</p>
            <h1>Fast Service Depends on People Who Know Their Roles.</h1>
            <p className="dss-lead">
              Quick-service restaurants are built around repeatable operating
              processes.
            </p>
            <p>
              But every order still depends on people handling preparation,
              customer service, billing and coordination.
            </p>
            <p>
              For QSR chains and franchise operators, recruitment requirements
              vary by outlet, role and shift.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for
              quick-service restaurant workforce needs.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(SOURCE, "hire_qsr_staff", "#final-cta")
                }
              >
                Hire QSR Staff
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#roles"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_qsr_workforce_roles",
                    "#roles",
                  )
                }
              >
                Explore QSR Workforce Roles
              </a>
            </div>
            <p className="dph-support-line">
              Outlet-level hiring | Crew and kitchen roles | Multi-outlet
              requirements
            </p>
          </div>
          <div className="qsrs-hero-media">
            <figure className="qsrs-hero-visual">
              <img
                src="/images/hiring/qsr-staffing.jpg"
                alt="QSR staff training session with crew trainees and kitchen operations in an Indian quick-service restaurant"
                width={960}
                height={1200}
                decoding="async"
              />
              <figcaption>
                Quick-service restaurant floor staffing for counter and kitchen roles.
              </figcaption>
            </figure>
            <aside
              className="qsrs-hero-panel"
              aria-label="Outlet staffing panel"
            >
              <p className="eyebrow">Outlet panel</p>
              <strong>Location · role · headcount</strong>
              <div className="qsrs-hero-panel-fields">
                <div className="form-field">
                  <label htmlFor="qsrs-hero-location">Outlet location</label>
                  <input
                    id="qsrs-hero-location"
                    value={outletPanel.outletLocation}
                    onChange={(e) =>
                      setOutletPanel((prev) => ({
                        ...prev,
                        outletLocation: e.target.value,
                      }))
                    }
                    placeholder="Outlet / pincode / locality"
                  />
                </div>
                <div className="form-field">
                  <label htmlFor="qsrs-hero-role">Role category</label>
                  <select
                    id="qsrs-hero-role"
                    value={outletPanel.role}
                    onChange={(e) =>
                      setOutletPanel((prev) => ({
                        ...prev,
                        role: e.target.value,
                      }))
                    }
                  >
                    {qsrRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field">
                  <label htmlFor="qsrs-hero-headcount">Headcount</label>
                  <input
                    id="qsrs-hero-headcount"
                    type="number"
                    min={1}
                    max={10000}
                    value={outletPanel.headcount}
                    onChange={(e) =>
                      setOutletPanel((prev) => ({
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
                onClick={applyOutletPanel}
              >
                Continue to enquiry
                <ArrowRight size={15} aria-hidden />
              </button>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block qsrs-challenge">
        <p className="eyebrow">The QSR operating challenge</p>
        <h2>Standardized Operations Still Need Location-Specific Teams.</h2>
        <p>
          QSR businesses may use consistent menus, equipment and operating
          procedures across outlets. But workforce requirements can differ.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">New outlet</span>
            <p>A new outlet may need an initial crew.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Established</span>
            <p>An established location may require replacement staff.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Schedule change</span>
            <p>
              Another outlet may need additional employees for a revised
              schedule.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Recruitment should reflect each location&apos;s approved headcount
            and role requirements.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">QSR workforce categories</p>
          <h2>The Teams Behind Quick-Service Operations</h2>
          <p className="dph-section-intro">
            Employers should define food safety, hygiene, training and shift
            requirements.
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

      <section className="qsrs-location-band">
        <div className="container section dph-block">
          <p className="eyebrow">Outlet-level workforce planning</p>
          <h2>Every QSR Outlet Has Its Own Hiring Requirement.</h2>
          <p>
            A QSR chain may operate across several cities and franchise
            locations.
          </p>
          <p>
            Each outlet may require a different combination of roles and shifts.
          </p>
          <p>
            GigKaro&apos;s hyperlocal recruitment approach helps employers
            describe vacancies by outlet.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="hiring-matrix">
        <p className="eyebrow">Signature module</p>
        <h2>QSR Outlet Staffing Matrix</h2>
        <p>
          Capture outlet location, role category, headcount, shift, experience,
          compensation conditions and expected joining date. Submit several
          outlets within one requirement.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Multi-outlet QSR staffing
              requirement
            </h3>
            <p>
              One row per outlet and role. Totals feed the enquiry form — not a
              live staffing dashboard.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="QSR outlet staffing matrix"
          >
            <div className="hsp-builder-head" role="row">
              <span role="columnheader">Outlet location</span>
              <span role="columnheader">Role category</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Shift</span>
              <span role="columnheader">Experience</span>
              <span role="columnheader">Compensation</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="hsp-builder-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`qsrs-loc-${row.id}`}>
                    Outlet location {index + 1}
                  </label>
                  <input
                    id={`qsrs-loc-${row.id}`}
                    value={row.outletLocation}
                    onChange={(e) =>
                      updateRow(row.id, { outletLocation: e.target.value })
                    }
                    placeholder="Outlet / pincode / locality"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`qsrs-role-${row.id}`}>
                    Role category {index + 1}
                  </label>
                  <select
                    id={`qsrs-role-${row.id}`}
                    value={row.role}
                    onChange={(e) =>
                      updateRow(row.id, { role: e.target.value })
                    }
                  >
                    <option value="">Select role</option>
                    {qsrRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`qsrs-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`qsrs-count-${row.id}`}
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
                  <label className="sr-only" htmlFor={`qsrs-shift-${row.id}`}>
                    Shift {index + 1}
                  </label>
                  <select
                    id={`qsrs-shift-${row.id}`}
                    value={row.shift}
                    onChange={(e) =>
                      updateRow(row.id, { shift: e.target.value })
                    }
                  >
                    <option value="">Select shift</option>
                    {qsrShiftOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`qsrs-exp-${row.id}`}>
                    Experience {index + 1}
                  </label>
                  <input
                    id={`qsrs-exp-${row.id}`}
                    value={row.experience}
                    onChange={(e) =>
                      updateRow(row.id, { experience: e.target.value })
                    }
                    placeholder="e.g. QSR / counter"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`qsrs-pay-${row.id}`}>
                    Compensation {index + 1}
                  </label>
                  <input
                    id={`qsrs-pay-${row.id}`}
                    value={row.compensation}
                    onChange={(e) =>
                      updateRow(row.id, { compensation: e.target.value })
                    }
                    placeholder="e.g. as per brand"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`qsrs-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`qsrs-join-${row.id}`}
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
                  aria-label={`Remove outlet row ${index + 1}`}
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
              Add outlet requirement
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
          <h2>Where QSR Recruitment Fits</h2>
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
          <h2>From Outlet Details to Employer Evaluation</h2>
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
                "share_qsr_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your QSR Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Hyperlocal Recruitment for Distributed Restaurant Operations.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro helps QSR businesses organize workforce requirements around
            individual outlets and roles.
          </li>
          <li>
            The objective is to support relevant local candidate sourcing for
            clearly defined positions.
          </li>
          <li>
            GigKaro does not claim to manage restaurant operations or guarantee
            staffing across all locations.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {qsrStaffingFaqs.map((item) => (
            <details key={item.question} name="qsrs-faq">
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
            <h2>Every Outlet Needs the Team Behind Its Service.</h2>
            <p>
              Tell GigKaro which QSR locations and roles require recruitment.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for eligibility,
              food safety training and onboarding decisions unless otherwise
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
            id="qsr-staffing-form"
            sourcePage={SOURCE}
            roleOptions={qsrRoleOptions}
            submitLabel="Start QSR Staff Recruitment"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need QSR staff?</strong>
          <small>Share outlet roles and headcount</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_qsr_cta", "#final-cta")
          }
        >
          Hire QSR Staff
        </a>
      </div>
    </article>
  );
}
