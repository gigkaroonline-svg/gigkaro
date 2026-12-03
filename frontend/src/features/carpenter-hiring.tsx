"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  Hammer,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  carpenterEngagementOptions,
  carpenterExperienceOptions,
  carpenterHiringFaqs,
  carpenterHiringPath,
  carpenterRoleOptions,
  carpenterToolOptions,
} from "@/data/carpenter-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = carpenterHiringPath;

const categories = [
  {
    title: "Furniture Assembly Professionals",
    body: "For relevant assembly and installation work.",
  },
  {
    title: "Residential Service Carpenters",
    body: "For household repair and maintenance tasks.",
  },
  {
    title: "Modular Furniture Installers",
    body: "For appropriate modular furniture installation requirements.",
  },
  {
    title: "Woodwork Repair Personnel",
    body: "For relevant furniture and fixture repair work.",
  },
  {
    title: "Carpentry Assistants",
    body: "For supervised support activities.",
  },
  {
    title: "Installation Support Personnel",
    body: "For relevant field-service coordination and assistance.",
  },
] as const;

const craftItems = [
  "Type of carpentry work.",
  "Required tools and equipment familiarity.",
  "Relevant experience.",
  "Work environment.",
  "Service area.",
  "Number of professionals.",
  "Compensation and engagement model.",
  "Expected joining date.",
] as const;

const useCases = [
  {
    title: "Furniture Installation Businesses",
    body: "Recruitment for assembly and installation requirements.",
  },
  {
    title: "Home-Services Marketplaces",
    body: "Local carpentry professional hiring.",
  },
  {
    title: "Interior Service Providers",
    body: "Relevant installation and finishing workforce needs.",
  },
  {
    title: "Property Maintenance Businesses",
    body: "Carpentry repair and maintenance roles.",
  },
  {
    title: "Multi-City Service Expansion",
    body: "Location-specific professional recruitment.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the carpentry work.",
    body: "Describe service responsibilities.",
  },
  {
    n: "02",
    title: "Specify skills and experience.",
    body: "Clarify practical requirements.",
  },
  {
    n: "03",
    title: "Identify locations.",
    body: "Share service areas and headcount.",
  },
  {
    n: "04",
    title: "Explore candidate channels.",
    body: "GigKaro assesses suitable recruitment opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The employer confirms workmanship and suitability.",
  },
] as const;

const relatedLinks = [
  {
    label: "Home Services Professional Hiring",
    href: "/home-services-professional-hiring/",
  },
  {
    label: "Home Maintenance Workforce",
    href: "/home-maintenance-workforce/",
  },
  {
    label: "Appliance Repair Technician Hiring",
    href: "/appliance-repair-technician-hiring/",
  },
  { label: "Plumber Hiring", href: "/plumber-hiring/" },
] as const;

export function CarpenterHiringPage() {
  const [brief, setBrief] = useState({
    serviceType: "",
    tools: "",
    experience: "",
    city: "",
    areaPincode: "",
    headcount: "",
    engagement: "",
    joiningDate: "",
    skills: "",
  });
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function applyBrief() {
    const eligibilityParts = [
      brief.tools ? `Tools: ${brief.tools}` : null,
      brief.experience ? `Experience: ${brief.experience}` : null,
      brief.engagement ? `Engagement: ${brief.engagement}` : null,
      brief.skills.trim() || null,
    ].filter(Boolean);

    setDraft({
      city: brief.city.trim(),
      areaPincode: brief.areaPincode.trim(),
      role: brief.serviceType,
      headcount: brief.headcount.trim(),
      joiningDate: brief.joiningDate,
      eligibility: eligibilityParts.join(" · "),
    });
    trackEmployerCta(SOURCE, "carpentry_hiring_brief_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="crp-page">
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

      <section className="crp-hero">
        <div className="container crp-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Carpenter Hiring" }]} />
            <p className="eyebrow">CARPENTRY &amp; FURNITURE SERVICE WORKFORCE</p>
            <h1>Great Workmanship Begins With the Right Craftsperson.</h1>
            <p className="dss-lead">
              A customer may book a furniture installation or repair service
              through a digital platform.
            </p>
            <p>
              But the result depends on someone with the practical skills to
              complete the work.
            </p>
            <p>
              For home-services businesses, carpentry recruitment must account
              for the type of work, tools, experience and service location.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for
              carpenters and relevant furniture service personnel.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(SOURCE, "hire_carpenters", "#final-cta")
                }
              >
                Hire Carpenters
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#categories"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_carpentry_roles",
                    "#categories",
                  )
                }
              >
                Explore Carpentry Roles
              </a>
            </div>
          </div>
          <div className="crp-hero-side">
            <figure className="crp-hero-visual crp-hero-visual--portrait">
              <img
                src="/images/hiring/carpenter-hiring.jpg"
                alt="Indian carpenter working with tools in a professional furniture or residential setting"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                Craftsmanship and tools in a home-services context — not generic
                construction stock.
              </figcaption>
            </figure>
            <aside
              className="crp-hero-panel"
              aria-label="Craft-focused hiring snapshot"
            >
              <p className="eyebrow">Craft brief</p>
              <strong>Work type · tools · area</strong>
              <dl>
                <div>
                  <dt>Work</dt>
                  <dd>Assembly / repair / installation</dd>
                </div>
                <div>
                  <dt>Tools</dt>
                  <dd>Hand tools / power tools / fittings</dd>
                </div>
                <div>
                  <dt>Area</dt>
                  <dd>Neighborhood service zone</dd>
                </div>
              </dl>
              <a
                className="button button-primary"
                href="#carpentry-brief"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "open_carpentry_brief",
                    "#carpentry-brief",
                  )
                }
              >
                Open hiring brief
                <ArrowRight size={15} aria-hidden />
              </a>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The skill matching challenge</p>
        <h2>Not Every Carpenter Performs the Same Work.</h2>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Skill variance</span>
            <p>Carpentry requirements can vary significantly.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Work context</span>
            <p>
              A furniture assembly business may need professionals familiar with
              modular products. A maintenance service may require repair and
              adjustment skills. An installation company may need experience
              with fittings, fixtures and on-site assembly.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Employers should describe the actual tasks rather than assume that
            one job title covers every specialization.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Carpentry workforce categories</p>
          <h2>Recruitment for Different Carpentry Services</h2>
          <p className="dph-section-intro">
            Employers should confirm tool proficiency, experience and safety
            requirements.
          </p>
          <div className="dss-role-grid">
            {categories.map((item) => (
              <article key={item.title}>
                <span className="icon-tile blue" aria-hidden>
                  <Hammer size={18} />
                </span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="crp-craft-band">
        <div className="container section dph-block">
          <p className="eyebrow">Define the craft requirement</p>
          <h2>Hire for the Work, Not Just the Title.</h2>
          <p>
            Where necessary, employers should assess practical workmanship
            before selection.
          </p>
          <ul className="pph-checklist">
            {craftItems.map((item) => (
              <li key={item}>{item}</li>
            ))}
          </ul>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Location-based service networks</p>
        <h2>Local Professionals Power Local Installations.</h2>
        <p>
          Furniture installation and home repair services often operate across
          neighborhoods. A professional&apos;s reporting location and travel
          requirements can affect suitability.
        </p>
        <p>
          GigKaro&apos;s hyperlocal recruitment approach helps employers define
          the areas where carpentry professionals are required.
        </p>
      </section>

      <section className="container section dph-block" id="carpentry-brief">
        <p className="eyebrow">Signature module</p>
        <h2>Carpentry Hiring Brief</h2>
        <p>
          Select service type, skills, location, headcount and joining schedule
          before submitting the full enquiry.
        </p>
        <div className="dss-brief panel crp-builder">
          <div className="dss-brief-copy">
            <h3>
              <ClipboardList size={18} aria-hidden /> Craft-specific hiring
              brief
            </h3>
            <p>
              Work category, experience and tools first — then location and headcount.
            </p>
          </div>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="crp-type">Service type</label>
              <select
                id="crp-type"
                value={brief.serviceType}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    serviceType: e.target.value,
                  }))
                }
              >
                <option value="">Select service type</option>
                {carpenterRoleOptions.map((role) => (
                  <option key={role} value={role}>
                    {role}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="crp-tools">Tools / equipment familiarity</label>
              <select
                id="crp-tools"
                value={brief.tools}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, tools: e.target.value }))
                }
              >
                <option value="">Select tools</option>
                {carpenterToolOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="crp-experience">Experience</label>
              <select
                id="crp-experience"
                value={brief.experience}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    experience: e.target.value,
                  }))
                }
              >
                <option value="">Select experience</option>
                {carpenterExperienceOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="crp-engagement">Engagement model</label>
              <select
                id="crp-engagement"
                value={brief.engagement}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    engagement: e.target.value,
                  }))
                }
              >
                <option value="">Select engagement</option>
                {carpenterEngagementOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="crp-city">City</label>
              <input
                id="crp-city"
                value={brief.city}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, city: e.target.value }))
                }
                placeholder="e.g. Bengaluru"
              />
            </div>
            <div className="form-field">
              <label htmlFor="crp-area">Service area</label>
              <input
                id="crp-area"
                value={brief.areaPincode}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    areaPincode: e.target.value,
                  }))
                }
                placeholder="e.g. Whitefield / 560066"
              />
            </div>
            <div className="form-field">
              <label htmlFor="crp-count">Number of professionals</label>
              <input
                id="crp-count"
                type="number"
                min={1}
                max={10000}
                value={brief.headcount}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, headcount: e.target.value }))
                }
                placeholder="e.g. 4"
              />
            </div>
            <div className="form-field">
              <label htmlFor="crp-joining">Expected joining date</label>
              <input
                id="crp-joining"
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
              <label htmlFor="crp-skills">Skills or work environment notes</label>
              <textarea
                id="crp-skills"
                value={brief.skills}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, skills: e.target.value }))
                }
                placeholder="Modular fittings, on-site assembly, safety notes"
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
          <h2>Where Carpenter Recruitment Fits</h2>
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
          <h2>From Craft Brief to Employer Evaluation</h2>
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
                "share_carpenter_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Carpenter Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Hyperlocal Recruitment for Skilled Trade Requirements.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro helps businesses frame carpentry recruitment around actual
            service categories and operating areas.
          </li>
          <li>
            The objective is to support local workforce sourcing for clearly
            defined trade requirements.
          </li>
          <li>
            GigKaro should not claim to certify craftsmanship, supply tools or
            guarantee completed installation quality.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {carpenterHiringFaqs.map((item) => (
            <details key={item.question} name="crp-faq">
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
            <h2>Your Next Installation Needs the Right Hands.</h2>
            <p>
              Share your carpentry requirements and operating locations with
              GigKaro.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for verifying
              workmanship and suitability unless otherwise agreed.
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
            id="carpenter-hiring-form"
            sourcePage={SOURCE}
            roleOptions={carpenterRoleOptions}
            submitLabel="Start Carpenter Recruitment"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need carpenters?</strong>
          <small>Share craft type and service area</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_carpenter_cta", "#final-cta")
          }
        >
          Hire Carpenters
        </a>
      </div>
    </article>
  );
}
