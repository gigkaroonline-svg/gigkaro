"use client";

import { useMemo, useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Bike,
  Building2,
  Check,
  MapPinned,
  Package,
  ShoppingBasket,
  Truck,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import { deliveryPartnerHiringFaqs } from "@/data/delivery-partner-hiring";
import {
  DELIVERY_ROLE_OPTIONS,
  DeliveryPartnerHiringForm,
  trackDeliveryCta,
  type RequirementDraft,
} from "@/features/delivery-partner-hiring-form";

const capabilityCards = [
  {
    title: "Local hiring requirements",
    body: "Structure recruitment around the neighborhoods, hubs and cities where deliveries actually operate.",
  },
  {
    title: "Delivery-specific recruitment",
    body: "Focus on bike, last-mile, grocery, parcel and related frontline delivery roles.",
  },
  {
    title: "Joining-focused commercial model",
    body: "GigKaro’s recruitment proposition focuses on successful joining. Applicable terms are confirmed during engagement.",
  },
] as const;

const roleCards = [
  {
    title: "Bike Delivery Partners",
    body: "For businesses requiring two-wheeler-based delivery operations.",
    Icon: Bike,
  },
  {
    title: "Last-Mile Delivery Executives",
    body: "For fulfillment and distribution businesses coordinating deliveries to end customers.",
    Icon: Package,
  },
  {
    title: "Hyperlocal Delivery Personnel",
    body: "For businesses operating within defined neighborhoods or service zones.",
    Icon: MapPinned,
  },
  {
    title: "Grocery Delivery Associates",
    body: "For grocery delivery and quick-commerce operations.",
    Icon: ShoppingBasket,
  },
  {
    title: "Parcel Delivery Personnel",
    body: "For e-commerce, courier and package distribution requirements.",
    Icon: Truck,
  },
  {
    title: "Fleet Support Associates",
    body: "For relevant operational and coordination positions.",
    Icon: Users,
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Share Your Requirement",
    body: "Tell us the role, location, hiring volume and expected joining period.",
  },
  {
    n: "02",
    title: "Define Candidate Eligibility",
    body: "Clarify vehicle requirements, licenses, experience, working arrangements and other conditions.",
  },
  {
    n: "03",
    title: "Explore Relevant Candidate Channels",
    body: "GigKaro assesses the requirement through its available recruitment network.",
  },
  {
    n: "04",
    title: "Employer Evaluation",
    body: "The employer reviews candidate suitability and completes necessary checks.",
  },
  {
    n: "05",
    title: "Selection and Joining Coordination",
    body: "Candidate communication and joining follow-up are handled according to the agreed service scope.",
  },
] as const;

const whyItems = [
  {
    title: "Location-led recruitment",
    body: "Hiring requirements organized around where workers are actually needed.",
  },
  {
    title: "Frontline workforce focus",
    body: "Recruitment designed around delivery and operational roles.",
  },
  {
    title: "Multi-location requirements",
    body: "A structured approach for businesses hiring across different areas.",
  },
  {
    title: "Success-based commercial approach",
    body: "GigKaro’s recruitment proposition focuses on successful joining rather than selling job advertisements. Applicable terms must be confirmed during engagement.",
  },
] as const;

const useCases = [
  "E-commerce and parcel delivery companies.",
  "Grocery and quick-commerce operators.",
  "Logistics and distribution businesses.",
  "Hyperlocal delivery platforms.",
  "Fleet operators.",
  "Multi-location consumer businesses.",
] as const;

const relatedLinks = [
  { label: "Quick Commerce Hiring", href: "/quick-commerce-hiring/" },
  { label: "Last-Mile Hiring", href: "/last-mile-delivery-hiring/" },
  { label: "Bike Rider Recruitment", href: "/bike-rider-recruitment/" },
  { label: "Bulk Frontline Hiring", href: "/bulk-frontline-hiring/" },
] as const;

function scrollToId(id: string) {
  const el = document.getElementById(id);
  if (el) el.scrollIntoView({ behavior: "smooth", block: "start" });
}

export function DeliveryPartnerHiringPage() {
  const [city, setCity] = useState("");
  const [areaPincode, setAreaPincode] = useState("");
  const [role, setRole] = useState("");
  const [headcount, setHeadcount] = useState("");
  const [draft, setDraft] = useState<RequirementDraft | null>(null);

  const preview = useMemo(
    () => ({
      city: city.trim() || "City",
      area: areaPincode.trim() || "Area / pincode",
      role: role || "Role",
      headcount: headcount.trim() || "Headcount",
    }),
    [areaPincode, city, headcount, role],
  );

  function applyRequirementBuilder() {
    const next: RequirementDraft = {
      city: city.trim(),
      areaPincode: areaPincode.trim(),
      role,
      headcount: headcount.trim(),
    };
    setDraft(next);
    trackDeliveryCta("requirement_builder_continue", "#final-cta");
    scrollToId("final-cta");
  }

  return (
    <article className="dph-page">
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

      <section className="dph-hero">
        <div className="container dph-hero-grid">
          <div className="dph-hero-copy">
            <Breadcrumb items={[{ label: "Delivery Partner Hiring" }]} />
            <p className="eyebrow">DELIVERY WORKFORCE RECRUITMENT</p>
            <h1>Every Delivery Starts With Someone Who Shows Up.</h1>
            <p className="dph-lead">
              Orders move through technology. Deliveries happen because people
              show up on the ground.
            </p>
            <p>
              When your business needs delivery partners across neighborhoods,
              stores or cities, recruitment becomes a location-specific
              operational challenge.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses connect with local delivery workforce
              recruitment through India’s pincode-level gig hiring network.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackDeliveryCta("hire_delivery_partners", "#final-cta")
                }
              >
                Hire Delivery Partners
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#how-it-works"
                onClick={() =>
                  trackDeliveryCta("explore_how_gigkaro_works", "#how-it-works")
                }
              >
                Explore How GigKaro Works
              </a>
            </div>
            <p className="dph-support-line">
              Hyperlocal recruitment · Multi-location requirements ·
              Success-based hiring
            </p>
          </div>
          <figure className="dph-hero-visual">
            <img
              src="/images/hiring/delivery-partner-hiring.jpg"
              alt="Delivery partner on a scooter with a thermal bag navigating a busy Indian street for local deliveries"
              width={1024}
              height={764}
              decoding="async"
            />
            <figcaption>
              Local delivery operations depend on people ready to join near the
              hub — not generic national job ads.
            </figcaption>
          </figure>
        </div>
      </section>

      <section className="container dph-capability-row" aria-label="Hiring capabilities">
        {capabilityCards.map((card) => (
          <div key={card.title} className="dph-capability">
            <Check size={16} aria-hidden />
            <div>
              <strong>{card.title}</strong>
              <p>{card.body}</p>
            </div>
          </div>
        ))}
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The business problem</p>
        <h2>Your Delivery Network Is Only as Strong as Its Workforce.</h2>
        <p>
          A business may have demand across multiple neighborhoods but different
          recruitment requirements in each location.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Local variance</span>
            <p>
              One delivery hub may need additional riders. Another may be opening
              in a new service area. A third may be replacing workers who have
              left.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">National limits</span>
            <p>
              A single national recruitment campaign does not necessarily address
              these local differences.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Clear inputs</span>
            <p>
              Delivery recruitment requires attention to where workers are
              needed, what the job involves and when the business expects them to
              join.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            GigKaro approaches delivery recruitment through location-specific
            hiring requirements rather than generic job advertising.
          </p>
        </aside>
      </section>

      <section className="dph-roles-band">
        <div className="container section dph-block">
          <p className="eyebrow">What businesses can hire for</p>
          <h2>Delivery Workforce Categories</h2>
          <p className="dph-section-intro">
            Concise role categories employers commonly discuss for delivery
            operations. Role eligibility, vehicle requirements, licensing and
            other conditions depend on the employer’s job requirements.
          </p>
          <div className="dph-role-grid">
            {roleCards.map(({ title, body, Icon }) => (
              <article key={title} className="dph-role-card">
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
        <p className="eyebrow">The GigKaro approach</p>
        <h2>Built Around Where Your Business Needs People.</h2>
        <p>
          GigKaro’s pincode-level approach makes location a central part of
          recruitment planning.
        </p>
        <p>
          Employers can define their workforce needs by city, area, pincode and
          role.
        </p>
        <p>
          This helps structure hiring requirements around actual operating
          locations.
        </p>
        <p>
          For distributed businesses, the objective is to reduce ambiguity
          between a broad workforce request and the specific places where
          employees or partners are required.
        </p>

        <div className="dph-location-module">
          <div className="dph-location-builder">
            <h3>Location-based requirement builder</h3>
            <p>
              Planner: City → Area/Pincode → Role → Headcount for your delivery brief.
            </p>
            <div className="dph-builder-grid">
              <div className="form-field">
                <label htmlFor="dph-builder-city">City</label>
                <input
                  id="dph-builder-city"
                  value={city}
                  onChange={(e) => setCity(e.target.value)}
                  placeholder="e.g. Bengaluru"
                />
              </div>
              <div className="form-field">
                <label htmlFor="dph-builder-area">Area / pincode</label>
                <input
                  id="dph-builder-area"
                  value={areaPincode}
                  onChange={(e) => setAreaPincode(e.target.value)}
                  placeholder="e.g. Koramangala / 560034"
                />
              </div>
              <div className="form-field">
                <label htmlFor="dph-builder-role">Role</label>
                <select
                  id="dph-builder-role"
                  value={role}
                  onChange={(e) => setRole(e.target.value)}
                >
                  <option value="">Select role</option>
                  {DELIVERY_ROLE_OPTIONS.map((option) => (
                    <option key={option} value={option}>
                      {option}
                    </option>
                  ))}
                </select>
              </div>
              <div className="form-field">
                <label htmlFor="dph-builder-count">Headcount</label>
                <input
                  id="dph-builder-count"
                  type="number"
                  min={1}
                  max={10000}
                  value={headcount}
                  onChange={(e) => setHeadcount(e.target.value)}
                  placeholder="e.g. 25"
                />
              </div>
            </div>
            <button
              type="button"
              className="button button-primary"
              onClick={applyRequirementBuilder}
            >
              Use this in the hiring form
              <ArrowRight size={16} aria-hidden />
            </button>
          </div>
          <div className="dph-location-preview" aria-live="polite">
            <p className="eyebrow">Requirement snapshot</p>
            <ol>
              <li>
                <strong>City</strong>
                <span>{preview.city}</span>
              </li>
              <li>
                <strong>Area / pincode</strong>
                <span>{preview.area}</span>
              </li>
              <li>
                <strong>Role</strong>
                <span>{preview.role}</span>
              </li>
              <li>
                <strong>Headcount</strong>
                <span>{preview.headcount}</span>
              </li>
            </ol>
            <p className="dph-preview-note">
              Availability and coverage are discussed after requirement review —
              not assumed from this planner.
            </p>
          </div>
        </div>
      </section>

      <section className="dph-process-band" id="how-it-works">
        <div className="container section dph-block">
          <p className="eyebrow">How it works</p>
          <h2>From Hiring Requirement to Recruitment Coordination</h2>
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
              trackDeliveryCta(
                "share_delivery_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Delivery Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Hyperlocal Hiring. Business-Level Thinking.</h2>
        <div className="dph-why-grid">
          {whyItems.map((item) => (
            <article key={item.title}>
              <h3>{item.title}</h3>
              <p>{item.body}</p>
            </article>
          ))}
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Business use cases</p>
        <h2>Built for Businesses That Depend on Deliveries.</h2>
        <ul className="dph-usecases">
          {useCases.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
        <p>
          Different employers may require different candidate qualifications,
          vehicle arrangements and employment models.
        </p>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {deliveryPartnerHiringFaqs.map((item) => (
            <details key={item.question} name="dph-faq">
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
            <h2>Your Next Delivery Zone Needs People on the Ground.</h2>
            <p>
              Tell us where you need delivery partners, how many you need and
              what the role requires.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for role eligibility,
              licensing and onboarding decisions unless otherwise agreed.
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
          <DeliveryPartnerHiringForm draft={draft} />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need delivery partners?</strong>
          <small>Share your location-specific hiring requirement</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() => trackDeliveryCta("sticky_hire_cta", "#final-cta")}
        >
          Hire Delivery Partners
        </a>
      </div>
    </article>
  );
}
