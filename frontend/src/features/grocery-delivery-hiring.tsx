"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Bike,
  Building2,
  PackageCheck,
  ScanBarcode,
  ShoppingBasket,
  Store,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  groceryDeliveryHiringFaqs,
  groceryDeliveryHiringPath,
  groceryDeliveryRoleOptions,
} from "@/data/grocery-delivery-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = groceryDeliveryHiringPath;

const roles = [
  {
    title: "Grocery Delivery Partners",
    body: "Support customer order delivery.",
    Icon: ShoppingBasket,
  },
  {
    title: "Two-Wheeler Delivery Riders",
    body: "Handle relevant motorcycle-based delivery requirements.",
    Icon: Bike,
  },
  {
    title: "Order Picking Associates",
    body: "Collect products for grocery orders.",
    Icon: ScanBarcode,
  },
  {
    title: "Packing Associates",
    body: "Prepare grocery orders for handoff.",
    Icon: PackageCheck,
  },
  {
    title: "Store Operations Assistants",
    body: "Support relevant inventory and order coordination activities.",
    Icon: Store,
  },
  {
    title: "Dispatch Support Personnel",
    body: "Assist with order handoff and documentation.",
    Icon: Users,
  },
] as const;

const useCases = [
  {
    title: "Supermarket Home Delivery",
    body: "Recruitment requirements for store-linked delivery operations.",
  },
  {
    title: "Quick-Commerce Grocery",
    body: "Rider and relevant dark-store support needs.",
  },
  {
    title: "Hyperlocal Grocery Businesses",
    body: "Location-specific delivery personnel requirements.",
  },
  {
    title: "Multi-Store Grocery Chains",
    body: "Separate hiring plans for different store locations.",
  },
  {
    title: "New Service Areas",
    body: "Workforce planning when businesses expand delivery coverage.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Identify the operating location.",
    body: "Share the store, hub or service area.",
  },
  {
    n: "02",
    title: "Define the workforce requirement.",
    body: "Specify riders, store support roles and headcount.",
  },
  {
    n: "03",
    title: "Confirm eligibility.",
    body: "Clarify licenses, vehicle arrangements, shifts and compensation.",
  },
  {
    n: "04",
    title: "Explore candidate channels.",
    body: "GigKaro assesses suitable recruitment opportunities.",
  },
  {
    n: "05",
    title: "Coordinate employer selection.",
    body: "The employer evaluates candidates and confirms joining requirements.",
  },
] as const;

const relatedLinks = [
  { label: "Quick Commerce Hiring", href: "/quick-commerce-hiring/" },
  { label: "Bike Rider Recruitment", href: "/bike-rider-recruitment/" },
  { label: "Dark Store Staffing", href: "/dark-store-staffing/" },
  {
    label: "Hyperlocal Delivery Staffing",
    href: "/hyperlocal-delivery-staffing/",
  },
] as const;

export function GroceryDeliveryHiringPage() {
  const [planner, setPlanner] = useState({
    storeLocation: "",
    serviceArea: "",
    riderHeadcount: "",
    storeSupportHeadcount: "",
    role: "Grocery Delivery Partners",
    shiftSchedule: "",
    joiningDate: "",
  });
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function applyPlanner() {
    const rider = Number(planner.riderHeadcount) || 0;
    const storeSupport = Number(planner.storeSupportHeadcount) || 0;
    const total = rider + storeSupport;
    const notes = [
      planner.storeLocation.trim()
        ? `Store / hub: ${planner.storeLocation.trim()}`
        : null,
      planner.serviceArea.trim()
        ? `Delivery service area: ${planner.serviceArea.trim()}`
        : null,
      planner.riderHeadcount.trim()
        ? `Rider headcount: ${planner.riderHeadcount.trim()}`
        : null,
      planner.storeSupportHeadcount.trim()
        ? `Store support headcount: ${planner.storeSupportHeadcount.trim()}`
        : null,
    ]
      .filter(Boolean)
      .join("\n");

    setDraft({
      areaPincode:
        planner.storeLocation.trim() || planner.serviceArea.trim() || "",
      role: planner.role,
      headcount:
        total > 0
          ? String(total)
          : planner.riderHeadcount.trim() ||
            planner.storeSupportHeadcount.trim() ||
            "",
      shiftSchedule: planner.shiftSchedule.trim(),
      joiningDate: planner.joiningDate,
      additionalRequirements: notes
        ? `Grocery delivery zone planner:\n${notes}`
        : "",
      eligibility:
        "Grocery delivery / store-linked hiring. See additional notes for rider and store support split.",
    });
    trackEmployerCta(SOURCE, "grocery_zone_planner_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="gdh-page">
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

      <section className="gdh-hero">
        <div className="container gdh-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Grocery Delivery Hiring" }]} />
            <p className="eyebrow">GROCERY DELIVERY WORKFORCE</p>
            <h1>Groceries Are Local. So Is the Workforce Delivering Them.</h1>
            <p className="dss-lead">
              A customer orders groceries from a nearby store or fulfillment
              location.
            </p>
            <p>
              The delivery depends on local operations and people available to
              complete the last mile.
            </p>
            <p>
              For grocery businesses expanding delivery services, rider
              recruitment and relevant store support requirements become part of
              the operating plan.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps employers explore local workforce recruitment for
              grocery delivery operations.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_grocery_delivery_partners",
                    "#final-cta",
                  )
                }
              >
                Hire Grocery Delivery Partners
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#zone-planner"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_hiring_requirements",
                    "#zone-planner",
                  )
                }
              >
                Explore Hiring Requirements
              </a>
            </div>
          </div>
          <figure className="gdh-hero-visual">
            <img
              src="/images/hiring/grocery-delivery-hiring.jpg"
              alt="Grocery delivery partner collecting bags from a local provision store for a neighborhood route"
              width={960}
              height={720}
              decoding="async"
            />
            <figcaption>
              Grounded grocery operations — no unsupported delivery-time
              promises.
            </figcaption>
          </figure>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The business problem</p>
        <h2>A Grocery Delivery Promise Depends on Local Operations.</h2>
        <p>
          Grocery delivery businesses may serve neighborhoods through stores,
          dark stores or other fulfillment locations.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Area variance</span>
            <p>
              Each service area can have different rider requirements, reporting
              locations and operating schedules.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Model fit</span>
            <p>
              A supermarket adding home delivery may need a different
              recruitment approach from a business opening multiple grocery
              delivery hubs.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Employers should define their operating model before sourcing
            candidates. This helps clarify whether the requirement involves
            riders, store support staff or both.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Workforce categories</p>
          <h2>The People Behind Grocery Delivery</h2>
          <p className="dph-section-intro">
            Food handling, vehicle operation and other responsibilities must
            follow applicable employer procedures and legal requirements.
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

      <section className="container section dph-block" id="zone-planner">
        <p className="eyebrow">Hiring by service area</p>
        <h2>One City. Many Different Delivery Zones.</h2>
        <p>
          A grocery business may operate several stores within one city.
        </p>
        <p>
          Each store can have different workforce requirements based on its
          service area, operating hours and delivery model.
        </p>
        <p>
          GigKaro&apos;s pincode-level recruitment approach allows employers to
          describe hiring needs by local operating area.
        </p>
        <p>
          The requirement should include the reporting store or hub, role
          category, headcount and relevant work conditions.
        </p>

        <div className="dss-brief panel gdh-planner">
          <div className="dss-brief-copy">
            <h3>Grocery Delivery Zone Planner</h3>
            <p>
              Requirement submission for store-linked grocery delivery hiring.
            </p>
          </div>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="gdh-store">Store or hub location</label>
              <input
                id="gdh-store"
                value={planner.storeLocation}
                onChange={(e) =>
                  setPlanner((prev) => ({
                    ...prev,
                    storeLocation: e.target.value,
                  }))
                }
                placeholder="e.g. Indiranagar store / 560038"
              />
            </div>
            <div className="form-field">
              <label htmlFor="gdh-area">Delivery service area</label>
              <input
                id="gdh-area"
                value={planner.serviceArea}
                onChange={(e) =>
                  setPlanner((prev) => ({
                    ...prev,
                    serviceArea: e.target.value,
                  }))
                }
                placeholder="e.g. 3–4 km catchment / nearby localities"
              />
            </div>
            <div className="form-field">
              <label htmlFor="gdh-riders">Rider headcount</label>
              <input
                id="gdh-riders"
                type="number"
                min={0}
                max={10000}
                value={planner.riderHeadcount}
                onChange={(e) =>
                  setPlanner((prev) => ({
                    ...prev,
                    riderHeadcount: e.target.value,
                  }))
                }
                placeholder="e.g. 10"
              />
            </div>
            <div className="form-field">
              <label htmlFor="gdh-store-support">Store support headcount</label>
              <input
                id="gdh-store-support"
                type="number"
                min={0}
                max={10000}
                value={planner.storeSupportHeadcount}
                onChange={(e) =>
                  setPlanner((prev) => ({
                    ...prev,
                    storeSupportHeadcount: e.target.value,
                  }))
                }
                placeholder="e.g. 4"
              />
            </div>
            <div className="form-field">
              <label htmlFor="gdh-role">Primary role category</label>
              <select
                id="gdh-role"
                value={planner.role}
                onChange={(e) =>
                  setPlanner((prev) => ({ ...prev, role: e.target.value }))
                }
              >
                {groceryDeliveryRoleOptions.map((role) => (
                  <option key={role} value={role}>
                    {role}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="gdh-shift">Shift timing</label>
              <input
                id="gdh-shift"
                value={planner.shiftSchedule}
                onChange={(e) =>
                  setPlanner((prev) => ({
                    ...prev,
                    shiftSchedule: e.target.value,
                  }))
                }
                placeholder="e.g. 7am–3pm / evening slots"
              />
            </div>
            <div className="form-field form-field-full">
              <label htmlFor="gdh-joining">Expected joining date</label>
              <input
                id="gdh-joining"
                type="date"
                value={planner.joiningDate}
                onChange={(e) =>
                  setPlanner((prev) => ({
                    ...prev,
                    joiningDate: e.target.value,
                  }))
                }
              />
            </div>
          </div>
          <button
            type="button"
            className="button button-primary"
            onClick={applyPlanner}
          >
            Continue to enquiry form
            <ArrowRight size={16} aria-hidden />
          </button>
        </div>
      </section>

      <section className="dss-scenarios-band">
        <div className="container section dph-block">
          <p className="eyebrow">Business use cases</p>
          <h2>Recruitment for Different Grocery Delivery Models</h2>
          <div className="dss-scenario-grid gdh-usecase-grid">
            {useCases.map((item) => (
              <article key={item.title}>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
          <p className="dph-section-intro">
            The recruitment approach should reflect the actual role and
            operating model.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="how-it-works">
        <p className="eyebrow">How GigKaro works</p>
        <h2>From Store Requirement to Recruitment Coordination</h2>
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
              "share_grocery_delivery_hiring_plan",
              "#final-cta",
            )
          }
        >
          Share Your Grocery Delivery Hiring Plan
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Hyperlocal Recruitment for a Hyperlocal Business.</h2>
        <ul className="dph-point-list">
          <li>
            Grocery delivery operates through local service areas.
          </li>
          <li>
            GigKaro&apos;s recruitment positioning is built around that
            geographic reality.
          </li>
          <li>
            Employers can discuss workforce needs in terms of actual stores,
            hubs and delivery zones rather than broad city-level assumptions.
          </li>
          <li>
            The focus remains on frontline recruitment and joining-oriented
            commercial engagement.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {groceryDeliveryHiringFaqs.map((item) => (
            <details key={item.question} name="gdh-faq">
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
            <h2>Your Customers Are Local. Your Hiring Plan Should Be Too.</h2>
            <p>
              Tell GigKaro where your grocery delivery operations need people.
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
            id="grocery-delivery-hiring-form"
            sourcePage={SOURCE}
            roleOptions={groceryDeliveryRoleOptions}
            submitLabel="Start Grocery Delivery Hiring"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need grocery delivery staff?</strong>
          <small>Share a store-linked hiring brief</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_grocery_cta", "#final-cta")
          }
        >
          Hire Partners
        </a>
      </div>
    </article>
  );
}
