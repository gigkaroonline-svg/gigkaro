"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  ShieldAlert,
  Bug,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  pestControlQualificationOptions,
  pestControlRoleOptions,
  pestControlScheduleOptions,
  pestControlTechnicianHiringFaqs,
  pestControlTechnicianHiringPath,
} from "@/data/pest-control-technician-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = pestControlTechnicianHiringPath;

const categories = [
  {
    title: "Pest Control Service Technicians",
    body: "For relevant service activities within their qualifications.",
  },
  {
    title: "Inspection and Monitoring Personnel",
    body: "For appropriate inspection and reporting tasks.",
  },
  {
    title: "Treatment Support Personnel",
    body: "For authorized and supervised treatment support work.",
  },
  {
    title: "Field-Service Assistants",
    body: "For relevant operational assistance.",
  },
  {
    title: "Service Coordination Personnel",
    body: "For scheduling and administrative support.",
  },
  {
    title: "Facility Pest Management Support",
    body: "For suitable facility-based service requirements.",
  },
] as const;

const safetyItems = [
  "Service responsibilities.",
  "Relevant experience.",
  "Mandatory training.",
  "Applicable certifications or authorizations.",
  "Equipment familiarity.",
  "Chemical handling requirements where relevant.",
  "Protective equipment and safety procedures.",
  "Service area.",
  "Headcount and joining schedule.",
] as const;

const useCases = [
  {
    title: "Residential Pest Management Companies",
    body: "Recruitment for relevant home-service operations.",
  },
  {
    title: "Commercial Pest Control Providers",
    body: "Hiring for qualified commercial service roles.",
  },
  {
    title: "Facility Management Businesses",
    body: "Relevant pest management workforce requirements.",
  },
  {
    title: "Regional Service Expansion",
    body: "Location-specific recruitment for new operating areas.",
  },
  {
    title: "Replacement Hiring",
    body: "Recruitment for existing vacancies.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the service role.",
    body: "Clarify technical responsibilities.",
  },
  {
    n: "02",
    title: "Confirm eligibility.",
    body: "Specify qualifications, training and authorization.",
  },
  {
    n: "03",
    title: "Identify locations.",
    body: "Share operating areas and required headcount.",
  },
  {
    n: "04",
    title: "Explore recruitment channels.",
    body: "GigKaro assesses relevant candidate sourcing opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer verification.",
    body: "The employer confirms technical and legal suitability.",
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
    label: "Home Cleaning Staff Hiring",
    href: "/home-cleaning-staff-hiring/",
  },
  {
    label: "Appliance Repair Technician Hiring",
    href: "/appliance-repair-technician-hiring/",
  },
] as const;

export function PestControlTechnicianHiringPage() {
  const [brief, setBrief] = useState({
    serviceCategory: "",
    qualification: "",
    city: "",
    areaPincode: "",
    headcount: "",
    schedule: "",
    joiningDate: "",
    safetyNotes: "",
  });
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function applyBrief() {
    const eligibilityParts = [
      brief.qualification
        ? `Qualification / training: ${brief.qualification}`
        : null,
      brief.schedule ? `Schedule: ${brief.schedule}` : null,
      brief.safetyNotes.trim()
        ? `Safety / eligibility: ${brief.safetyNotes.trim()}`
        : null,
    ].filter(Boolean);

    setDraft({
      city: brief.city.trim(),
      areaPincode: brief.areaPincode.trim(),
      role: brief.serviceCategory,
      headcount: brief.headcount.trim(),
      shiftSchedule: brief.schedule,
      joiningDate: brief.joiningDate,
      eligibility: eligibilityParts.join(" · "),
    });
    trackEmployerCta(
      SOURCE,
      "pest_management_workforce_builder_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="pct-page">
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

      <section className="pct-hero">
        <div className="container pct-hero-grid">
          <div>
            <Breadcrumb
              items={[{ label: "Pest Control Technician Hiring" }]}
            />
            <p className="eyebrow">PEST MANAGEMENT SERVICE WORKFORCE</p>
            <h1>
              Specialized Services Need Professionals Who Understand the
              Responsibility.
            </h1>
            <p className="dss-lead">
              Pest management involves more than arriving at a service location.
            </p>
            <p>
              Depending on the work, it can require knowledge of treatment
              procedures, equipment, chemical handling and safety requirements.
            </p>
            <p>
              For businesses recruiting pest control personnel, technical
              eligibility and responsible work practices are essential.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps employers explore local recruitment for relevant
              pest management service roles.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_pest_control_technicians",
                    "#final-cta",
                  )
                }
              >
                Hire Pest Control Technicians
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#pest-builder"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "define_service_requirements",
                    "#pest-builder",
                  )
                }
              >
                Define Service Requirements
              </a>
            </div>
          </div>
          <div className="pct-hero-side">
            <figure className="pct-hero-visual pct-hero-visual--portrait">
              <img
                src="/images/hiring/pest-control-technician-hiring.jpg"
                alt="Professional pest management technician in appropriate protective equipment"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                Professional protective equipment context — unsafe chemical
                handling is not shown.
              </figcaption>
            </figure>
            <aside
              className="pct-hero-panel"
              aria-label="Qualification-led hiring requirement panel"
            >
              <p className="eyebrow">Hiring brief</p>
              <strong>Qualification · safety · area</strong>
              <p>
                Lead with training and authorization before headcount. This
                panel does not claim live technician supply.
              </p>
              <a
                className="button button-primary"
                href="#pest-builder"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "open_pest_workforce_builder",
                    "#pest-builder",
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
        <p className="eyebrow">The recruitment challenge</p>
        <h2>
          Pest Control Hiring Requires More Than General Field Experience.
        </h2>
        <p>
          Pest management businesses may offer different types of services. Some
          roles involve inspection and monitoring. Others may involve treatment
          activities requiring specific training, equipment and authorization.
        </p>
        <aside className="dph-callout">
          <p>
            Employers should define the work and applicable safety requirements
            before recruiting. Candidates must not be assigned hazardous tasks
            without appropriate qualifications, training and supervision.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Workforce categories</p>
          <h2>Recruitment Across Pest Management Operations</h2>
          <p className="dph-section-intro">
            Actual responsibilities must reflect applicable safety and
            regulatory requirements.
          </p>
          <div className="dss-role-grid">
            {categories.map((item) => (
              <article key={item.title}>
                <span className="icon-tile blue" aria-hidden>
                  <Bug size={18} />
                </span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="pct-safety-band">
        <div className="container section dph-block">
          <p className="eyebrow">Safety and eligibility</p>
          <h2>Responsible Recruitment Starts With Clear Requirements.</h2>
          <p>Employers should define:</p>
          <ul className="pph-checklist">
            {safetyItems.map((item) => (
              <li key={item}>{item}</li>
            ))}
          </ul>
          <aside className="dph-callout pct-safety-callout">
            <p>
              <ShieldAlert size={18} aria-hidden /> The employer remains
              responsible for ensuring legal compliance and safe work practices.
            </p>
          </aside>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Local service operations</p>
        <h2>Service Coverage Depends on People in the Right Locations.</h2>
        <p>
          Pest management businesses may operate across multiple neighborhoods,
          commercial facilities or cities. Recruitment requirements should
          identify the reporting location, service area and technical
          responsibilities.
        </p>
        <p>
          GigKaro&apos;s hyperlocal approach helps employers describe these
          requirements clearly.
        </p>
      </section>

      <section className="container section dph-block" id="pest-builder">
        <p className="eyebrow">Signature module</p>
        <h2>Pest Management Workforce Builder</h2>
        <p>
          Qualification and safety requirements are explicit fields before the
          full employer enquiry.
        </p>
        <div className="dss-brief panel pct-builder">
          <div className="dss-brief-copy">
            <h3>
              <ClipboardList size={18} aria-hidden /> Safety-led hiring brief
            </h3>
            <p>
              Training and authorization first — capture eligibility before headcount.
            </p>
          </div>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="pct-category">Service category</label>
              <select
                id="pct-category"
                value={brief.serviceCategory}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    serviceCategory: e.target.value,
                  }))
                }
              >
                <option value="">Select category</option>
                {pestControlRoleOptions.map((role) => (
                  <option key={role} value={role}>
                    {role}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="pct-qual">
                Qualification or training requirements
              </label>
              <select
                id="pct-qual"
                value={brief.qualification}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    qualification: e.target.value,
                  }))
                }
              >
                <option value="">Select qualification</option>
                {pestControlQualificationOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="pct-city">Operating location / city</label>
              <input
                id="pct-city"
                value={brief.city}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, city: e.target.value }))
                }
                placeholder="e.g. Delhi NCR"
              />
            </div>
            <div className="form-field">
              <label htmlFor="pct-area">Service area</label>
              <input
                id="pct-area"
                value={brief.areaPincode}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    areaPincode: e.target.value,
                  }))
                }
                placeholder="e.g. Noida Sector 62 / 201301"
              />
            </div>
            <div className="form-field">
              <label htmlFor="pct-count">Number of personnel</label>
              <input
                id="pct-count"
                type="number"
                min={1}
                max={10000}
                value={brief.headcount}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, headcount: e.target.value }))
                }
                placeholder="e.g. 8"
              />
            </div>
            <div className="form-field">
              <label htmlFor="pct-schedule">Work schedule</label>
              <select
                id="pct-schedule"
                value={brief.schedule}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    schedule: e.target.value,
                  }))
                }
              >
                <option value="">Select schedule</option>
                {pestControlScheduleOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="pct-joining">Expected joining date</label>
              <input
                id="pct-joining"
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
              <label htmlFor="pct-safety">
                Safety procedures, PPE or chemical-handling notes
              </label>
              <textarea
                id="pct-safety"
                value={brief.safetyNotes}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    safetyNotes: e.target.value,
                  }))
                }
                placeholder="PPE, authorization, treatment scope, supervision notes"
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
          <h2>Where Pest Control Recruitment Fits</h2>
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
          <h2>From Service Role to Employer Verification</h2>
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
                "share_pest_control_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Pest Control Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Local Recruitment for Specialized Service Operations.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro focuses on frontline workforce recruitment organized around
            actual operating locations. For pest management businesses, the
            role&apos;s technical and safety requirements are essential parts of
            the hiring brief.
          </li>
          <li>
            The objective is to support relevant candidate sourcing discussions
            without substituting for employer qualification checks.
          </li>
          <li>
            GigKaro should not be presented as certifying pest control
            technicians or guaranteeing treatment outcomes.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {pestControlTechnicianHiringFaqs.map((item) => (
            <details key={item.question} name="pct-faq">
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
              Build the Qualified Workforce Behind Your Pest Management
              Services.
            </h2>
            <p>
              Tell GigKaro what roles you need and where the work will take
              place.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for legal compliance
              and safe work practices unless otherwise agreed.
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
            id="pest-control-technician-hiring-form"
            sourcePage={SOURCE}
            roleOptions={pestControlRoleOptions}
            submitLabel="Start Pest Control Recruitment"
            draft={draft}
            extraFields={["eligibility", "shiftSchedule"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need pest control technicians?</strong>
          <small>Share qualifications and service area</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_pest_control_cta", "#final-cta")
          }
        >
          Hire Technicians
        </a>
      </div>
    </article>
  );
}
