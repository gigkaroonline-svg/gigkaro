"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  ShowerHead,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  plumberEngagementOptions,
  plumberExperienceOptions,
  plumberHiringFaqs,
  plumberHiringPath,
  plumberRoleOptions,
} from "@/data/plumber-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = plumberHiringPath;

const categories = [
  {
    title: "Residential Service Plumbers",
    body: "For relevant household plumbing maintenance and repair work.",
  },
  {
    title: "Plumbing Installation Personnel",
    body: "For installation-related tasks within their qualifications.",
  },
  {
    title: "Maintenance Plumbers",
    body: "For relevant ongoing maintenance requirements.",
  },
  {
    title: "Field-Service Plumbing Technicians",
    body: "For location-based service assignments.",
  },
  {
    title: "Junior Plumbing Assistants",
    body: "For supervised support tasks.",
  },
  {
    title: "Plumbing Service Coordinators",
    body: "For relevant scheduling and operational support.",
  },
] as const;

const useCases = [
  {
    title: "Home-Service Marketplaces",
    body: "Professional requirements across service zones.",
  },
  {
    title: "Maintenance Businesses",
    body: "Recruitment for residential or commercial maintenance operations.",
  },
  {
    title: "Plumbing Contractors",
    body: "Hiring for relevant installation and repair work.",
  },
  {
    title: "Property Service Companies",
    body: "Location-specific maintenance workforce requirements.",
  },
  {
    title: "New City Expansion",
    body: "Planning professional requirements for additional markets.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the trade requirement.",
    body: "Describe the plumbing responsibilities.",
  },
  {
    n: "02",
    title: "Confirm experience and skills.",
    body: "Specify relevant qualifications and practical expectations.",
  },
  {
    n: "03",
    title: "Identify locations.",
    body: "Share cities, areas and required headcount.",
  },
  {
    n: "04",
    title: "Explore candidate channels.",
    body: "GigKaro assesses suitable recruitment opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The employer verifies practical competence and suitability.",
  },
] as const;

const relatedLinks = [
  {
    label: "Home Services Professional Hiring",
    href: "/home-services-professional-hiring/",
  },
  { label: "Electrician Recruitment", href: "/electrician-recruitment/" },
  {
    label: "Appliance Repair Technician Hiring",
    href: "/appliance-repair-technician-hiring/",
  },
  { label: "Carpenter Hiring", href: "/carpenter-hiring/" },
] as const;

export function PlumberHiringPage() {
  const [brief, setBrief] = useState({
    serviceCategory: "",
    city: "",
    areaPincode: "",
    headcount: "",
    experience: "",
    skills: "",
    engagement: "",
    joiningDate: "",
  });
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function applyBrief() {
    const eligibilityParts = [
      brief.experience ? `Experience: ${brief.experience}` : null,
      brief.skills.trim() ? `Essential skills: ${brief.skills.trim()}` : null,
      brief.engagement ? `Engagement: ${brief.engagement}` : null,
    ].filter(Boolean);

    setDraft({
      city: brief.city.trim(),
      areaPincode: brief.areaPincode.trim(),
      role: brief.serviceCategory,
      headcount: brief.headcount.trim(),
      joiningDate: brief.joiningDate,
      eligibility: eligibilityParts.join(" · "),
    });
    trackEmployerCta(
      SOURCE,
      "plumbing_workforce_builder_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="plb-page">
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

      <section className="plb-hero">
        <div className="container plb-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Plumber Hiring" }]} />
            <p className="eyebrow">PLUMBING SERVICE WORKFORCE</p>
            <h1>
              Every Service Booking Needs Someone Who Knows the Work.
            </h1>
            <p className="dss-lead">
              A customer can request plumbing assistance in seconds.
            </p>
            <p>
              But delivering the service depends on a professional with the
              relevant practical skills, tools and understanding of the job.
            </p>
            <p>
              For home-services businesses, plumbing recruitment is about more
              than finding someone with the right job title. It requires matching
              technical responsibilities with local operating requirements.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for plumbers
              and relevant plumbing service personnel.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_plumbers_for_business",
                    "#final-cta",
                  )
                }
              >
                Hire Plumbers for Your Business
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#categories"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_plumbing_workforce_categories",
                    "#categories",
                  )
                }
              >
                Explore Plumbing Workforce Categories
              </a>
            </div>
            <p className="dph-support-line">
              Local service requirements | Trade-specific hiring | Multi-location
              recruitment
            </p>
          </div>
          <div className="plb-hero-side">
            <figure className="plb-hero-visual plb-hero-visual--portrait">
              <img
                src="/images/hiring/plumber-hiring.jpg"
                alt="Indian plumbing professional working in a residential environment"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                Residential plumbing service work across local neighbourhoods.
              </figcaption>
            </figure>
            <aside
              className="plb-hero-panel"
              aria-label="Plumbing hiring requirement snapshot"
            >
              <p className="eyebrow">Requirement panel</p>
              <strong>Service type · area · headcount</strong>
              <dl>
                <div>
                  <dt>Service Type</dt>
                  <dd>Repair / installation / maintenance</dd>
                </div>
                <div>
                  <dt>Area</dt>
                  <dd>Neighborhood / operating zone</dd>
                </div>
                <div>
                  <dt>Headcount</dt>
                  <dd>Roles needed for the service zone</dd>
                </div>
              </dl>
              <p>
                Define service type, experience and operating area for your hiring brief.
              </p>
              <a
                className="button button-primary"
                href="#plumbing-builder"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "open_plumbing_builder",
                    "#plumbing-builder",
                  )
                }
              >
                Open workforce builder
                <ArrowRight size={15} aria-hidden />
              </a>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The service delivery challenge</p>
        <h2>A Plumbing Vacancy Is Not Just an Empty Position.</h2>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Skill variance</span>
            <p>Different plumbing services require different skills.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Service context</span>
            <p>
              A company handling routine household repairs may need
              professionals familiar with common fixtures and fittings. A
              maintenance business may require experience with larger plumbing
              systems. An installation-focused company may need people familiar
              with particular materials, equipment or building conditions.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            These requirements should be defined before recruitment begins. A
            broad job title alone does not establish competence.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Workforce categories</p>
          <h2>Plumbing Professionals for Different Service Needs</h2>
          <p className="dph-section-intro">
            Employers should specify the skills, equipment familiarity and
            supervision required.
          </p>
          <div className="dss-role-grid">
            {categories.map((item) => (
              <article key={item.title}>
                <span className="icon-tile blue" aria-hidden>
                  <ShowerHead size={18} />
                </span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The hyperlocal requirement</p>
        <h2>The Service Area Matters as Much as the Trade.</h2>
        <p>
          Home-service businesses operate through neighborhoods and service
          zones. A plumber&apos;s reporting location, travel expectations and
          assigned service area can affect role suitability.
        </p>
        <p>
          GigKaro&apos;s pincode-level approach helps employers describe hiring
          requirements around actual operating locations.
        </p>
      </section>

      <section className="container section dph-block" id="plumbing-builder">
        <p className="eyebrow">Signature module</p>
        <h2>Plumbing Workforce Builder</h2>
        <p>
          Capture service type, experience and operating area before submitting
          the full employer enquiry.
        </p>
        <div className="dss-brief panel plb-builder">
          <div className="dss-brief-copy">
            <h3>
              <ClipboardList size={18} aria-hidden /> Trade-specific hiring
              brief
            </h3>
            <p>
              Service type and experience first — then location and headcount.
            </p>
          </div>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="plb-category">Plumbing service category</label>
              <select
                id="plb-category"
                value={brief.serviceCategory}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    serviceCategory: e.target.value,
                  }))
                }
              >
                <option value="">Select category</option>
                {plumberRoleOptions.map((role) => (
                  <option key={role} value={role}>
                    {role}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="plb-experience">Experience expectations</label>
              <select
                id="plb-experience"
                value={brief.experience}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    experience: e.target.value,
                  }))
                }
              >
                <option value="">Select experience</option>
                {plumberExperienceOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="plb-city">City</label>
              <input
                id="plb-city"
                value={brief.city}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, city: e.target.value }))
                }
                placeholder="e.g. Hyderabad"
              />
            </div>
            <div className="form-field">
              <label htmlFor="plb-area">Service area</label>
              <input
                id="plb-area"
                value={brief.areaPincode}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    areaPincode: e.target.value,
                  }))
                }
                placeholder="e.g. Gachibowli / 500032"
              />
            </div>
            <div className="form-field">
              <label htmlFor="plb-count">Required headcount</label>
              <input
                id="plb-count"
                type="number"
                min={1}
                max={10000}
                value={brief.headcount}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, headcount: e.target.value }))
                }
                placeholder="e.g. 6"
              />
            </div>
            <div className="form-field">
              <label htmlFor="plb-engagement">Engagement model</label>
              <select
                id="plb-engagement"
                value={brief.engagement}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    engagement: e.target.value,
                  }))
                }
              >
                <option value="">Select engagement</option>
                {plumberEngagementOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="plb-joining">Expected joining date</label>
              <input
                id="plb-joining"
                type="date"
                value={brief.joiningDate}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    joiningDate: e.target.value,
                  }))
                }
              />
            </div>
            <div className="form-field form-field-full">
              <label htmlFor="plb-skills">Essential skills</label>
              <textarea
                id="plb-skills"
                value={brief.skills}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, skills: e.target.value }))
                }
                placeholder="Fixtures, fittings, materials, tools, supervision notes"
              />
            </div>
          </div>
          <button
            type="button"
            className="button button-primary"
            onClick={applyBrief}
          >
            Continue to enquiry form
            <ArrowRight size={16} aria-hidden />
          </button>
        </div>
      </section>

      <section className="dss-scenarios-band">
        <div className="container section dph-block">
          <p className="eyebrow">Business use cases</p>
          <h2>Recruitment for Different Plumbing Service Models</h2>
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
          <h2>From Plumbing Requirement to Employer Evaluation</h2>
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
                "share_plumber_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Plumber Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>
          Local Recruitment for Service Businesses That Operate on the Ground.
        </h2>
        <ul className="dph-point-list">
          <li>
            GigKaro focuses on frontline and gig workforce requirements. For
            plumbing businesses, this means recruitment discussions built around
            the actual trade, operating location and hiring need.
          </li>
          <li>
            The objective is to support suitable candidate sourcing through
            relevant local channels.
          </li>
          <li>
            GigKaro should not be presented as certifying plumbers, managing
            customer services or guaranteeing professional availability.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {plumberHiringFaqs.map((item) => (
            <details key={item.question} name="plb-faq">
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
              Your Next Service Area Needs the Right Plumbing Professionals.
            </h2>
            <p>
              Share the trade requirements and locations where your business
              needs people.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for confirming
              professional suitability unless otherwise agreed.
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
            id="plumber-hiring-form"
            sourcePage={SOURCE}
            roleOptions={plumberRoleOptions}
            submitLabel="Start Plumber Recruitment"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need plumbers for your network?</strong>
          <small>Share trade, area and headcount</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_plumber_cta", "#final-cta")
          }
        >
          Hire Plumbers
        </a>
      </div>
    </article>
  );
}
