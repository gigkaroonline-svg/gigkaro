"use client";

import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  Package,
  ShoppingBasket,
  Truck,
  Users,
  Warehouse,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  quickCommerceHiringFaqs,
  quickCommerceHiringPath,
  quickCommerceRoleOptions,
} from "@/data/quick-commerce-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
} from "@/features/employer-hiring-form";

const SOURCE = quickCommerceHiringPath;

const roles = [
  {
    title: "Delivery Partners",
    body: "Support the last-mile movement of orders.",
    Icon: Truck,
  },
  {
    title: "Pickers",
    body: "Identify and collect items for customer orders.",
    Icon: ShoppingBasket,
  },
  {
    title: "Packers",
    body: "Prepare orders according to operating procedures.",
    Icon: Package,
  },
  {
    title: "Inventory Associates",
    body: "Support stock handling, replenishment and inventory records.",
    Icon: ClipboardList,
  },
  {
    title: "Dark-Store Support Staff",
    body: "Assist with receiving, storage and operational tasks.",
    Icon: Warehouse,
  },
  {
    title: "Shift and Operations Support",
    body: "Relevant coordination and supervisory roles, subject to qualifications.",
    Icon: Users,
  },
] as const;

const expansionStages = [
  {
    stage: "Launch",
    title: "Open with a clear opening team",
    points: [
      "Define store location and joining schedule",
      "Separate picking, packing and delivery needs",
      "Plan initial shifts before orders ramp up",
    ],
  },
  {
    stage: "Operate",
    title: "Staff the daily operating rhythm",
    points: [
      "Match headcount to order patterns",
      "Cover extended or overnight shifts",
      "Replace departures without pausing operations",
    ],
  },
  {
    stage: "Expand",
    title: "Scale across stores and zones",
    points: [
      "Coordinate multi-facility requirements",
      "Phase hiring by city or service area",
      "Keep each store brief location-specific",
    ],
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Identify Locations",
    body: "Share the cities, dark-store areas and relevant pincodes.",
  },
  {
    n: "02",
    title: "Define Roles",
    body: "Separate delivery, picking, packing and inventory requirements.",
  },
  {
    n: "03",
    title: "Confirm Eligibility",
    body: "Specify working conditions, shifts, compensation and mandatory qualifications.",
  },
  {
    n: "04",
    title: "Explore Recruitment Channels",
    body: "GigKaro assesses suitable candidate sourcing options.",
  },
  {
    n: "05",
    title: "Coordinate Employer Selection",
    body: "The employer evaluates candidates and confirms selection and joining requirements.",
  },
] as const;

const audiences = [
  "Quick-commerce startups.",
  "Grocery delivery platforms.",
  "Dark-store operators.",
  "Multi-city instant delivery businesses.",
  "Fulfillment and logistics partners supporting quick commerce.",
] as const;

const relatedLinks = [
  { label: "Dark Store Staffing", href: "/dark-store-staffing/" },
  { label: "Delivery Partner Hiring", href: "/delivery-partner-hiring/" },
  { label: "Picker & Packer Hiring", href: "/picker-packer-hiring/" },
  {
    label: "Delivery Workforce Expansion",
    href: "/delivery-workforce-expansion/",
  },
] as const;

export function QuickCommerceHiringPage() {
  return (
    <article className="qch-page">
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

      <section className="qch-hero">
        <div className="container qch-hero-inner">
          <Breadcrumb items={[{ label: "Quick Commerce Hiring" }]} />
          <p className="eyebrow">QUICK COMMERCE WORKFORCE</p>
          <h1>Fast Commerce Runs on People, Not Just Promises.</h1>
          <p className="qch-lead">
            The customer sees a delivery window. Behind it is a network of
            stores, inventory, pickers, packers and delivery partners working
            together.
          </p>
          <p>
            When a quick-commerce business expands, frontline workforce planning
            becomes part of the operating model.
          </p>
          <p>
            GigKaro, a pincode-level gig and frontline hiring network built by
            EarlyJobs, helps businesses explore recruitment for delivery and
            dark-store workforce requirements across relevant local markets.
          </p>
          <div className="banner-actions">
            <a
              className="button button-primary"
              href="#final-cta"
              onClick={() =>
                trackEmployerCta(SOURCE, "build_qc_workforce", "#final-cta")
              }
            >
              Build Your Quick Commerce Workforce
              <ArrowRight size={17} aria-hidden />
            </a>
            <a
              className="button button-outline"
              href="#workforce-categories"
              onClick={() =>
                trackEmployerCta(
                  SOURCE,
                  "explore_hiring_categories",
                  "#workforce-categories",
                )
              }
            >
              Explore Hiring Categories
            </a>
          </div>
          <p className="dph-support-line">
            Delivery partners · Dark-store teams · Location-specific hiring
          </p>
        </div>

        <div className="qch-hero-flow" aria-label="Dark-store operational flow">
          <div className="container qch-flow-grid">
            {[
              {
                label: "Picking",
                copy: "Locate and collect order items inside the dark store.",
                image: "/images/hiring/quick-commerce-picking.jpg",
                alt: "Dark-store pickers collecting grocery items from aisle shelves",
              },
              {
                label: "Packing",
                copy: "Prepare orders according to store operating procedures.",
                image: "/images/hiring/quick-commerce-packing.jpg",
                alt: "Workers packing quick-commerce orders at dark-store tables",
              },
              {
                label: "Delivery handoff",
                copy: "Move packed orders to delivery partners for last-mile completion.",
                image: "/images/hiring/quick-commerce-handoff.jpg",
                alt: "Delivery partner completing an order handoff at a customer doorway",
              },
            ].map((item) => (
              <figure key={item.label} className="qch-flow-card">
                <img
                  src={item.image}
                  alt={item.alt}
                  width={640}
                  height={420}
                  decoding="async"
                />
                <figcaption>
                  <strong>{item.label}</strong>
                  <span>{item.copy}</span>
                </figcaption>
              </figure>
            ))}
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The operational reality</p>
        <h2>Every New Dark Store Creates a New Hiring Requirement.</h2>
        <p>
          Opening a dark store involves more than securing a location and
          stocking inventory.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">People needed</span>
            <p>
              The operation requires people to receive products, maintain
              inventory, prepare orders and support delivery handoffs.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Store variance</span>
            <p>
              Different stores may need different staffing levels based on
              operating hours, order patterns and available workforce.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Zone-level plan</span>
            <p>
              Hiring must therefore be planned at the store or service-zone
              level.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            GigKaro helps employers define these requirements more clearly
            before recruitment begins.
          </p>
        </aside>
      </section>

      <section
        className="qch-roles-band"
        id="workforce-categories"
      >
        <div className="container section dph-block">
          <p className="eyebrow">Workforce categories</p>
          <h2>The People Behind Quick Commerce</h2>
          <p className="dph-section-intro">
            Each role requires its own eligibility criteria and operational
            expectations.
          </p>
          <div className="qch-role-grid">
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

      <section className="container section dph-block">
        <p className="eyebrow">Expansion story</p>
        <h2>From One Store to Multiple Service Zones.</h2>
        <p>
          A single store may require a focused local hiring campaign. A regional
          expansion may involve simultaneous recruitment across several
          facilities. A city launch may require a phased hiring plan covering
          initial operations, additional shifts and replacement vacancies.
        </p>
        <p>
          These scenarios should not be treated as one generic recruitment
          requirement. Employers can share store-level workforce plans,
          locations and joining schedules for assessment.
        </p>
        <div className="qch-expansion">
          {expansionStages.map((item, index) => (
            <article key={item.stage}>
              <div className="qch-expansion-stage">
                <span>{String(index + 1).padStart(2, "0")}</span>
                <strong>{item.stage}</strong>
              </div>
              <h3>{item.title}</h3>
              <ul>
                {item.points.map((point) => (
                  <li key={point}>{point}</li>
                ))}
              </ul>
            </article>
          ))}
        </div>
      </section>

      <section className="container section dph-block" id="how-it-works">
        <p className="eyebrow">How GigKaro supports hiring</p>
        <h2>Recruitment Designed Around Operating Locations.</h2>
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
            trackEmployerCta(SOURCE, "share_dark_store_plan", "#final-cta")
          }
        >
          Share Your Dark-Store Hiring Plan
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="qch-why-band">
        <div className="container section dph-block">
          <p className="eyebrow">Why GigKaro</p>
          <h2>A Local Workforce Approach for Distributed Commerce.</h2>
          <ul className="qch-why-copy">
            <li>
              Quick commerce is operationally local, even when the brand is
              national.
            </li>
            <li>
              GigKaro’s pincode-level recruitment positioning aligns with that
              reality.
            </li>
            <li>
              Businesses can discuss hiring requirements across different stores
              and service areas without treating every location as identical.
            </li>
            <li>
              The objective is a clearer connection between operating
              requirements and relevant local candidate channels.
            </li>
          </ul>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Who this is for</p>
        <h2>Built for quick-commerce operators and partners.</h2>
        <ul className="dph-usecases">
          {audiences.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
        <p>
          GigKaro’s role is recruitment support. It should not be presented as
          providing inventory systems, order management software or delivery
          operations technology.
        </p>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {quickCommerceHiringFaqs.map((item) => (
            <details key={item.question} name="qch-faq">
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
            <h2>Your Next Dark Store Needs More Than Inventory.</h2>
            <p>
              It needs a workforce plan that matches the location and operating
              requirements.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Share your store locations, roles and joining plans
              for assessment.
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
            id="quick-commerce-hiring-form"
            sourcePage={SOURCE}
            roleOptions={quickCommerceRoleOptions}
            submitLabel="Discuss Quick Commerce Hiring"
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Hiring for quick commerce?</strong>
          <small>Share your store-level workforce plan</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() => trackEmployerCta(SOURCE, "sticky_qc_cta", "#final-cta")}
        >
          Discuss Hiring
        </a>
      </div>
    </article>
  );
}
