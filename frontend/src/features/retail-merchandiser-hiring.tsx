"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  Eye,
  LayoutGrid,
  MapPinned,
  Package,
  Plus,
  Store,
  Trash2,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  retailMerchandiserCategoryOptions,
  retailMerchandiserHiringFaqs,
  retailMerchandiserHiringPath,
  retailMerchandiserRoleOptions,
  retailMerchandiserScheduleOptions,
  retailMerchandiserTravelOptions,
} from "@/data/retail-merchandiser-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = retailMerchandiserHiringPath;

type BuilderRow = {
  id: string;
  cityArea: string;
  storeCluster: string;
  role: string;
  productCategory: string;
  headcount: string;
  travel: string;
  schedule: string;
  joiningDate: string;
};

const roles = [
  {
    title: "Retail Merchandisers",
    body: "For relevant in-store merchandising responsibilities.",
    Icon: Package,
  },
  {
    title: "Shelf Arrangement Personnel",
    body: "For suitable shelf organization tasks.",
    Icon: LayoutGrid,
  },
  {
    title: "Display Support Staff",
    body: "For relevant product display activities.",
    Icon: Store,
  },
  {
    title: "Stock Observation Assistants",
    body: "For appropriate stock visibility and reporting support.",
    Icon: Eye,
  },
  {
    title: "Multi-Store Field Merchandisers",
    body: "For roles involving several assigned outlets.",
    Icon: MapPinned,
  },
  {
    title: "Merchandising Support Personnel",
    body: "For relevant operational assistance.",
    Icon: ClipboardList,
  },
] as const;

const useCases = [
  {
    title: "FMCG Brands",
    body: "Relevant merchandising workforce requirements.",
  },
  {
    title: "Consumer Goods Companies",
    body: "Store-level retail execution hiring.",
  },
  {
    title: "Retail Distributors",
    body: "Recruitment for appropriate merchandising roles.",
  },
  {
    title: "Merchandising Agencies",
    body: "Personnel requirements across client locations.",
  },
  {
    title: "Regional Market Expansion",
    body: "Additional store coverage requirements.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define merchandising responsibilities.",
    body: "Specify the in-store work.",
  },
  {
    n: "02",
    title: "Share store coverage.",
    body: "Identify locations or store clusters.",
  },
  {
    n: "03",
    title: "Confirm role conditions.",
    body: "Clarify experience, travel and reporting expectations.",
  },
  {
    n: "04",
    title: "Explore candidate channels.",
    body: "GigKaro assesses relevant recruitment opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The business verifies suitability and provides necessary product training.",
  },
] as const;

const relatedLinks = [
  {
    label: "Store Promoter Hiring",
    href: "/store-promoter-hiring/",
  },
  {
    label: "Retail Store Staff Hiring",
    href: "/retail-store-staff-hiring/",
  },
  {
    label: "Supermarket Staff Hiring",
    href: "/supermarket-staff-hiring/",
  },
  {
    label: "Field Sales Executive Hiring",
    href: "/field-sales-executive-hiring/",
  },
] as const;

function newRow(): BuilderRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    cityArea: "",
    storeCluster: "",
    role: "",
    productCategory: "",
    headcount: "",
    travel: "",
    schedule: "",
    joiningDate: "",
  };
}

export function RetailMerchandiserHiringPage() {
  const [rows, setRows] = useState<BuilderRow[]>([newRow()]);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);
  const [heroPanel, setHeroPanel] = useState<{
    storeCluster: string;
    role: string;
    headcount: string;
  }>({
    storeCluster: "",
    role: retailMerchandiserRoleOptions[0],
    headcount: "",
  });

  function updateRow(id: string, patch: Partial<BuilderRow>) {
    setRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function applyHeroPanel() {
    setDraft({
      areaPincode: heroPanel.storeCluster.trim(),
      role: heroPanel.role || retailMerchandiserRoleOptions[0],
      headcount: heroPanel.headcount.trim(),
      additionalRequirements: [
        "Retail merchandising coverage panel:",
        heroPanel.storeCluster.trim()
          ? `Store / cluster: ${heroPanel.storeCluster.trim()}`
          : null,
        heroPanel.role ? `Role: ${heroPanel.role}` : null,
        heroPanel.headcount.trim()
          ? `Headcount: ${heroPanel.headcount.trim()}`
          : null,
      ]
        .filter(Boolean)
        .join("\n"),
      eligibility:
        "Retail merchandiser staffing. Confirm product handling, reporting and travel expectations in the enquiry form.",
    });
    trackEmployerCta(
      SOURCE,
      "retail_merchandiser_hero_panel_continue",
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
        row.productCategory ||
        row.cityArea.trim() ||
        row.storeCluster.trim() ||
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
          row.role || "Merchandising role TBD",
          row.productCategory
            ? `Category: ${row.productCategory}`
            : null,
          row.cityArea.trim() || "City / area TBD",
          row.storeCluster.trim()
            ? `Store / cluster: ${row.storeCluster.trim()}`
            : null,
          row.headcount ? `${row.headcount} openings` : null,
          row.travel ? `Travel: ${row.travel}` : null,
          row.schedule ? `Schedule: ${row.schedule}` : null,
          row.joiningDate ? `Joining: ${row.joiningDate}` : null,
        ].filter(Boolean);
        return `Merchandising coverage ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      areaPincode:
        primary.storeCluster.trim() || primary.cityArea.trim(),
      city: primary.cityArea.trim(),
      role: primary.role || retailMerchandiserRoleOptions[0],
      headcount:
        totalHeadcount > 0 ? String(totalHeadcount) : primary.headcount.trim(),
      joiningDate: primary.joiningDate,
      shiftSchedule: primary.schedule,
      eligibility: [
        primary.productCategory
          ? `Product category: ${primary.productCategory}`
          : null,
        primary.travel ? `Travel: ${primary.travel}` : null,
        "Employer confirms product handling, reporting and field travel expectations.",
      ]
        .filter(Boolean)
        .join(" · "),
      additionalRequirements: additional
        ? `Retail merchandising coverage builder:\n${additional}`
        : "",
    });
    trackEmployerCta(
      SOURCE,
      "retail_merchandising_coverage_builder_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="rmh-page">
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

      <section className="rmh-hero">
        <div className="container rmh-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Retail Merchandiser Hiring" }]} />
            <p className="eyebrow">RETAIL MERCHANDISING WORKFORCE</p>
            <h1>
              Your Products Need More Than Distribution. They Need Execution on
              the Shelf.
            </h1>
            <p className="dss-lead">
              Getting products into retail stores is one part of distribution.
            </p>
            <p>
              Maintaining the intended in-store presentation requires people
              handling relevant merchandising tasks.
            </p>
            <p>
              For consumer brands operating across multiple retail locations,
              recruitment should reflect store coverage, product categories and
              field responsibilities.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for retail
              merchandising personnel.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_retail_merchandisers",
                    "#final-cta",
                  )
                }
              >
                Hire Retail Merchandisers
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#roles"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_merchandising_roles",
                    "#roles",
                  )
                }
              >
                Explore Merchandising Roles
              </a>
            </div>
            <p className="dph-support-line">
              Store coverage planning | Shelf execution roles | Multi-outlet
              merchandiser hiring
            </p>
          </div>
          <div className="rmh-hero-media">
            <figure className="rmh-hero-visual">
              <img
                src="/images/hiring/retail-merchandiser-hiring.jpg"
                alt="Indian retail merchandiser arranging grocery products on supermarket shelves with field tools"
                width={960}
                height={1200}
                decoding="async"
              />
              <figcaption>
                Supermarket merchandising work across Indian retail floors.
              </figcaption>
            </figure>
            <aside
              className="rmh-hero-panel"
              aria-label="Store coverage planner"
            >
              <p className="eyebrow">Store coverage planner</p>
              <strong>Cluster · role · headcount</strong>
              <div className="rmh-hero-panel-fields">
                <div className="form-field">
                  <label htmlFor="rmh-hero-store">
                    Store or store cluster
                  </label>
                  <input
                    id="rmh-hero-store"
                    value={heroPanel.storeCluster}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        storeCluster: e.target.value,
                      }))
                    }
                    placeholder="Outlet / mall / cluster / pincode"
                  />
                </div>
                <div className="form-field">
                  <label htmlFor="rmh-hero-role">Merchandising role</label>
                  <select
                    id="rmh-hero-role"
                    value={heroPanel.role}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        role: e.target.value,
                      }))
                    }
                  >
                    {retailMerchandiserRoleOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field">
                  <label htmlFor="rmh-hero-headcount">Headcount</label>
                  <input
                    id="rmh-hero-headcount"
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
                    placeholder="e.g. 4"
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
        <p className="eyebrow">The retail execution challenge</p>
        <h2>Products Reach Stores. Merchandising Happens Inside Them.</h2>
        <p>
          Retail merchandising can involve shelf arrangement, product display
          support, stock observation and other relevant in-store tasks.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Shelf execution</span>
            <p>
              Different brands may require different in-store merchandising
              activities.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Store coverage</span>
            <p>
              A merchandising requirement should identify the stores involved
              and the work to be performed.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Reporting</span>
            <p>
              Employers should define reporting arrangements for field
              personnel.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Visit model</span>
            <p>
              Clarify whether personnel will visit one or several locations.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Recruitment should begin with the actual store coverage and
            merchandising responsibilities, not a generic field headcount.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Merchandising workforce categories</p>
          <h2>Recruitment for Different Retail Execution Requirements</h2>
          <p className="dph-section-intro">
            Employers should define product handling, reporting and travel
            expectations.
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
        <p className="eyebrow">Store coverage planning</p>
        <h2>One Merchandising Role May Cover Several Retail Locations.</h2>
        <p>A consumer brand may need personnel across multiple stores.</p>
        <p>Some positions may be assigned to a single outlet.</p>
        <p>Others may require visiting several locations.</p>
        <p>
          GigKaro&apos;s hyperlocal approach helps employers define recruitment
          requirements by store cluster and operating area.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Retail Merchandising Coverage
              Builder
            </h3>
            <p>
              Capture city or operating area, store or store cluster,
              merchandising role, product category, headcount, travel
              requirements, work schedule and expected joining date. Add
              multiple coverage rows within one employer enquiry.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="Retail merchandising coverage builder"
          >
            <div className="hsp-builder-head" role="row">
              <span role="columnheader">City / area</span>
              <span role="columnheader">Store / cluster</span>
              <span role="columnheader">Role</span>
              <span role="columnheader">Product category</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Travel</span>
              <span role="columnheader">Schedule</span>
              <span role="columnheader">Joining</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="hsp-builder-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rmh-city-${row.id}`}>
                    City or operating area {index + 1}
                  </label>
                  <input
                    id={`rmh-city-${row.id}`}
                    value={row.cityArea}
                    onChange={(e) =>
                      updateRow(row.id, { cityArea: e.target.value })
                    }
                    placeholder="City / region"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rmh-store-${row.id}`}>
                    Store or store cluster {index + 1}
                  </label>
                  <input
                    id={`rmh-store-${row.id}`}
                    value={row.storeCluster}
                    onChange={(e) =>
                      updateRow(row.id, { storeCluster: e.target.value })
                    }
                    placeholder="Outlet / mall / cluster"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rmh-role-${row.id}`}>
                    Merchandising role {index + 1}
                  </label>
                  <select
                    id={`rmh-role-${row.id}`}
                    value={row.role}
                    onChange={(e) =>
                      updateRow(row.id, { role: e.target.value })
                    }
                  >
                    <option value="">Select role</option>
                    {retailMerchandiserRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rmh-cat-${row.id}`}>
                    Product category {index + 1}
                  </label>
                  <select
                    id={`rmh-cat-${row.id}`}
                    value={row.productCategory}
                    onChange={(e) =>
                      updateRow(row.id, { productCategory: e.target.value })
                    }
                  >
                    <option value="">Select category</option>
                    {retailMerchandiserCategoryOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rmh-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`rmh-count-${row.id}`}
                    type="number"
                    min={1}
                    max={10000}
                    value={row.headcount}
                    onChange={(e) =>
                      updateRow(row.id, { headcount: e.target.value })
                    }
                    placeholder="e.g. 3"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rmh-travel-${row.id}`}>
                    Travel requirements {index + 1}
                  </label>
                  <select
                    id={`rmh-travel-${row.id}`}
                    value={row.travel}
                    onChange={(e) =>
                      updateRow(row.id, { travel: e.target.value })
                    }
                  >
                    <option value="">Select travel</option>
                    {retailMerchandiserTravelOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rmh-sched-${row.id}`}>
                    Work schedule {index + 1}
                  </label>
                  <select
                    id={`rmh-sched-${row.id}`}
                    value={row.schedule}
                    onChange={(e) =>
                      updateRow(row.id, { schedule: e.target.value })
                    }
                  >
                    <option value="">Select schedule</option>
                    {retailMerchandiserScheduleOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`rmh-join-${row.id}`}>
                    Expected joining date {index + 1}
                  </label>
                  <input
                    id={`rmh-join-${row.id}`}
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
                  aria-label={`Remove coverage row ${index + 1}`}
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
              Add store coverage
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
          <h2>Where Retail Merchandiser Recruitment Fits</h2>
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
          <h2>From Store Coverage to Employer Evaluation</h2>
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
                "share_merchandiser_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Merchandiser Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Local Recruitment for Store-Level Retail Execution.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro helps employers describe merchandising requirements around
            actual store locations and field responsibilities.
          </li>
          <li>
            The objective is to support relevant local candidate sourcing for
            defined positions.
          </li>
          <li>
            GigKaro does not manage merchandising campaigns or guarantee retail
            sales outcomes.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {retailMerchandiserHiringFaqs.map((item) => (
            <details key={item.question} name="rmh-faq">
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
            <h2>Your Retail Presence Needs People Behind the Execution.</h2>
            <p>
              Share your store coverage and merchandising workforce
              requirements.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for product training,
              reporting standards and onboarding decisions unless otherwise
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
            id="retail-merchandiser-hiring-form"
            sourcePage={SOURCE}
            roleOptions={retailMerchandiserRoleOptions}
            submitLabel="Start Retail Merchandiser Recruitment"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need retail merchandisers?</strong>
          <small>Share store coverage and headcount</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(
              SOURCE,
              "sticky_retail_merchandiser_cta",
              "#final-cta",
            )
          }
        >
          Hire Merchandisers
        </a>
      </div>
    </article>
  );
}
