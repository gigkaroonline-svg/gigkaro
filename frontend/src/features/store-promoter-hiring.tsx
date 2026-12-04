"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  Handshake,
  MapPinned,
  Megaphone,
  MonitorSmartphone,
  Package,
  Plus,
  ShoppingBag,
  Trash2,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  storePromoterCategoryOptions,
  storePromoterDurationOptions,
  storePromoterHiringFaqs,
  storePromoterHiringPath,
  storePromoterRoleOptions,
  storePromoterShiftOptions,
} from "@/data/store-promoter-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = storePromoterHiringPath;

type BuilderRow = {
  id: string;
  productCategory: string;
  campaignLocation: string;
  storeArea: string;
  role: string;
  headcount: string;
  duration: string;
  shiftRequirements: string;
  startDate: string;
};

const roles = [
  {
    title: "Product Demonstrators",
    body: "For relevant product demonstrations.",
    Icon: Package,
  },
  {
    title: "Retail Brand Promoters",
    body: "For appropriate customer engagement activities.",
    Icon: Megaphone,
  },
  {
    title: "Consumer Electronics Promoters",
    body: "For suitable product explanation roles.",
    Icon: MonitorSmartphone,
  },
  {
    title: "FMCG In-Store Promoters",
    body: "For relevant retail brand engagement requirements.",
    Icon: ShoppingBag,
  },
  {
    title: "Campaign Support Personnel",
    body: "For appropriate promotional activity support.",
    Icon: ClipboardList,
  },
  {
    title: "Retail Activation Assistants",
    body: "For relevant on-ground coordination responsibilities.",
    Icon: Handshake,
  },
] as const;

const useCases = [
  {
    title: "Product Launches",
    body: "Promoter requirements for new retail campaigns.",
  },
  {
    title: "Multi-Store Promotions",
    body: "Location-specific recruitment.",
  },
  {
    title: "Consumer Electronics Retail",
    body: "Relevant product demonstration roles.",
  },
  {
    title: "FMCG Activations",
    body: "In-store brand engagement personnel.",
  },
  {
    title: "Regional Marketing Campaigns",
    body: "Recruitment requirements across markets.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the campaign.",
    body: "Share product category and responsibilities.",
  },
  {
    n: "02",
    title: "Identify stores and locations.",
    body: "Specify operating areas.",
  },
  {
    n: "03",
    title: "Confirm promoter requirements.",
    body: "Clarify headcount, communication skills and duration.",
  },
  {
    n: "04",
    title: "Explore candidate channels.",
    body: "GigKaro assesses relevant recruitment opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer selection.",
    body: "The brand or agency verifies suitability and provides necessary product training.",
  },
] as const;

const relatedLinks = [
  {
    label: "Retail Merchandiser Hiring",
    href: "/retail-merchandiser-hiring/",
  },
  {
    label: "Retail Store Staff Hiring",
    href: "/retail-store-staff-hiring/",
  },
  {
    label: "Field Sales Executive Hiring",
    href: "/field-sales-executive-hiring/",
  },
  {
    label: "Supermarket Staff Hiring",
    href: "/supermarket-staff-hiring/",
  },
] as const;

function newRow(): BuilderRow {
  return {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    productCategory: "",
    campaignLocation: "",
    storeArea: "",
    role: "",
    headcount: "",
    duration: "",
    shiftRequirements: "",
    startDate: "",
  };
}

export function StorePromoterHiringPage() {
  const [rows, setRows] = useState<BuilderRow[]>([newRow()]);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);
  const [heroPanel, setHeroPanel] = useState<{
    productCategory: string;
    storeArea: string;
    headcount: string;
  }>({
    productCategory: storePromoterCategoryOptions[0],
    storeArea: "",
    headcount: "",
  });

  function updateRow(id: string, patch: Partial<BuilderRow>) {
    setRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function applyHeroPanel() {
    setDraft({
      areaPincode: heroPanel.storeArea.trim(),
      role: storePromoterRoleOptions[0],
      headcount: heroPanel.headcount.trim(),
      additionalRequirements: [
        "Store promoter campaign requirement panel:",
        heroPanel.productCategory
          ? `Brand / product category: ${heroPanel.productCategory}`
          : null,
        heroPanel.storeArea.trim()
          ? `Store / operating area: ${heroPanel.storeArea.trim()}`
          : null,
      ]
        .filter(Boolean)
        .join("\n"),
      eligibility:
        "In-store brand promoter staffing. Confirm product training, communication skills, conduct and campaign duration in the enquiry form.",
    });
    trackEmployerCta(SOURCE, "store_promoter_hero_panel_continue", "#final-cta");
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
        row.campaignLocation.trim() ||
        row.storeArea.trim() ||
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
          row.role || "Promoter role TBD",
          row.productCategory
            ? `Category: ${row.productCategory}`
            : null,
          row.campaignLocation.trim() || "Campaign location TBD",
          row.storeArea.trim()
            ? `Store / area: ${row.storeArea.trim()}`
            : null,
          row.headcount ? `${row.headcount} openings` : null,
          row.duration ? `Duration: ${row.duration}` : null,
          row.shiftRequirements ? `Shift: ${row.shiftRequirements}` : null,
          row.startDate ? `Start: ${row.startDate}` : null,
        ].filter(Boolean);
        return `Store promoter requirement ${index + 1}: ${parts.join(" · ")}`;
      })
      .join("\n");

    setDraft({
      areaPincode:
        primary.storeArea.trim() || primary.campaignLocation.trim(),
      role: primary.role || storePromoterRoleOptions[0],
      headcount:
        totalHeadcount > 0 ? String(totalHeadcount) : primary.headcount.trim(),
      joiningDate: primary.startDate,
      shiftSchedule: primary.shiftRequirements,
      eligibility: [
        primary.productCategory
          ? `Product category: ${primary.productCategory}`
          : null,
        primary.duration ? `Campaign duration: ${primary.duration}` : null,
        "Employer confirms product training, communication skills and in-store conduct expectations.",
      ]
        .filter(Boolean)
        .join(" · "),
      additionalRequirements: additional
        ? `Store promoter campaign builder:\n${additional}`
        : "",
    });
    trackEmployerCta(
      SOURCE,
      "store_promoter_campaign_builder_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="sph-page">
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

      <section className="sph-hero">
        <div className="container sph-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Store Promoter Hiring" }]} />
            <p className="eyebrow">IN-STORE BRAND PROMOTER RECRUITMENT</p>
            <h1>
              Your Product Is on the Shelf. Who Is Explaining It to the
              Customer?
            </h1>
            <p className="dss-lead">
              A product can be displayed prominently inside a retail store.
            </p>
            <p>
              But customer understanding may depend on someone who can explain
              its features, demonstrate its use and answer relevant questions.
            </p>
            <p>
              For brands operating across multiple retail locations, promoter
              recruitment must reflect the product category, store location and
              campaign requirements.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for in-store
              promoters and relevant brand activation personnel.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_store_promoters",
                    "#final-cta",
                  )
                }
              >
                Hire Store Promoters
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#roles"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_promoter_roles",
                    "#roles",
                  )
                }
              >
                Explore Promoter Roles
              </a>
            </div>
            <p className="dph-support-line">
              Store-level campaigns | Product demonstration roles |
              Multi-location promoter hiring
            </p>
          </div>
          <div className="sph-hero-media">
            <figure className="sph-hero-visual">
              <img
                src="/images/hiring/store-promoter-hiring.jpg"
                alt="Indian in-store promoter demonstrating a consumer product to a customer inside a retail store aisle"
                width={960}
                height={1200}
                decoding="async"
              />
              <figcaption>
                In-store product demonstration across Indian retail floors.
              </figcaption>
            </figure>
            <aside
              className="sph-hero-panel"
              aria-label="Campaign requirement panel"
            >
              <p className="eyebrow">Campaign requirement</p>
              <strong>Category · store · headcount</strong>
              <div className="sph-hero-panel-fields">
                <div className="form-field">
                  <label htmlFor="sph-hero-category">
                    Brand or product category
                  </label>
                  <select
                    id="sph-hero-category"
                    value={heroPanel.productCategory}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        productCategory: e.target.value,
                      }))
                    }
                  >
                    {storePromoterCategoryOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field">
                  <label htmlFor="sph-hero-store">
                    Retail store or operating area
                  </label>
                  <input
                    id="sph-hero-store"
                    value={heroPanel.storeArea}
                    onChange={(e) =>
                      setHeroPanel((prev) => ({
                        ...prev,
                        storeArea: e.target.value,
                      }))
                    }
                    placeholder="Store / mall / pincode / locality"
                  />
                </div>
                <div className="form-field">
                  <label htmlFor="sph-hero-headcount">Headcount</label>
                  <input
                    id="sph-hero-headcount"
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
        <p className="eyebrow">The retail execution challenge</p>
        <h2>
          Brand Visibility Does Not Automatically Create Customer
          Understanding.
        </h2>
        <p>
          Retail marketing campaigns often involve multiple stores and different
          activation responsibilities.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Multi-store campaigns</span>
            <p>Retail marketing campaigns often involve multiple stores.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Product demos</span>
            <p>A brand may require promoters for product demonstrations.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Customer education</span>
            <p>Another may need customer education support.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Regional schedules</span>
            <p>
              A regional campaign may involve several locations with different
              operating schedules.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Recruitment should begin with the actual campaign responsibilities.
            The employer should specify the product category, communication
            requirements and store locations.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Promoter workforce categories</p>
          <h2>Recruitment Across In-Store Brand Activities</h2>
          <p className="dph-section-intro">
            Employers should define product training, conduct and communication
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
        <p className="eyebrow">Campaign-level hiring</p>
        <h2>A Retail Campaign Is a Network of Store-Level Requirements.</h2>
        <p>A brand may operate a campaign across multiple outlets.</p>
        <p>
          Each location may require different headcount and working hours.
        </p>
        <p>
          GigKaro&apos;s hyperlocal recruitment approach helps employers
          describe requirements by store and campaign.
        </p>

        <div className="dss-brief panel hsp-builder">
          <div className="dss-brief-copy">
            <h3>
              <MapPinned size={18} aria-hidden /> Store Promoter Campaign
              Builder
            </h3>
            <p>
              Capture brand or product category, campaign location, retail store
              or operating area, promoter role, headcount, campaign duration,
              shift requirements and expected start date. Add multiple store rows within one employer enquiry.
            </p>
          </div>
          <div
            className="hsp-builder-table"
            role="table"
            aria-label="Store promoter campaign builder"
          >
            <div className="hsp-builder-head" role="row">
              <span role="columnheader">Brand / product</span>
              <span role="columnheader">Campaign location</span>
              <span role="columnheader">Store / area</span>
              <span role="columnheader">Promoter role</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Duration</span>
              <span role="columnheader">Shift</span>
              <span role="columnheader">Start</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {rows.map((row, index) => (
              <div className="hsp-builder-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sph-cat-${row.id}`}>
                    Brand or product category {index + 1}
                  </label>
                  <select
                    id={`sph-cat-${row.id}`}
                    value={row.productCategory}
                    onChange={(e) =>
                      updateRow(row.id, { productCategory: e.target.value })
                    }
                  >
                    <option value="">Select category</option>
                    {storePromoterCategoryOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sph-camp-${row.id}`}>
                    Campaign location {index + 1}
                  </label>
                  <input
                    id={`sph-camp-${row.id}`}
                    value={row.campaignLocation}
                    onChange={(e) =>
                      updateRow(row.id, {
                        campaignLocation: e.target.value,
                      })
                    }
                    placeholder="City / region"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sph-store-${row.id}`}>
                    Retail store or operating area {index + 1}
                  </label>
                  <input
                    id={`sph-store-${row.id}`}
                    value={row.storeArea}
                    onChange={(e) =>
                      updateRow(row.id, { storeArea: e.target.value })
                    }
                    placeholder="Store / mall / pincode"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sph-role-${row.id}`}>
                    Promoter role {index + 1}
                  </label>
                  <select
                    id={`sph-role-${row.id}`}
                    value={row.role}
                    onChange={(e) =>
                      updateRow(row.id, { role: e.target.value })
                    }
                  >
                    <option value="">Select role</option>
                    {storePromoterRoleOptions.map((role) => (
                      <option key={role} value={role}>
                        {role}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sph-count-${row.id}`}>
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`sph-count-${row.id}`}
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
                  <label className="sr-only" htmlFor={`sph-dur-${row.id}`}>
                    Campaign duration {index + 1}
                  </label>
                  <select
                    id={`sph-dur-${row.id}`}
                    value={row.duration}
                    onChange={(e) =>
                      updateRow(row.id, { duration: e.target.value })
                    }
                  >
                    <option value="">Select duration</option>
                    {storePromoterDurationOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sph-shift-${row.id}`}>
                    Shift requirements {index + 1}
                  </label>
                  <select
                    id={`sph-shift-${row.id}`}
                    value={row.shiftRequirements}
                    onChange={(e) =>
                      updateRow(row.id, {
                        shiftRequirements: e.target.value,
                      })
                    }
                  >
                    <option value="">Select shift</option>
                    {storePromoterShiftOptions.map((option) => (
                      <option key={option} value={option}>
                        {option}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="form-field" role="cell">
                  <label className="sr-only" htmlFor={`sph-start-${row.id}`}>
                    Expected start date {index + 1}
                  </label>
                  <input
                    id={`sph-start-${row.id}`}
                    type="date"
                    value={row.startDate}
                    onChange={(e) =>
                      updateRow(row.id, { startDate: e.target.value })
                    }
                  />
                </div>
                <button
                  type="button"
                  className="hsp-builder-remove"
                  role="cell"
                  aria-label={`Remove campaign row ${index + 1}`}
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
              Add store requirement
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
          <h2>Where Store Promoter Recruitment Fits</h2>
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
          <h2>From Campaign Brief to Employer Selection</h2>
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
                "share_promoter_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Promoter Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Local Recruitment for Store-Level Brand Execution.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro helps businesses organize promoter requirements around
            actual retail locations and campaign conditions.
          </li>
          <li>
            The objective is to support relevant local candidate sourcing for
            defined promotional roles.
          </li>
          <li>
            GigKaro does not manage campaigns, guarantee sales results or
            provide product training unless separately agreed.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {storePromoterHiringFaqs.map((item) => (
            <details key={item.question} name="sph-faq">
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
              Put the Right People Behind Your In-Store Brand Experience.
            </h2>
            <p>
              Share your campaign locations and promoter workforce requirements.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for product training,
              conduct standards and onboarding decisions unless otherwise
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
            id="store-promoter-hiring-form"
            sourcePage={SOURCE}
            roleOptions={storePromoterRoleOptions}
            submitLabel="Start Store Promoter Recruitment"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need store promoters?</strong>
          <small>Share campaign stores and headcount</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_store_promoter_cta", "#final-cta")
          }
        >
          Hire Store Promoters
        </a>
      </div>
    </article>
  );
}
