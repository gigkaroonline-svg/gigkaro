"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  CreditCard,
  Headphones,
  MapPinned,
  Plus,
  ShoppingBasket,
  Trash2,
  Users,
  Warehouse,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  supermarketRoleOptions,
  supermarketShiftOptions,
  supermarketStaffHiringFaqs,
  supermarketStaffHiringPath,
} from "@/data/supermarket-staff-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = supermarketStaffHiringPath;

type BuilderRow = {
  id: string;
  storeLocation: string;
  departmentOrRole: string;
  headcount: string;
  shift: string;
  experience: string;
  joiningDate: string;
};

const roles = [
  {
    title: "Shelf Stocking Personnel",
    body: "Support shelf replenishment and product arrangement.",
    Icon: ShoppingBasket,
  },
  {
    title: "Cashiers",
    body: "Handle relevant billing responsibilities.",
    Icon: CreditCard,
  },
  {
    title: "Store Assistants",
    body: "Support daily supermarket activities.",
    Icon: Users,
  },
  {
    title: "Inventory Assistants",
    body: "Assist with stock records and counts.",
    Icon: ClipboardList,
  },
  {
    title: "Receiving and Stockroom Personnel",
    body: "Support goods receiving and storage activities.",
    Icon: Warehouse,
  },
  {
    title: "Customer Assistance Staff",
    body: "Support relevant in-store customer needs.",
    Icon: Headphones,
  },
] as const;

const useCases = [
  {
    title: "New Supermarket Openings",
    body: "Initial store workforce requirements.",
  },
  {
    title: "Grocery Retail Chains",
    body: "Multi-location hiring.",
  },
  {
    title: "Department-Level Vacancies",
    body: "Role-specific recruitment.",
  },
  {
    title: "Replacement Requirements",
    body: "Hiring for existing positions.",
  },
  {
    title: "Additional Operating Shifts",
    body: "Recruitment for revised schedules.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Share store details.",
    body: "Identify locations and departments.",
  },
  {
    n: "02",
    title: "Define roles and headcount.",
    body: "Specify workforce requirements.",
  },
  {
    n: "03",
    title: "Confirm job conditions.",
    body: "Clarify shifts, experience and compensation.",
  },
  {
    n: "04",
    title: "Explore candidate channels.",
    body: "GigKaro assesses relevant recruitment opportunities.",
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
] as const;

function newRow(): BuilderRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    storeLocation: "",
    departmentOrRole: "",
    headcount: "",
    shift: "",
    experience: "",
    joiningDate: "",
  };
}

export function SupermarketStaffHiringPage() {
  const [rows, setRows] = useState<BuilderRow[]>([newRow()]);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);
  const [deptPanel, setDeptPanel] = useState<{
    storeLocation: string;
    departmentOrRole: string;
    headcount: string;
  }>({
    storeLocation: "",
    departmentOrRole: supermarketRoleOptions[0],
    headcount: "",
  });

  function updateRow(id: string, patch: Partial<BuilderRow>) {
    setRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function applyDeptPanel() {
    setDraft({
      areaPincode: deptPanel.storeLocation.trim(),
      role: deptPanel.departmentOrRole,
      headcount: deptPanel.headcount.trim(),
      additionalRequirements: deptPanel.storeLocation.trim()
        ? `Supermarket department hiring panel:\nStore location: ${deptPanel.storeLocation.trim()}`
        : "Supermarket department hiring panel",
      eligibility:
        "Supermarket department staffing. Confirm shift, experience and compensation in the enquiry form.",
    });
    trackEmployerCta(
      SOURCE,
      "supermarket_department_panel_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  function applyBuilder() {
    const filled = rows.filter(
      (row) =>
        row.departmentOrRole ||
        row.storeLocation.trim() ||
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
          row.departmentOrRole || "Department / role TBD",
          row.storeLocation.trim() || "Store location TBD",
          row.headcount ? `${row.headcount} openings` : null,
          row.experience ? `Experience: ${row.experience}` : null,
          row.shift ? `Shift: ${row.shift}` : null,
          row.joiningDate ? `Joining: ${row.joiningDate}` : null,
        ].filter(Boolean);
        return `Department requirement ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      areaPincode: primary.storeLocation.trim(),
      role: primary.departmentOrRole || supermarketRoleOptions[0],
      headcount:
        totalHeadcount > 0 ? String(totalHeadcount) : primary.headcount.trim(),
      joiningDate: primary.joiningDate,
      shiftSchedule: primary.shift,
      eligibility: [
        primary.experience ? `Experience: ${primary.experience}` : null,
        primary.shift ? `Shift: ${primary.shift}` : null,
      ]
        .filter(Boolean)
        .join(" · "),
      additionalRequirements: additional
        ? `Supermarket department hiring matrix:\n${additional}`
        : "",
    });
    trackEmployerCta(
      SOURCE,
      "supermarket_department_matrix_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="smh-page">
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

      <section className="smh-hero">
        <div className="container smh-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Supermarket Staff Hiring" }]} />
            <p className="eyebrow">SUPERMARKET WORKFORCE RECRUITMENT</p>
            <h1>Stocked Shelves Need People Behind Them.</h1>
            <p className="dss-lead">
              A supermarket may carry thousands of products.
            </p>
            <p>
              But keeping the store operational depends on people handling
              replenishment, billing, customer assistance and inventory
              activities.
            </p>
            <p>
              For grocery retailers, workforce requirements vary by store,
              department and shift.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for
              supermarket personnel.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_supermarket_staff",
                    "#final-cta",
                  )
                }
              >
                Hire Supermarket Staff
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#roles"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_store_workforce_roles",
                    "#roles",
                  )
                }
              >
                Explore Store Workforce Roles
              </a>
            </div>
            <p className="dph-support-line">
              Department-level hiring | Grocery retail roles | Multi-store
              requirements
            </p>
          </div>
          <div className="smh-hero-media">
            <figure className="smh-hero-visual">
              <img
                src="/images/hiring/supermarket-staff-hiring.jpg"
                alt="Supermarket trainees seated in a store aisle during an onboarding and training session in India"
                width={960}
                height={1200}
                decoding="async"
              />
              <figcaption>
                Supermarket and grocery store floor staffing.
              </figcaption>
            </figure>
            <aside
              className="smh-hero-panel"
              aria-label="Store department hiring panel"
            >
              <p className="eyebrow">Department panel</p>
              <strong>Store · department · headcount</strong>
              <div className="smh-hero-panel-fields">
                <div className="form-field">
                  <label htmlFor="smh-hero-location">Store location</label>
                  <input
                    id="smh-hero-location"
                    value={deptPanel.storeLocation}
                    onChange={(e) =>
                      setDeptPanel((prev) => ({
                        ...prev,
                        storeLocation: e.target.value,
                      }))
                    }
                    placeholder="Store / pincode / locality"
                  />
                </div>
                <div className="form-field">
                  <label htmlFor="smh-hero-dept">Department or role</label>
                  <select
                    id="smh-hero-dept"
                    value={deptPanel.departmentOrRole}
                    onChange={(e) =>
                      setDeptPanel((prev) => ({
                        ...prev,
                        departmentOrRole: e.target.value,
                      }))
                    }
                  >
                    {supermarketRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field">
                  <label htmlFor="smh-hero-headcount">Headcount</label>
                  <input
                    id="smh-hero-headcount"
                    type="number"
                    min={1}
                    max={10000}
                    value={deptPanel.headcount}
                    onChange={(e) =>
                      setDeptPanel((prev) => ({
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
                onClick={applyDeptPanel}
              >
                Continue to enquiry
                <ArrowRight size={15} aria-hidden />
              </button>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The operating reality</p>
        <h2>Grocery Retail Runs Through Everyday Tasks.</h2>
        <p>Supermarket operations involve recurring activities.</p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Receiving</span>
            <p>Products must be received, arranged and replenished.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Customer help</span>
            <p>Customers need assistance.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Billing</span>
            <p>Billing counters require staff.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Inventory</span>
            <p>Inventory must be handled according to store procedures.</p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            When stores expand or vacancies arise, recruitment must reflect the
            work performed in each department. A generic hiring request may not
            provide enough detail.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Supermarket workforce categories</p>
          <h2>The Teams Behind Grocery Retail</h2>
          <p className="dph-section-intro">
            Employers should specify shift conditions, physical requirements and
            relevant equipment training.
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

      <section className="smh-location-band">
        <div className="container section dph-block">
          <p className="eyebrow">Department-level hiring</p>
          <h2>Different Departments Need Different People.</h2>
          <p>
            A supermarket may need additional cashiers while another department
            requires shelf replenishment personnel.
          </p>
          <p>
            Recruitment requirements should distinguish roles and operating
            schedules.
          </p>
          <p>
            GigKaro&apos;s location-specific approach helps employers define
            vacancies by store and role.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="hiring-matrix">
        <p className="eyebrow">Signature module</p>
        <h2>Supermarket Department Hiring Matrix</h2>
        <p>
          Capture store location, department or role, headcount, shift,
          experience and expected joining date. Add several department and
          location rows within one submission.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Multi-department supermarket
              hiring requirement
            </h3>
            <p>
              One row per store department and role. Totals feed the enquiry
              form for multi-store supermarket hiring.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="Supermarket department hiring matrix"
          >
            <div className="hsp-builder-head" role="row">
              <span role="columnheader">Store location</span>
              <span role="columnheader">Department or role</span>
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
                  <label className="sr-only" htmlFor={`smh-loc-${row.id}`}>
                    Store location {index + 1}
                  </label>
                  <input
                    id={`smh-loc-${row.id}`}
                    value={row.storeLocation}
                    onChange={(e) =>
                      updateRow(row.id, { storeLocation: e.target.value })
                    }
                    placeholder="Store / pincode / locality"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`smh-dept-${row.id}`}>
                    Department or role {index + 1}
                  </label>
                  <select
                    id={`smh-dept-${row.id}`}
                    value={row.departmentOrRole}
                    onChange={(e) =>
                      updateRow(row.id, {
                        departmentOrRole: e.target.value,
                      })
                    }
                  >
                    <option value="">Select department / role</option>
                    {supermarketRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`smh-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`smh-count-${row.id}`}
                    type="number"
                    min={1}
                    max={10000}
                    value={row.headcount}
                    onChange={(e) =>
                      updateRow(row.id, { headcount: e.target.value })
                    }
                    placeholder="e.g. 5"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`smh-shift-${row.id}`}>
                    Shift {index + 1}
                  </label>
                  <select
                    id={`smh-shift-${row.id}`}
                    value={row.shift}
                    onChange={(e) =>
                      updateRow(row.id, { shift: e.target.value })
                    }
                  >
                    <option value="">Select shift</option>
                    {supermarketShiftOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`smh-exp-${row.id}`}>
                    Experience {index + 1}
                  </label>
                  <input
                    id={`smh-exp-${row.id}`}
                    value={row.experience}
                    onChange={(e) =>
                      updateRow(row.id, { experience: e.target.value })
                    }
                    placeholder="e.g. grocery / POS"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`smh-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`smh-join-${row.id}`}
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
                  aria-label={`Remove department row ${index + 1}`}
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
              Add department requirement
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
          <h2>Where Supermarket Recruitment Fits</h2>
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
          <h2>From Store Details to Employer Selection</h2>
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
                "share_supermarket_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Supermarket Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Recruitment That Reflects Store-Level Operations.</h2>
        <p>
          GigKaro helps supermarket employers describe workforce needs by actual
          operating location and role.
        </p>
        <p>
          The objective is to support relevant local candidate sourcing for
          defined vacancies.
        </p>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {supermarketStaffHiringFaqs.map((item) => (
            <details key={item.question} name="smh-faq">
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
              Keep Your Store Workforce Plan as Organized as Your Operations.
            </h2>
            <p>
              Share your store locations, departments and staffing requirements.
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
            id="supermarket-staff-hiring-form"
            sourcePage={SOURCE}
            roleOptions={supermarketRoleOptions}
            submitLabel="Start Supermarket Staff Recruitment"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need supermarket staff?</strong>
          <small>Share department roles and headcount</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_supermarket_cta", "#final-cta")
          }
        >
          Hire Supermarket Staff
        </a>
      </div>
    </article>
  );
}
