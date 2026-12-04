"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ChefHat,
  ClipboardList,
  CreditCard,
  MapPinned,
  Plus,
  Sparkles,
  Trash2,
  Users,
  UtensilsCrossed,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  restaurantRoleOptions,
  restaurantShiftOptions,
  restaurantStaffHiringFaqs,
  restaurantStaffHiringPath,
  restaurantZoneOptions,
} from "@/data/restaurant-staff-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = restaurantStaffHiringPath;

type BuilderRow = {
  id: string;
  restaurantLocation: string;
  zone: string;
  role: string;
  headcount: string;
  shiftRequirements: string;
  experience: string;
  joiningDate: string;
};

const roles = [
  {
    title: "Service Staff and Stewards",
    body: "For relevant guest service responsibilities.",
    Icon: UtensilsCrossed,
  },
  {
    title: "Kitchen Assistants",
    body: "For appropriate kitchen support tasks.",
    Icon: ChefHat,
  },
  {
    title: "Food Preparation Assistants",
    body: "For relevant preparation activities.",
    Icon: ClipboardList,
  },
  {
    title: "Cleaning and Utility Staff",
    body: "For suitable cleaning and operational support.",
    Icon: Sparkles,
  },
  {
    title: "Cashiers",
    body: "For billing and payment responsibilities.",
    Icon: CreditCard,
  },
  {
    title: "Order Coordination Personnel",
    body: "For relevant order handling and service coordination.",
    Icon: Users,
  },
] as const;

const useCases = [
  {
    title: "Independent Restaurants",
    body: "Local recruitment for relevant vacancies.",
  },
  {
    title: "Restaurant Chains",
    body: "Multi-outlet workforce requirements.",
  },
  {
    title: "New Restaurant Openings",
    body: "Initial hiring plans.",
  },
  {
    title: "Replacement Recruitment",
    body: "Hiring for existing positions.",
  },
  {
    title: "Additional Service Shifts",
    body: "Recruitment for revised schedules.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Identify restaurant locations.",
    body: "Share outlets and reporting addresses.",
  },
  {
    n: "02",
    title: "Define roles.",
    body: "Separate service and kitchen requirements.",
  },
  {
    n: "03",
    title: "Confirm work conditions.",
    body: "Specify shifts, experience and compensation.",
  },
  {
    n: "04",
    title: "Explore recruitment channels.",
    body: "GigKaro assesses relevant candidate sourcing opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The restaurant verifies suitability and applicable food safety requirements.",
  },
] as const;

const relatedLinks = [
  {
    label: "QSR Staffing",
    href: "/qsr-staffing/",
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
    restaurantLocation: "",
    zone: "",
    role: "",
    headcount: "",
    shiftRequirements: "",
    experience: "",
    joiningDate: "",
  };
}

export function RestaurantStaffHiringPage() {
  const [rows, setRows] = useState<BuilderRow[]>([newRow()]);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);
  const [heroPanel, setHeroPanel] = useState<{
    restaurantLocation: string;
    role: string;
    headcount: string;
  }>({
    restaurantLocation: "",
    role: restaurantRoleOptions[0],
    headcount: "",
  });

  function updateRow(id: string, patch: Partial<BuilderRow>) {
    setRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function applyHeroPanel() {
    setDraft({
      areaPincode: heroPanel.restaurantLocation.trim(),
      role: heroPanel.role,
      headcount: heroPanel.headcount.trim(),
      additionalRequirements: heroPanel.restaurantLocation.trim()
        ? `Restaurant hero hiring panel:\nOutlet location: ${heroPanel.restaurantLocation.trim()}`
        : "Restaurant hero hiring panel",
      eligibility:
        "Restaurant staffing. Confirm FOH/BOH zone, shift, experience, food safety and compensation in the enquiry form.",
    });
    trackEmployerCta(SOURCE, "restaurant_hero_panel_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  function applyBuilder() {
    const filled = rows.filter(
      (row) =>
        row.role ||
        row.restaurantLocation.trim() ||
        row.zone ||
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
          row.role || "Restaurant role TBD",
          row.zone ? `Zone: ${row.zone}` : null,
          row.restaurantLocation.trim() || "Outlet location TBD",
          row.headcount ? `${row.headcount} openings` : null,
          row.experience ? `Experience: ${row.experience}` : null,
          row.shiftRequirements ? `Shift: ${row.shiftRequirements}` : null,
          row.joiningDate ? `Joining: ${row.joiningDate}` : null,
        ].filter(Boolean);
        return `Restaurant requirement ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      areaPincode: primary.restaurantLocation.trim(),
      role: primary.role || restaurantRoleOptions[0],
      headcount:
        totalHeadcount > 0 ? String(totalHeadcount) : primary.headcount.trim(),
      joiningDate: primary.joiningDate,
      shiftSchedule: primary.shiftRequirements,
      eligibility: [
        primary.zone ? `Zone: ${primary.zone}` : null,
        primary.experience ? `Experience: ${primary.experience}` : null,
        primary.shiftRequirements
          ? `Shift: ${primary.shiftRequirements}`
          : null,
        "Employer confirms food safety, hygiene and workplace requirements.",
      ]
        .filter(Boolean)
        .join(" · "),
      additionalRequirements: additional
        ? `Restaurant workforce split planner:\n${additional}`
        : "",
    });
    trackEmployerCta(
      SOURCE,
      "restaurant_workforce_split_planner_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="rsth-page">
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

      <section className="rsth-hero">
        <div className="container rsth-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Restaurant Staff Hiring" }]} />
            <p className="eyebrow">RESTAURANT WORKFORCE RECRUITMENT</p>
            <h1>Great Food Needs a Team Behind Every Service.</h1>
            <p className="dss-lead">
              A restaurant experience depends on more than the menu.
            </p>
            <p>
              Kitchen preparation, customer service, order coordination and
              daily operations all require people with clearly defined
              responsibilities.
            </p>
            <p>
              For restaurant businesses, hiring needs vary by outlet, service
              model and operating schedule.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps employers explore local recruitment for
              restaurant workforce requirements.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_restaurant_staff",
                    "#final-cta",
                  )
                }
              >
                Hire Restaurant Staff
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#roles"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_restaurant_roles",
                    "#roles",
                  )
                }
              >
                Explore Restaurant Roles
              </a>
            </div>
            <p className="dph-support-line">
              Outlet-level requirements | Front-of-house &amp; kitchen roles |
              Multi-outlet hiring
            </p>
          </div>
          <div className="rsth-hero-media">
            <figure className="rsth-hero-visual">
              <img
                src="/images/hiring/restaurant-staff-hiring.jpg"
                alt="Restaurant staff training session inside an Indian restaurant with front-of-house trainees and kitchen operations in the background"
                width={960}
                height={1200}
                decoding="async"
              />
              <figcaption>
                Restaurant floor and kitchen staffing for outlet operations.
              </figcaption>
            </figure>
            <aside
              className="rsth-hero-panel"
              aria-label="Compact restaurant hiring panel"
            >
              <p className="eyebrow">Hiring panel</p>
              <strong>Outlet · role · headcount</strong>
              <div className="rsth-hero-panel-fields">
                <div className="form-field">
                  <label htmlFor="rsth-hero-location">Restaurant location</label>
                  <input
                    id="rsth-hero-location"
                    value={heroPanel.restaurantLocation}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        restaurantLocation: e.target.value,
                      }))
                    }
                    placeholder="Outlet / pincode / locality"
                  />
                </div>
                <div className="form-field">
                  <label htmlFor="rsth-hero-role">Role</label>
                  <select
                    id="rsth-hero-role"
                    value={heroPanel.role}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        role: e.target.value,
                      }))
                    }
                  >
                    {restaurantRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field">
                  <label htmlFor="rsth-hero-headcount">Headcount</label>
                  <input
                    id="rsth-hero-headcount"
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
                    placeholder="e.g. 5"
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
        <p className="eyebrow">The operating challenge</p>
        <h2>Every Restaurant Shift Depends on the People Working It.</h2>
        <p>Restaurants operate through coordinated tasks.</p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Kitchen</span>
            <p>Kitchen teams prepare food.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Service</span>
            <p>Service personnel support guests.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Support</span>
            <p>
              Cleaning and support staff maintain relevant workplace conditions.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Scheduling</span>
            <p>
              When an outlet opens or positions become vacant, recruitment must
              reflect the actual work and schedule.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            A broad request for restaurant manpower may not explain the
            responsibilities or experience required.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Restaurant workforce categories</p>
          <h2>The People Behind Restaurant Operations</h2>
          <p className="dph-section-intro">
            Employers should specify food safety training, hygiene standards and
            applicable legal requirements.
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

      <section className="rsth-split-band">
        <div className="container section dph-block">
          <p className="eyebrow">Front-of-house vs back-of-house</p>
          <h2>Two Operating Environments. Different Hiring Requirements.</h2>
          <div className="rsth-split-grid">
            <article>
              <h3>Front-of-House</h3>
              <p>
                Customer interaction, order handling, service coordination and
                billing.
              </p>
            </article>
            <article>
              <h3>Back-of-House</h3>
              <p>
                Food preparation support, cleaning, kitchen assistance and
                related operations.
              </p>
            </article>
          </div>
          <p>
            The skills and work conditions for these categories differ.
            GigKaro&apos;s recruitment approach allows employers to describe
            requirements separately.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="hiring-planner">
        <p className="eyebrow">Signature module</p>
        <h2>Restaurant Workforce Split Planner</h2>
        <p>
          Capture restaurant location, front-of-house or back-of-house zone,
          roles, headcount, shift requirements, experience expectations and
          expected joining date. Add multiple outlet rows when hiring across
          locations.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Front-of-house and
              back-of-house staffing requirement
            </h3>
            <p>
              One row per outlet zone and role. Totals feed the enquiry form —
              totals feed your multi-outlet hiring enquiry.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="Restaurant workforce split planner"
          >
            <div className="hsp-builder-head" role="row">
              <span role="columnheader">Restaurant location</span>
              <span role="columnheader">Zone</span>
              <span role="columnheader">Role</span>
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
                  <label className="sr-only" htmlFor={`rsth-loc-${row.id}`}>
                    Restaurant location {index + 1}
                  </label>
                  <input
                    id={`rsth-loc-${row.id}`}
                    value={row.restaurantLocation}
                    onChange={(e) =>
                      updateRow(row.id, {
                        restaurantLocation: e.target.value,
                      })
                    }
                    placeholder="Outlet / pincode / locality"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rsth-zone-${row.id}`}>
                    Zone {index + 1}
                  </label>
                  <select
                    id={`rsth-zone-${row.id}`}
                    value={row.zone}
                    onChange={(e) =>
                      updateRow(row.id, { zone: e.target.value })
                    }
                  >
                    <option value="">Select zone</option>
                    {restaurantZoneOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rsth-role-${row.id}`}>
                    Role {index + 1}
                  </label>
                  <select
                    id={`rsth-role-${row.id}`}
                    value={row.role}
                    onChange={(e) =>
                      updateRow(row.id, { role: e.target.value })
                    }
                  >
                    <option value="">Select role</option>
                    {restaurantRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rsth-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`rsth-count-${row.id}`}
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
                  <label className="sr-only" htmlFor={`rsth-shift-${row.id}`}>
                    Shift requirements {index + 1}
                  </label>
                  <select
                    id={`rsth-shift-${row.id}`}
                    value={row.shiftRequirements}
                    onChange={(e) =>
                      updateRow(row.id, {
                        shiftRequirements: e.target.value,
                      })
                    }
                  >
                    <option value="">Select shift</option>
                    {restaurantShiftOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rsth-exp-${row.id}`}>
                    Experience expectations {index + 1}
                  </label>
                  <input
                    id={`rsth-exp-${row.id}`}
                    value={row.experience}
                    onChange={(e) =>
                      updateRow(row.id, { experience: e.target.value })
                    }
                    placeholder="e.g. hospitality / FSSAI"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rsth-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`rsth-join-${row.id}`}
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
                  aria-label={`Remove restaurant row ${index + 1}`}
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
          <h2>Where Restaurant Recruitment Fits</h2>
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
          <h2>From Restaurant Locations to Employer Evaluation</h2>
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
                "share_restaurant_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Restaurant Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>
          Local Recruitment for Restaurant Businesses Built Around People.
        </h2>
        <p>
          GigKaro helps restaurants organize workforce requirements by outlet
          and operational role.
        </p>
        <p>
          The objective is to support suitable local candidate sourcing for
          clearly defined vacancies.
        </p>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {restaurantStaffHiringFaqs.map((item) => (
            <details key={item.question} name="rsth-faq">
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
            <h2>Every Restaurant Service Needs the Right Team.</h2>
            <p>
              Tell GigKaro where your outlets operate and which positions you
              need to fill.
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
            id="restaurant-staff-hiring-form"
            sourcePage={SOURCE}
            roleOptions={restaurantRoleOptions}
            submitLabel="Start Restaurant Staff Recruitment"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need restaurant staff?</strong>
          <small>Share FOH / kitchen roles and headcount</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_restaurant_cta", "#final-cta")
          }
        >
          Hire Restaurant Staff
        </a>
      </div>
    </article>
  );
}
