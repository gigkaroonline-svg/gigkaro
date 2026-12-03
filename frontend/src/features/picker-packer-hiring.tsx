"use client";

import Link from "next/link";
import {
  ArrowRight,
  Boxes,
  Building2,
  ClipboardList,
  Package,
  PackageCheck,
  ScanBarcode,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  pickerPackerHiringFaqs,
  pickerPackerHiringPath,
  pickerPackerRoleOptions,
} from "@/data/picker-packer-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
} from "@/features/employer-hiring-form";

const SOURCE = pickerPackerHiringPath;

const roles = [
  {
    title: "Order Pickers",
    body: "Locate and collect products according to order requirements.",
    Icon: ScanBarcode,
  },
  {
    title: "Packing Associates",
    body: "Prepare goods for shipment using approved packing procedures.",
    Icon: PackageCheck,
  },
  {
    title: "Sorting Assistants",
    body: "Support product classification and movement.",
    Icon: Boxes,
  },
  {
    title: "Inventory Support Staff",
    body: "Assist with stock records and inventory activities.",
    Icon: ClipboardList,
  },
  {
    title: "Dispatch Assistants",
    body: "Support shipment preparation and handoff.",
    Icon: Package,
  },
  {
    title: "Warehouse General Assistants",
    body: "Perform relevant operational support tasks.",
    Icon: Users,
  },
] as const;

const checklist = [
  "Warehouse or dark-store location.",
  "Number of vacancies.",
  "Role responsibilities.",
  "Shift schedules.",
  "Compensation and employment conditions.",
  "Physical requirements where relevant and lawful.",
  "Experience or training expectations.",
  "Expected joining dates.",
] as const;

const facilities = [
  {
    title: "E-Commerce Fulfillment Centres",
    body: "Picking and packing requirements linked to order processing.",
  },
  {
    title: "Dark Stores",
    body: "Fast-moving inventory and local order preparation.",
  },
  {
    title: "Distribution Warehouses",
    body: "Sorting, inventory and dispatch support.",
  },
  {
    title: "Retail Back-End Operations",
    body: "Stock handling and replenishment activities.",
  },
] as const;

const workflow = [
  {
    label: "Picking",
    body: "Locate items against the order.",
  },
  {
    label: "Checking",
    body: "Confirm accuracy before packing.",
  },
  {
    label: "Packing",
    body: "Prepare goods for dispatch.",
  },
  {
    label: "Dispatch",
    body: "Handoff for outbound movement.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the Facility",
    body: "Share the location and operating environment.",
  },
  {
    n: "02",
    title: "Specify the Roles",
    body: "Separate picking, packing and other support positions.",
  },
  {
    n: "03",
    title: "Confirm Employment Conditions",
    body: "Clarify shifts, compensation and expected joining dates.",
  },
  {
    n: "04",
    title: "Explore Candidate Channels",
    body: "GigKaro assesses relevant recruitment options.",
  },
  {
    n: "05",
    title: "Employer Selection",
    body: "The employer evaluates suitability and completes necessary checks.",
  },
] as const;

const relatedLinks = [
  { label: "Dark Store Staffing", href: "/dark-store-staffing/" },
  { label: "E-Commerce Fulfillment Hiring", href: "/ecommerce-fulfillment-hiring/" },
  { label: "Logistics Hub Staffing", href: "/logistics-hub-staffing/" },
  { label: "Bulk Frontline Hiring", href: "/bulk-frontline-hiring/" },
] as const;

export function PickerPackerHiringPage() {
  return (
    <article className="pph-page">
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

      <section className="pph-hero">
        <div className="container pph-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Picker & Packer Hiring" }]} />
            <p className="eyebrow">WAREHOUSE & FULFILLMENT WORKFORCE</p>
            <h1>Every Order Needs Someone to Pick It. And Someone to Pack It.</h1>
            <p className="dss-lead">
              Before an order reaches a customer, it must be located, picked,
              checked and prepared for dispatch.
            </p>
            <p>
              These tasks depend on frontline workers who understand the
              operating environment and follow defined procedures.
            </p>
            <p>
              When fulfillment businesses need additional pickers and packers,
              recruitment must account for facility location, shift schedules
              and job responsibilities.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps employers explore location-specific recruitment
              for warehouse picking and packing roles.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(SOURCE, "hire_pickers_packers", "#final-cta")
                }
              >
                Hire Pickers & Packers
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#roles"
                onClick={() =>
                  trackEmployerCta(SOURCE, "explore_warehouse_roles", "#roles")
                }
              >
                Explore Warehouse Roles
              </a>
            </div>
          </div>
          <figure className="pph-hero-visual">
            <img
              src="/images/hiring/picker-packer-hiring.jpg"
              alt="Warehouse pickers and packers selecting items and sealing boxes in an Indian fulfillment aisle"
              width={960}
              height={720}
              decoding="async"
            />
            <figcaption>
              Clean fulfillment work — picking and packing on the warehouse floor.
            </figcaption>
          </figure>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The operational challenge</p>
        <h2>Fulfillment Capacity Depends on Workforce Planning.</h2>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Demand shifts</span>
            <p>
              Warehouses may experience changing workforce requirements due to
              order volumes, new facilities, additional shifts or employee
              departures.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Work type</span>
            <p>
              A recruitment request should explain the type of facility and the
              work involved. Picking small consumer goods may involve different
              responsibilities from handling bulky inventory.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Packing fragile products may require different procedures from
            preparing standard parcels. Employers should define these conditions
            clearly.
          </p>
        </aside>
      </section>

      <section className="pph-workflow-band" aria-label="Operational workflow">
        <div className="container section">
          <div className="pph-workflow">
            {workflow.map((item, index) => (
              <div key={item.label} className="pph-workflow-step">
                <span>{String(index + 1).padStart(2, "0")}</span>
                <strong>{item.label}</strong>
                <p>{item.body}</p>
              </div>
            ))}
          </div>
        </div>
      </section>

      <section className="pph-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Workforce categories</p>
          <h2>People Behind Warehouse Fulfillment</h2>
          <p className="dph-section-intro">
            Specialized equipment operation and safety-sensitive work require
            appropriate training and authorization.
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
        <p className="eyebrow">What employers should define</p>
        <h2>Better Hiring Begins With a Clearer Requirement.</h2>
        <p>
          A useful picker and packer hiring brief should include the details
          below. These help candidates understand the role and allow employers
          to assess suitability more consistently.
        </p>
        <ul className="pph-checklist">
          {checklist.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
      </section>

      <section className="pph-facilities-band">
        <div className="container section dph-block">
          <p className="eyebrow">Hiring across different facilities</p>
          <h2>One Role Category. Different Operating Environments.</h2>
          <div className="dss-scenario-grid">
            {facilities.map((item) => (
              <article key={item.title}>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
          <p className="dph-section-intro">
            Employers should adapt eligibility and assessment criteria to each
            environment.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="how-it-works">
        <p className="eyebrow">The GigKaro approach</p>
        <h2>From Warehouse Requirement to Recruitment Coordination.</h2>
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
              "submit_picker_packer_requirement",
              "#final-cta",
            )
          }
        >
          Submit Your Picker & Packer Requirement
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Frontline Recruitment Built Around Real Workplaces.</h2>
        <p>
          GigKaro focuses on local workforce requirements. For warehouse
          employers, the location of the facility and the conditions of the role
          matter as much as the job title.
        </p>
        <p>
          The recruitment proposition emphasizes relevant frontline hiring
          requirements and a joining-focused commercial approach.
        </p>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {pickerPackerHiringFaqs.map((item) => (
            <details key={item.question} name="pph-faq">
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
            <h2>Your Warehouse Has Orders to Fulfill. Build the Team Behind Them.</h2>
            <p>
              Share your facility location, workforce requirement and expected
              joining schedule.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for training, safety
              and onboarding decisions unless otherwise agreed.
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
            id="picker-packer-hiring-form"
            sourcePage={SOURCE}
            roleOptions={pickerPackerRoleOptions}
            submitLabel="Start Picker & Packer Hiring"
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need pickers & packers?</strong>
          <small>Share your facility hiring brief</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_picker_packer_cta", "#final-cta")
          }
        >
          Start Hiring
        </a>
      </div>
    </article>
  );
}
