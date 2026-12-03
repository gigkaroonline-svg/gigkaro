"use client";

import Link from "next/link";
import {
  ArrowRight,
  Bike,
  Building2,
  MapPinned,
  Package,
  Route,
  Truck,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  lastMileDeliveryHiringFaqs,
  lastMileDeliveryHiringPath,
  lastMileRoleOptions,
} from "@/data/last-mile-delivery-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
} from "@/features/employer-hiring-form";

const SOURCE = lastMileDeliveryHiringPath;

const roles = [
  {
    title: "Parcel Delivery Associates",
    body: "Support the delivery of packages to customers.",
    Icon: Package,
  },
  {
    title: "Two-Wheeler Delivery Personnel",
    body: "Perform delivery duties requiring suitable vehicle access and licensing.",
    Icon: Bike,
  },
  {
    title: "Route-Based Delivery Executives",
    body: "Support assigned distribution routes.",
    Icon: Route,
  },
  {
    title: "E-Commerce Delivery Partners",
    body: "Handle customer-facing delivery requirements.",
    Icon: Truck,
  },
  {
    title: "Hyperlocal Delivery Personnel",
    body: "Support deliveries within defined local service areas.",
    Icon: MapPinned,
  },
  {
    title: "Delivery Operations Support",
    body: "Assist with relevant dispatch and coordination activities.",
    Icon: Users,
  },
] as const;

const hierarchy = [
  {
    label: "City",
    body: "Where the distribution network operates.",
  },
  {
    label: "Hub",
    body: "The reporting facility or sortation point.",
  },
  {
    label: "Delivery zone",
    body: "The local area covered by the role.",
  },
  {
    label: "Workforce requirement",
    body: "Headcount, eligibility and joining plan.",
  },
] as const;

const scenarios = [
  {
    title: "New Delivery Hubs",
    body: "Plan initial delivery workforce requirements.",
  },
  {
    title: "Route Expansion",
    body: "Recruit for additional operating areas.",
  },
  {
    title: "Replacement Vacancies",
    body: "Address workforce departures.",
  },
  {
    title: "Multi-City Distribution",
    body: "Organize requirements across several locations.",
  },
  {
    title: "Changing Delivery Demand",
    body: "Review recruitment needs when operating volumes change.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Share the delivery role and operating location",
    body: "Describe the job and where personnel will report and deliver.",
  },
  {
    n: "02",
    title: "Confirm headcount, eligibility and work arrangements",
    body: "Clarify volume, licenses, vehicles and engagement type.",
  },
  {
    n: "03",
    title: "Explore relevant recruitment channels",
    body: "GigKaro assesses suitable local sourcing options.",
  },
  {
    n: "04",
    title: "Conduct employer evaluation and mandatory checks",
    body: "The employer reviews suitability and completes required checks.",
  },
  {
    n: "05",
    title: "Coordinate selection and joining communication",
    body: "Follow-up is handled within the agreed service scope.",
  },
] as const;

const relatedLinks = [
  { label: "Delivery Partner Hiring", href: "/delivery-partner-hiring/" },
  { label: "Logistics Hub Staffing", href: "/logistics-hub-staffing/" },
  { label: "Driver Recruitment", href: "/driver-recruitment/" },
  { label: "Hyperlocal Delivery Staffing", href: "/hyperlocal-delivery-staffing/" },
] as const;

export function LastMileDeliveryHiringPage() {
  return (
    <article className="lmh-page">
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

      <section className="lmh-hero">
        <div className="container lmh-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Last-Mile Delivery Hiring" }]} />
            <p className="eyebrow">LAST-MILE DELIVERY RECRUITMENT</p>
            <h1>The Final Mile Is Powered by People.</h1>
            <p className="dss-lead">
              A package can move through warehouses, sorting centres and
              transport networks.
            </p>
            <p>
              Its final journey still depends on a person reaching the
              destination.
            </p>
            <p>
              For businesses managing last-mile delivery operations, workforce
              recruitment is closely connected to delivery zones, route
              requirements and local operating conditions.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps employers explore recruitment for delivery
              personnel across relevant locations.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(SOURCE, "hire_last_mile_staff", "#final-cta")
                }
              >
                Hire Last-Mile Delivery Staff
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#how-it-works"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_recruitment_support",
                    "#how-it-works",
                  )
                }
              >
                Explore Recruitment Support
              </a>
            </div>
          </div>
          <figure className="lmh-hero-visual">
            <img
              src="/images/hiring/last-mile-delivery-hiring.jpg"
              alt="Delivery associates preparing parcels at a last-mile hub before heading out on local routes"
              width={764}
              height={1024}
              decoding="async"
            />
            <figcaption>
              Operational reliability starts with people ready to join near the hub.
            </figcaption>
          </figure>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The last-mile challenge</p>
        <h2>
          National Logistics Networks Depend on Local Workforce Availability.
        </h2>
        <p>
          A distribution business may serve several cities, but its delivery
          requirements are experienced locally.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Zone variance</span>
            <p>
              Different service zones can have different delivery volumes,
              travel conditions and workforce requirements.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Role mix</span>
            <p>
              Employers may need personnel for route-based deliveries, parcel
              distribution, e-commerce orders or hyperlocal operations.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Recruitment should account for these differences. The objective is
            to define the actual delivery job rather than recruit against a
            vague title.
          </p>
        </aside>
      </section>

      <section className="lmh-roles-band" id="roles">
        <div className="container section dph-block">
          <p className="eyebrow">Delivery workforce categories</p>
          <h2>Hiring Across Last-Mile Operations</h2>
          <p className="dph-section-intro">
            Employers should define whether the opportunity involves employment,
            contractual engagement or another lawful arrangement.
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

      <section className="container section dph-block" id="location-module">
        <p className="eyebrow">Why local requirements matter</p>
        <h2>A Delivery Zone Is a Hiring Geography.</h2>
        <p>
          The operating location can influence candidate suitability. Employers
          should consider the reporting hub, assigned delivery area, shift
          timing and travel expectations.
        </p>
        <p>
          For vehicle-based roles, applicable license and vehicle requirements
          must be clearly stated. GigKaro’s hyperlocal recruitment approach
          makes these details central to the hiring brief.
        </p>
        <div className="lmh-hierarchy" aria-label="Location hierarchy">
          {hierarchy.map((item, index) => (
            <div key={item.label} className="lmh-hierarchy-step">
              <span>{String(index + 1).padStart(2, "0")}</span>
              <div>
                <strong>{item.label}</strong>
                <p>{item.body}</p>
              </div>
              {index < hierarchy.length - 1 ? (
                <em className="lmh-hierarchy-arrow" aria-hidden>
                  →
                </em>
              ) : null}
            </div>
          ))}
        </div>
        <p className="lmh-hierarchy-note">
          This diagram structures the hiring brief from hub to route coverage.
        </p>
      </section>

      <section className="lmh-scenarios-band">
        <div className="container section dph-block">
          <p className="eyebrow">Hiring scenarios</p>
          <h2>Recruitment for Different Logistics Needs</h2>
          <div className="lmh-scenario-grid">
            {scenarios.map((item) => (
              <article key={item.title}>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
          <p className="dph-section-intro">
            Actual hiring feasibility depends on the role, location and
            available candidate channels.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="how-it-works">
        <p className="eyebrow">How GigKaro works</p>
        <h2>A Recruitment Process Built Around the Requirement.</h2>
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
            trackEmployerCta(SOURCE, "share_last_mile_requirement", "#final-cta")
          }
        >
          Share Your Last-Mile Hiring Requirement
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Hyperlocal Recruitment for Distributed Delivery Operations.</h2>
        <p>
          GigKaro connects the idea of nationwide workforce infrastructure with
          the practical reality of local hiring.
        </p>
        <p>
          Businesses can discuss requirements by delivery hub, city or pincode.
          The emphasis is on recruitment support for frontline roles and a
          joining-focused commercial proposition.
        </p>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {lastMileDeliveryHiringFaqs.map((item) => (
            <details key={item.question} name="lmh-faq">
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
            <h2>Every Delivery Network Needs People at the Last Mile.</h2>
            <p>Tell GigKaro where your delivery workforce is needed.</p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for licensing,
              documentation and onboarding decisions unless otherwise agreed.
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
            id="last-mile-hiring-form"
            sourcePage={SOURCE}
            roleOptions={lastMileRoleOptions}
            submitLabel="Discuss Last-Mile Recruitment"
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need last-mile staff?</strong>
          <small>Share your hub and delivery-zone requirement</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_last_mile_cta", "#final-cta")
          }
        >
          Discuss Hiring
        </a>
      </div>
    </article>
  );
}
