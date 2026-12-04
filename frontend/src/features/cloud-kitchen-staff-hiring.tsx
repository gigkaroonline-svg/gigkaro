"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ChefHat,
  ClipboardList,
  MapPinned,
  Package,
  Plus,
  Sparkles,
  Trash2,
  Truck,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  cloudKitchenFoodSafetyOptions,
  cloudKitchenRoleOptions,
  cloudKitchenShiftOptions,
  cloudKitchenStaffHiringFaqs,
  cloudKitchenStaffHiringPath,
} from "@/data/cloud-kitchen-staff-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = cloudKitchenStaffHiringPath;

type BuilderRow = {
  id: string;
  kitchenLocation: string;
  role: string;
  headcount: string;
  shiftSchedule: string;
  experience: string;
  foodSafety: string;
  joiningDate: string;
};

const roles = [
  {
    title: "Kitchen Assistants",
    body: "For relevant food preparation support.",
    Icon: ChefHat,
  },
  {
    title: "Food Preparation Personnel",
    body: "For appropriate preparation responsibilities.",
    Icon: ClipboardList,
  },
  {
    title: "Packing Associates",
    body: "For suitable food packing activities.",
    Icon: Package,
  },
  {
    title: "Cleaning and Utility Staff",
    body: "For kitchen cleaning and support requirements.",
    Icon: Sparkles,
  },
  {
    title: "Order Coordination Personnel",
    body: "For relevant order processing support.",
    Icon: Users,
  },
  {
    title: "Dispatch Support Staff",
    body: "For appropriate handoff and coordination activities.",
    Icon: Truck,
  },
] as const;

const useCases = [
  {
    title: "New Cloud Kitchen Launches",
    body: "Initial workforce requirements.",
  },
  {
    title: "Multi-Kitchen Networks",
    body: "Separate hiring needs across facilities.",
  },
  {
    title: "Virtual Restaurant Brands",
    body: "Relevant kitchen support recruitment.",
  },
  {
    title: "Replacement Vacancies",
    body: "Hiring for existing positions.",
  },
  {
    title: "Operating Schedule Changes",
    body: "Additional workforce requirements.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Share kitchen locations.",
    body: "Identify facilities and reporting addresses.",
  },
  {
    n: "02",
    title: "Define workforce roles.",
    body: "Specify preparation, packing and support responsibilities.",
  },
  {
    n: "03",
    title: "Confirm conditions.",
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
    body: "The operator verifies suitability and applicable food safety requirements.",
  },
] as const;

const relatedLinks = [
  {
    label: "QSR Staffing",
    href: "/qsr-staffing/",
  },
  {
    label: "Restaurant Staff Hiring",
    href: "/restaurant-staff-hiring/",
  },
  {
    label: "Grocery Delivery Hiring",
    href: "/grocery-delivery-hiring/",
  },
  {
    label: "Retail Store Staff Hiring",
    href: "/retail-store-staff-hiring/",
  },
] as const;

const workflowSteps = ["Preparation", "Packing", "Handoff"] as const;

function newRow(): BuilderRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    kitchenLocation: "",
    role: "",
    headcount: "",
    shiftSchedule: "",
    experience: "",
    foodSafety: "",
    joiningDate: "",
  };
}

export function CloudKitchenStaffHiringPage() {
  const [rows, setRows] = useState<BuilderRow[]>([newRow()]);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);
  const [heroPanel, setHeroPanel] = useState<{
    kitchenLocation: string;
    role: string;
    headcount: string;
  }>({
    kitchenLocation: "",
    role: cloudKitchenRoleOptions[0],
    headcount: "",
  });

  function updateRow(id: string, patch: Partial<BuilderRow>) {
    setRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function applyHeroPanel() {
    setDraft({
      areaPincode: heroPanel.kitchenLocation.trim(),
      role: heroPanel.role,
      headcount: heroPanel.headcount.trim(),
      additionalRequirements: heroPanel.kitchenLocation.trim()
        ? `Cloud kitchen hero hiring panel:\nKitchen location: ${heroPanel.kitchenLocation.trim()}`
        : "Cloud kitchen hero hiring panel",
      eligibility:
        "Cloud kitchen staffing. Confirm shift, experience, food safety and compensation in the enquiry form.",
    });
    trackEmployerCta(
      SOURCE,
      "cloud_kitchen_hero_panel_continue",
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
        row.role ||
        row.kitchenLocation.trim() ||
        row.headcount.trim() ||
        row.foodSafety,
    );
    const primary = filled[0] || rows[0];
    const totalHeadcount = filled.reduce((sum, row) => {
      const n = Number(row.headcount);
      return sum + (Number.isFinite(n) ? n : 0);
    }, 0);

    const additional = filled
      .map((row, index) => {
        const parts = [
          row.role || "Kitchen role TBD",
          row.kitchenLocation.trim() || "Kitchen location TBD",
          row.headcount ? `${row.headcount} openings` : null,
          row.experience ? `Experience: ${row.experience}` : null,
          row.shiftSchedule ? `Shift: ${row.shiftSchedule}` : null,
          row.foodSafety ? `Food safety: ${row.foodSafety}` : null,
          row.joiningDate ? `Joining: ${row.joiningDate}` : null,
        ].filter(Boolean);
        return `Kitchen requirement ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      areaPincode: primary.kitchenLocation.trim(),
      role: primary.role || cloudKitchenRoleOptions[0],
      headcount:
        totalHeadcount > 0 ? String(totalHeadcount) : primary.headcount.trim(),
      joiningDate: primary.joiningDate,
      shiftSchedule: primary.shiftSchedule,
      eligibility: [
        primary.experience ? `Experience: ${primary.experience}` : null,
        primary.shiftSchedule ? `Shift: ${primary.shiftSchedule}` : null,
        primary.foodSafety
          ? `Food safety: ${primary.foodSafety}`
          : "Employer confirms food safety and hygiene requirements.",
      ]
        .filter(Boolean)
        .join(" · "),
      additionalRequirements: additional
        ? `Cloud kitchen staffing planner:\n${additional}`
        : "",
    });
    trackEmployerCta(
      SOURCE,
      "cloud_kitchen_staffing_planner_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="cksh-page">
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

      <section className="cksh-hero">
        <div className="container cksh-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Cloud Kitchen Staff Hiring" }]} />
            <p className="eyebrow">CLOUD KITCHEN WORKFORCE</p>
            <h1>Your Kitchen Has No Dining Room. It Still Needs the Right Team.</h1>
            <p className="dss-lead">
              Cloud kitchens are designed around food preparation and delivery
              operations.
            </p>
            <p>
              There may be no customer-facing dining area, but the business still
              depends on people preparing orders, packing food and coordinating
              dispatch.
            </p>
            <p>
              For cloud kitchen operators, recruitment requirements are tied to
              the kitchen location, operating schedule and responsibilities of
              each role.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for cloud
              kitchen workforce requirements.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_cloud_kitchen_staff",
                    "#final-cta",
                  )
                }
              >
                Hire Cloud Kitchen Staff
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#roles"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_kitchen_workforce_roles",
                    "#roles",
                  )
                }
              >
                Explore Kitchen Workforce Roles
              </a>
            </div>
            <ol className="cksh-workflow" aria-label="Cloud kitchen workflow">
              {workflowSteps.map((step, index) => (
                <li key={step}>
                  <span>{step}</span>
                  {index < workflowSteps.length - 1 ? (
                    <ArrowRight size={14} aria-hidden />
                  ) : null}
                </li>
              ))}
            </ol>
            <p className="dph-support-line">
              Kitchen-level hiring | Preparation, packing &amp; dispatch |
              Multi-facility requirements
            </p>
          </div>
          <div className="cksh-hero-media">
            <figure className="cksh-hero-visual">
              <img
                src="/images/hiring/cloud-kitchen-staff-hiring.jpg"
                alt="Cloud kitchen staff training session inside an Indian delivery kitchen with cooking, packing and dispatch stations"
                width={960}
                height={1200}
                decoding="async"
              />
              <figcaption>
                Cloud kitchen staffing for prep, packaging and dispatch roles.
              </figcaption>
            </figure>
            <aside
              className="cksh-hero-panel"
              aria-label="Compact cloud kitchen hiring panel"
            >
              <p className="eyebrow">Hiring panel</p>
              <strong>Kitchen · role · headcount</strong>
              <div className="cksh-hero-panel-fields">
                <div className="form-field">
                  <label htmlFor="cksh-hero-location">Kitchen location</label>
                  <input
                    id="cksh-hero-location"
                    value={heroPanel.kitchenLocation}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        kitchenLocation: e.target.value,
                      }))
                    }
                    placeholder="Kitchen / pincode / locality"
                  />
                </div>
                <div className="form-field">
                  <label htmlFor="cksh-hero-role">Role</label>
                  <select
                    id="cksh-hero-role"
                    value={heroPanel.role}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        role: e.target.value,
                      }))
                    }
                  >
                    {cloudKitchenRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field">
                  <label htmlFor="cksh-hero-headcount">Headcount</label>
                  <input
                    id="cksh-hero-headcount"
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
                    placeholder="e.g. 6"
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

      <section className="container section dph-block">
        <p className="eyebrow">The cloud kitchen challenge</p>
        <h2>Delivery-First Kitchens Still Run on Human Coordination.</h2>
        <p>
          Cloud kitchens may serve one or several food brands from the same
          facility. Workforce requirements depend on tasks, hours and kitchen
          setup.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Launch teams</span>
            <p>A new kitchen may need an initial support team.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Replacements</span>
            <p>An existing facility may require replacement staff.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">New shifts</span>
            <p>
              Another operation may need additional personnel for new shifts.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Role briefs</span>
            <p>
              Recruitment should begin with the actual kitchen and role
              requirements.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Define kitchen setup, operating hours and role responsibilities
            before sourcing candidates.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Cloud kitchen workforce categories</p>
          <h2>The People Behind Delivery-First Food Operations</h2>
          <p className="dph-section-intro">
            Employers must define hygiene, food safety and workplace training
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

      <section className="cksh-location-band">
        <div className="container section dph-block">
          <p className="eyebrow">Kitchen-level workforce planning</p>
          <h2>Every Kitchen Location Has Its Own Staffing Needs.</h2>
          <p>
            A cloud kitchen business may operate several facilities across a
            city.
          </p>
          <p>
            Each kitchen may have different operating hours, food preparation
            requirements and headcount.
          </p>
          <p>
            GigKaro&apos;s pincode-level recruitment approach helps employers
            describe vacancies by facility.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="hiring-planner">
        <p className="eyebrow">Signature module</p>
        <h2>Cloud Kitchen Staffing Planner</h2>
        <p>
          Capture kitchen location, role category, headcount, shift schedule,
          relevant experience, food safety requirements and expected joining
          date. Add multiple kitchen rows when hiring across facilities.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Multi-kitchen workforce
              requirement
            </h3>
            <p>
              One row per kitchen facility and role. Totals feed the enquiry form.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="Cloud kitchen staffing planner"
          >
            <div className="hsp-builder-head" role="row">
              <span role="columnheader">Kitchen location</span>
              <span role="columnheader">Role category</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Shift schedule</span>
              <span role="columnheader">Experience</span>
              <span role="columnheader">Food safety</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="hsp-builder-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`cksh-loc-${row.id}`}>
                    Kitchen location {index + 1}
                  </label>
                  <input
                    id={`cksh-loc-${row.id}`}
                    value={row.kitchenLocation}
                    onChange={(e) =>
                      updateRow(row.id, { kitchenLocation: e.target.value })
                    }
                    placeholder="Kitchen / pincode / locality"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`cksh-role-${row.id}`}>
                    Role category {index + 1}
                  </label>
                  <select
                    id={`cksh-role-${row.id}`}
                    value={row.role}
                    onChange={(e) =>
                      updateRow(row.id, { role: e.target.value })
                    }
                  >
                    <option value="">Select role</option>
                    {cloudKitchenRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`cksh-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`cksh-count-${row.id}`}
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
                  <label className="sr-only" htmlFor={`cksh-shift-${row.id}`}>
                    Shift schedule {index + 1}
                  </label>
                  <select
                    id={`cksh-shift-${row.id}`}
                    value={row.shiftSchedule}
                    onChange={(e) =>
                      updateRow(row.id, { shiftSchedule: e.target.value })
                    }
                  >
                    <option value="">Select shift</option>
                    {cloudKitchenShiftOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`cksh-exp-${row.id}`}>
                    Relevant experience {index + 1}
                  </label>
                  <input
                    id={`cksh-exp-${row.id}`}
                    value={row.experience}
                    onChange={(e) =>
                      updateRow(row.id, { experience: e.target.value })
                    }
                    placeholder="e.g. commercial kitchen"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`cksh-fs-${row.id}`}>
                    Food safety requirements {index + 1}
                  </label>
                  <select
                    id={`cksh-fs-${row.id}`}
                    value={row.foodSafety}
                    onChange={(e) =>
                      updateRow(row.id, { foodSafety: e.target.value })
                    }
                  >
                    <option value="">Select requirement</option>
                    {cloudKitchenFoodSafetyOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`cksh-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`cksh-join-${row.id}`}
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
                  aria-label={`Remove kitchen row ${index + 1}`}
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
              Add kitchen requirement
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
          <h2>Where Cloud Kitchen Recruitment Fits</h2>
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
          <h2>From Kitchen Locations to Employer Selection</h2>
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
                "share_cloud_kitchen_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Cloud Kitchen Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Local Recruitment for Delivery-First Kitchen Operations.</h2>
        <p>
          GigKaro helps cloud kitchen businesses organize workforce requirements
          around actual kitchen facilities and roles.
        </p>
        <p>
          The objective is to support relevant local candidate sourcing for
          clearly defined vacancies.
        </p>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {cloudKitchenStaffHiringFaqs.map((item) => (
            <details key={item.question} name="cksh-faq">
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
            <h2>Every Order Starts With the People Working in Your Kitchen.</h2>
            <p>
              Share your kitchen locations and workforce requirements.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for eligibility, food
              safety, training and onboarding decisions unless otherwise agreed.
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
            id="cloud-kitchen-staff-hiring-form"
            sourcePage={SOURCE}
            roleOptions={cloudKitchenRoleOptions}
            submitLabel="Start Cloud Kitchen Staff Recruitment"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need cloud kitchen staff?</strong>
          <small>Share kitchen roles and headcount</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_cloud_kitchen_cta", "#final-cta")
          }
        >
          Hire Cloud Kitchen Staff
        </a>
      </div>
    </article>
  );
}
