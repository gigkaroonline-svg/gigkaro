"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  IdCard,
  ShieldAlert,
  Zap,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  electricianQualificationOptions,
  electricianRecruitmentFaqs,
  electricianRecruitmentPath,
  electricianRoleOptions,
  electricianWorkEnvironmentOptions,
} from "@/data/electrician-recruitment";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = electricianRecruitmentPath;

const categories = [
  {
    title: "Residential Electricians",
    body: "For appropriate household electrical service responsibilities.",
  },
  {
    title: "Electrical Maintenance Technicians",
    body: "For relevant maintenance activities within their qualifications.",
  },
  {
    title: "Electrical Installation Personnel",
    body: "For installation-related work requiring appropriate competence.",
  },
  {
    title: "Field-Service Electricians",
    body: "For location-based service requirements.",
  },
  {
    title: "Junior Electrical Assistants",
    body: "For supervised support work where permitted.",
  },
  {
    title: "Electrical Service Coordinators",
    body: "For relevant scheduling and administrative activities.",
  },
] as const;

const eligibilityItems = [
  "Electrical tasks and responsibilities.",
  "Required qualifications.",
  "Experience expectations.",
  "Applicable licenses or authorizations.",
  "Work environment.",
  "Safety and training requirements.",
  "Service area or reporting location.",
  "Compensation and engagement terms.",
  "Expected joining date.",
] as const;

const useCases = [
  {
    title: "Home-Services Marketplaces",
    body: "Recruitment for relevant residential electrical services.",
  },
  {
    title: "Electrical Contractors",
    body: "Hiring requirements for qualified electrical personnel.",
  },
  {
    title: "Facility Management Companies",
    body: "Recruitment for maintenance-related roles.",
  },
  {
    title: "Property Maintenance Businesses",
    body: "Location-specific electrical workforce needs.",
  },
  {
    title: "Multi-City Service Networks",
    body: "Separate requirements across operating areas.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the work.",
    body: "Describe the electrical responsibilities.",
  },
  {
    n: "02",
    title: "Confirm eligibility.",
    body: "Specify qualifications, experience and authorization.",
  },
  {
    n: "03",
    title: "Identify locations.",
    body: "Share operating areas and headcount.",
  },
  {
    n: "04",
    title: "Explore recruitment channels.",
    body: "GigKaro assesses relevant candidate sourcing opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer verification.",
    body: "The employer completes technical and statutory checks.",
  },
] as const;

const relatedLinks = [
  {
    label: "Home Services Professional Hiring",
    href: "/home-services-professional-hiring/",
  },
  { label: "AC Technician Hiring", href: "/ac-technician-hiring/" },
  { label: "Plumber Hiring", href: "/plumber-hiring/" },
  {
    label: "Home Cleaning Staff Hiring",
    href: "/home-cleaning-staff-hiring/",
  },
] as const;

export function ElectricianRecruitmentPage() {
  const [brief, setBrief] = useState({
    city: "",
    areaPincode: "",
    role: "",
    headcount: "",
    qualification: "",
    experience: "",
    workEnvironment: "",
    joiningDate: "",
    eligibility: "",
  });
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function applyBrief() {
    const eligibilityParts = [
      brief.qualification
        ? `Qualification / authorization: ${brief.qualification}`
        : null,
      brief.experience ? `Experience: ${brief.experience}` : null,
      brief.workEnvironment
        ? `Work environment: ${brief.workEnvironment}`
        : null,
      brief.eligibility.trim() || null,
    ].filter(Boolean);

    setDraft({
      city: brief.city.trim(),
      areaPincode: brief.areaPincode.trim(),
      role: brief.role,
      headcount: brief.headcount.trim(),
      joiningDate: brief.joiningDate,
      eligibility: eligibilityParts.join(" · "),
    });
    trackEmployerCta(
      SOURCE,
      "electrical_workforce_builder_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="elc-page">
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

      <section className="elc-hero">
        <div className="container elc-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Electrician Recruitment" }]} />
            <p className="eyebrow">ELECTRICAL SERVICES WORKFORCE</p>
            <h1>
              Electrical Work Needs More Than Availability. It Needs Competence.
            </h1>
            <p className="dss-lead">
              Electrical services depend on people who understand the work, the
              equipment and the safety requirements involved.
            </p>
            <p>
              Businesses recruiting electricians must distinguish between
              qualified technical responsibilities and supervised support work.
            </p>
            <p>
              Whether the requirement involves residential services, facility
              maintenance or field operations, recruitment should begin with
              clear technical eligibility.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps employers explore local recruitment for
              electricians and relevant electrical service personnel.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_qualified_electricians",
                    "#final-cta",
                  )
                }
              >
                Hire Qualified Electricians
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#electrical-builder"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "share_technical_requirements",
                    "#electrical-builder",
                  )
                }
              >
                Share Technical Requirements
              </a>
            </div>
          </div>
          <div className="elc-hero-side">
            <figure className="elc-hero-visual elc-hero-visual--portrait">
              <img
                src="/images/hiring/electrician-recruitment.jpg"
                alt="Indian electrician working safely in a professional residential or commercial environment"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                Licensed electrical service work in residential and commercial sites.
              </figcaption>
            </figure>
            <aside
              className="elc-hero-module"
              aria-label="Qualification-focused hiring brief"
            >
              <p className="eyebrow">Hiring brief</p>
              <strong>Qualification · authorization · area</strong>
              <p>
                Lead with technical eligibility before headcount. This panel
                does not claim live electrician supply.
              </p>
              <a
                className="button button-primary"
                href="#electrical-builder"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "open_electrical_builder",
                    "#electrical-builder",
                  )
                }
              >
                Open hiring builder
                <ArrowRight size={15} aria-hidden />
              </a>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The hiring problem</p>
        <h2>A Job Title Cannot Establish Electrical Competence.</h2>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Title ambiguity</span>
            <p>
              The term “electrician” may describe different responsibilities
              across businesses.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Context variance</span>
            <p>
              A residential service company may require professionals for
              defined household electrical tasks. A facility management company
              may need personnel familiar with commercial electrical systems. An
              industrial operation may require specialized qualifications and
              authorization.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            These roles should not be treated as interchangeable. Employers must
            establish the qualifications, experience and legal eligibility
            required for the actual work.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Electrical workforce categories</p>
          <h2>Hiring for Different Electrical Service Requirements</h2>
          <p className="dph-section-intro">
            Electrical work may be hazardous. Employers must ensure that workers
            are properly trained, authorized and supervised.
          </p>
          <div className="dss-role-grid">
            {categories.map((item) => (
              <article key={item.title}>
                <span className="icon-tile blue" aria-hidden>
                  <Zap size={18} />
                </span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="elc-safety-band">
        <div className="container section dph-block">
          <p className="eyebrow">Eligibility and safety</p>
          <h2>Recruitment Must Start With the Work Being Performed.</h2>
          <p>A clear electrician hiring brief should define:</p>
          <ul className="pph-checklist">
            {eligibilityItems.map((item) => (
              <li key={item}>{item}</li>
            ))}
          </ul>
          <aside className="dph-callout elc-safety-callout">
            <p>
              <ShieldAlert size={18} aria-hidden /> The employer must verify
              technical competence and compliance before assigning
              safety-sensitive work.
            </p>
          </aside>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Hyperlocal service requirements</p>
        <h2>A Service Network Is Built Across Real Locations.</h2>
        <p>
          Electrical service businesses may operate across several neighborhoods
          or cities. A recruitment requirement should specify the areas
          professionals will serve and whether travel is involved.
        </p>
        <p>
          GigKaro&apos;s pincode-level approach helps employers organize these
          location-specific requirements.
        </p>
      </section>

      <section className="container section dph-block" id="electrical-builder">
        <p className="eyebrow">Signature module</p>
        <h2>Electrical Workforce Requirement Builder</h2>
        <p>
          Make qualifications, authorizations and work environment prominent
          before submitting the full employer enquiry.
        </p>
        <div className="dss-brief panel elc-builder">
          <div className="dss-brief-copy">
            <h3>
              <IdCard size={18} aria-hidden /> Qualification-led hiring brief
            </h3>
            <p>
              Technical eligibility first — then location and headcount.
            </p>
          </div>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="elc-role">Electrical service category</label>
              <select
                id="elc-role"
                value={brief.role}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, role: e.target.value }))
                }
              >
                <option value="">Select category</option>
                {electricianRoleOptions.map((role) => (
                  <option key={role} value={role}>
                    {role}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="elc-qual">Qualification or authorization</label>
              <select
                id="elc-qual"
                value={brief.qualification}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    qualification: e.target.value,
                  }))
                }
              >
                <option value="">Select qualification</option>
                {electricianQualificationOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="elc-experience">Experience</label>
              <input
                id="elc-experience"
                value={brief.experience}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    experience: e.target.value,
                  }))
                }
                placeholder="e.g. 3+ years residential"
              />
            </div>
            <div className="form-field">
              <label htmlFor="elc-env">Work environment</label>
              <select
                id="elc-env"
                value={brief.workEnvironment}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    workEnvironment: e.target.value,
                  }))
                }
              >
                <option value="">Select environment</option>
                {electricianWorkEnvironmentOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="elc-city">City</label>
              <input
                id="elc-city"
                value={brief.city}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, city: e.target.value }))
                }
                placeholder="e.g. Pune"
              />
            </div>
            <div className="form-field">
              <label htmlFor="elc-area">Service area</label>
              <input
                id="elc-area"
                value={brief.areaPincode}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    areaPincode: e.target.value,
                  }))
                }
                placeholder="e.g. Baner / 411045"
              />
            </div>
            <div className="form-field">
              <label htmlFor="elc-count">Number of professionals</label>
              <input
                id="elc-count"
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
              <label htmlFor="elc-joining">Expected joining date</label>
              <input
                id="elc-joining"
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
              <label htmlFor="elc-eligibility">
                Engagement conditions or other eligibility
              </label>
              <textarea
                id="elc-eligibility"
                value={brief.eligibility}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    eligibility: e.target.value,
                  }))
                }
                placeholder="Safety training, travel, tools, compensation notes"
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
          <h2>Where Electrician Recruitment Fits</h2>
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
          <h2>From Electrical Requirement to Employer Verification</h2>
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
                "share_electrician_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Electrician Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Local Recruitment for Technical Service Networks.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro&apos;s frontline hiring focus allows businesses to describe
            electrician requirements in the context of actual service locations.
          </li>
          <li>
            The objective is to explore relevant recruitment opportunities for
            clearly defined technical roles.
          </li>
          <li>
            GigKaro should not be presented as licensing electricians,
            certifying technical competence or managing electrical service
            delivery.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {electricianRecruitmentFaqs.map((item) => (
            <details key={item.question} name="elc-faq">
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
              Your Service Network Needs the Right Electrical Professionals.
            </h2>
            <p>
              Share the qualifications, locations and hiring volumes your
              business requires.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for technical and
              statutory verification unless otherwise agreed.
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
            id="electrician-recruitment-form"
            sourcePage={SOURCE}
            roleOptions={electricianRoleOptions}
            submitLabel="Start Electrician Recruitment"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need qualified electricians?</strong>
          <small>Share eligibility and service area</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_electrician_cta", "#final-cta")
          }
        >
          Hire Electricians
        </a>
      </div>
    </article>
  );
}
