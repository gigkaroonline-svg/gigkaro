"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  Fan,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  acEquipmentOptions,
  acExperienceOptions,
  acTechnicianHiringFaqs,
  acTechnicianHiringPath,
  acTechnicianRoleOptions,
} from "@/data/ac-technician-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = acTechnicianHiringPath;

const categories = [
  {
    title: "AC Service Technicians",
    body: "For relevant inspection, cleaning and routine service activities.",
  },
  {
    title: "AC Installation Technicians",
    body: "For installation-related responsibilities requiring appropriate technical competence.",
  },
  {
    title: "AC Repair Technicians",
    body: "For fault diagnosis and repair work where qualified.",
  },
  {
    title: "HVAC Maintenance Personnel",
    body: "For relevant commercial or facility-based maintenance requirements.",
  },
  {
    title: "Junior Service Assistants",
    body: "For appropriately supervised support positions.",
  },
  {
    title: "Service Coordination Support",
    body: "For relevant scheduling and operational administration.",
  },
] as const;

const eligibilityItems = [
  "Equipment categories.",
  "Installation, servicing or repair responsibilities.",
  "Required technical qualifications.",
  "Relevant hands-on experience.",
  "Mandatory safety training.",
  "Applicable refrigerant-handling requirements.",
  "Service area or reporting location.",
  "Compensation and engagement conditions.",
  "Expected joining date.",
] as const;

const useCases = [
  {
    title: "Home-Services Platforms",
    body: "Professional recruitment for residential service networks.",
  },
  {
    title: "Appliance Service Companies",
    body: "Recruitment for relevant installation and maintenance operations.",
  },
  {
    title: "Facility Maintenance Businesses",
    body: "Technical hiring for commercial maintenance requirements.",
  },
  {
    title: "Regional Service Expansion",
    body: "Location-specific technician requirements for new markets.",
  },
  {
    title: "Replacement Hiring",
    body: "Recruitment for existing vacancies.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the technical role.",
    body: "Specify tasks, equipment and qualifications.",
  },
  {
    n: "02",
    title: "Share operating locations.",
    body: "Identify cities and service areas.",
  },
  {
    n: "03",
    title: "Confirm hiring conditions.",
    body: "Clarify headcount, experience and compensation.",
  },
  {
    n: "04",
    title: "Explore relevant candidate channels.",
    body: "GigKaro assesses suitable recruitment opportunities.",
  },
  {
    n: "05",
    title: "Conduct technical evaluation.",
    body: "The employer verifies competence, documentation and authorization.",
  },
] as const;

const relatedLinks = [
  {
    label: "Home Services Professional Hiring",
    href: "/home-services-professional-hiring/",
  },
  {
    label: "Appliance Repair Technician Hiring",
    href: "/appliance-repair-technician-hiring/",
  },
  { label: "Electrician Recruitment", href: "/electrician-recruitment/" },
  { label: "Plumber Hiring", href: "/plumber-hiring/" },
  {
    label: "Home Cleaning Staff Hiring",
    href: "/home-cleaning-staff-hiring/",
  },
] as const;

export function AcTechnicianHiringPage() {
  const [config, setConfig] = useState({
    city: "",
    areaPincode: "",
    role: "",
    headcount: "",
    equipment: "",
    experience: "",
    safetyTraining: "",
    joiningDate: "",
    eligibility: "",
  });
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function applyConfig() {
    const eligibilityParts = [
      config.equipment ? `Equipment: ${config.equipment}` : null,
      config.experience ? `Experience: ${config.experience}` : null,
      config.safetyTraining
        ? `Safety / refrigerant: ${config.safetyTraining}`
        : null,
      config.eligibility.trim() || null,
    ].filter(Boolean);

    setDraft({
      city: config.city.trim(),
      areaPincode: config.areaPincode.trim(),
      role: config.role,
      headcount: config.headcount.trim(),
      joiningDate: config.joiningDate,
      eligibility: eligibilityParts.join(" · "),
    });
    trackEmployerCta(
      SOURCE,
      "technician_requirement_configurator_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="act-page">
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

      <section className="act-hero">
        <div className="container act-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "AC Technician Hiring" }]} />
            <p className="eyebrow">AIR-CONDITIONING SERVICE WORKFORCE</p>
            <h1>Your Service Network Needs Technicians Who Know the Work.</h1>
            <p className="dss-lead">
              Air-conditioning service businesses depend on technicians who can
              perform the tasks required by the equipment and service
              environment.
            </p>
            <p>
              Recruitment needs may include installation support, routine
              servicing, maintenance or repair work. These responsibilities
              require different levels of technical competence.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for AC
              service technicians and relevant support positions.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(SOURCE, "hire_ac_technicians", "#final-cta")
                }
              >
                Hire AC Technicians
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#tech-config"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "define_technical_requirements",
                    "#tech-config",
                  )
                }
              >
                Define Your Technical Requirements
              </a>
            </div>
          </div>
          <div className="act-hero-side">
            <figure className="act-hero-visual act-hero-visual--portrait">
              <img
                src="/images/hiring/ac-technician-hiring.jpg"
                alt="Indian AC technician working on air-conditioning equipment in a residential or commercial setting with appropriate workplace safety practices"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                AC installation and service technicians on residential and commercial sites.
              </figcaption>
            </figure>
            <aside
              className="act-hero-module"
              aria-label="Compact technical eligibility panel"
            >
              <p className="eyebrow">Technical eligibility</p>
              <strong>Equipment · experience · area</strong>
              <p>
                Define service type and competence before submitting a full hiring brief.
              </p>
              <a
                className="button button-primary"
                href="#tech-config"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "open_technician_configurator",
                    "#tech-config",
                  )
                }
              >
                Open configurator
                <ArrowRight size={15} aria-hidden />
              </a>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The recruitment challenge</p>
        <h2>An AC Technician Is Not a Generic Field Worker.</h2>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Technical scope</span>
            <p>
              Air-conditioning systems involve electrical, mechanical and
              refrigerant-related work. A technician&apos;s suitability depends
              on the equipment, task and required competence.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Role depth</span>
            <p>
              A company recruiting for routine service support may have
              different requirements from one hiring experienced diagnostic and
              repair technicians.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Employers should define the actual responsibilities rather than
            using a broad job title. They should also establish the training,
            experience and authorization required for the position.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Technician categories</p>
          <h2>Recruitment for Different AC Service Roles</h2>
          <p className="dph-section-intro">
            Employers must ensure that technical tasks are assigned only to
            appropriately qualified and authorized personnel.
          </p>
          <div className="dss-role-grid">
            {categories.map((item) => (
              <article key={item.title}>
                <span className="icon-tile blue" aria-hidden>
                  <Fan size={18} />
                </span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Define the technical requirement</p>
        <h2>Better Recruitment Starts With Equipment and Experience.</h2>
        <p>Employers should specify:</p>
        <ul className="pph-checklist">
          {eligibilityItems.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
        <p>
          A candidate familiar with basic servicing should not automatically be
          treated as qualified for complex repair work.
        </p>
      </section>

      <section className="act-location-band">
        <div className="container section dph-block">
          <p className="eyebrow">Location-based service networks</p>
          <h2>Technicians Are Needed Where Services Are Delivered.</h2>
          <p>
            Home-service businesses often operate across neighborhoods rather
            than from a single fixed workplace.
          </p>
          <p>
            Recruitment requirements should identify the reporting location,
            service area and expected travel conditions. GigKaro&apos;s
            hyperlocal recruitment positioning supports this location-specific
            approach.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="tech-config">
        <p className="eyebrow">Signature module</p>
        <h2>Technician Requirement Configurator</h2>
        <p>
          Select service type, equipment category, experience requirement,
          operating area and headcount before the full enquiry.
        </p>
        <div className="dss-brief panel act-config">
          <div className="dss-brief-copy">
            <h3>
              <ClipboardList size={18} aria-hidden /> Technical requirement
              brief
            </h3>
            <p>
              Explicit equipment and experience fields for AC technician hiring.
            </p>
          </div>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="act-city">City</label>
              <input
                id="act-city"
                value={config.city}
                onChange={(e) =>
                  setConfig((prev) => ({ ...prev, city: e.target.value }))
                }
                placeholder="e.g. Chennai"
              />
            </div>
            <div className="form-field">
              <label htmlFor="act-area">Service area / reporting location</label>
              <input
                id="act-area"
                value={config.areaPincode}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    areaPincode: e.target.value,
                  }))
                }
                placeholder="e.g. T Nagar / 600017"
              />
            </div>
            <div className="form-field">
              <label htmlFor="act-role">Service type</label>
              <select
                id="act-role"
                value={config.role}
                onChange={(e) =>
                  setConfig((prev) => ({ ...prev, role: e.target.value }))
                }
              >
                <option value="">Select service type</option>
                {acTechnicianRoleOptions.map((role) => (
                  <option key={role} value={role}>
                    {role}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="act-count">Number of technicians</label>
              <input
                id="act-count"
                type="number"
                min={1}
                max={10000}
                value={config.headcount}
                onChange={(e) =>
                  setConfig((prev) => ({ ...prev, headcount: e.target.value }))
                }
                placeholder="e.g. 6"
              />
            </div>
            <div className="form-field">
              <label htmlFor="act-equipment">Equipment category</label>
              <select
                id="act-equipment"
                value={config.equipment}
                onChange={(e) =>
                  setConfig((prev) => ({ ...prev, equipment: e.target.value }))
                }
              >
                <option value="">Select equipment</option>
                {acEquipmentOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="act-experience">Experience requirement</label>
              <select
                id="act-experience"
                value={config.experience}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    experience: e.target.value,
                  }))
                }
              >
                <option value="">Select experience</option>
                {acExperienceOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="act-safety">
                Safety / refrigerant handling
              </label>
              <input
                id="act-safety"
                value={config.safetyTraining}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    safetyTraining: e.target.value,
                  }))
                }
                placeholder="Training or authorization notes"
              />
            </div>
            <div className="form-field">
              <label htmlFor="act-joining">Expected joining date</label>
              <input
                id="act-joining"
                type="date"
                value={config.joiningDate}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    joiningDate: e.target.value,
                  }))
                }
              />
            </div>
            <div className="form-field form-field-full">
              <label htmlFor="act-eligibility">
                Additional technical eligibility
              </label>
              <textarea
                id="act-eligibility"
                value={config.eligibility}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    eligibility: e.target.value,
                  }))
                }
                placeholder="Qualifications, tools, brand experience, travel conditions"
              />
            </div>
          </div>
          <button
            type="button"
            className="button button-primary"
            onClick={applyConfig}
          >
            Continue to enquiry form
            <ArrowRight size={16} aria-hidden />
          </button>
        </div>
      </section>

      <section className="dss-scenarios-band">
        <div className="container section dph-block">
          <p className="eyebrow">Business use cases</p>
          <h2>Where AC Technician Recruitment Fits</h2>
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
          <p className="eyebrow">The GigKaro approach</p>
          <h2>From Technical Role to Employer Evaluation</h2>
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
                "share_ac_technician_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your AC Technician Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Hyperlocal Recruitment for Skilled Field-Service Requirements.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro allows employers to describe AC technician recruitment in
            terms of both technical eligibility and operating geography.
          </li>
          <li>
            The objective is to support relevant candidate sourcing discussions
            for clearly defined service roles.
          </li>
          <li>
            GigKaro should not claim technical certification, skills testing or
            guaranteed service quality unless supported by verified
            capabilities.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {acTechnicianHiringFaqs.map((item) => (
            <details key={item.question} name="act-faq">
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
              Build the Technical Workforce Behind Your Service Network.
            </h2>
            <p>
              Tell GigKaro what kind of AC technicians you need and where they
              will work.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for technical
              evaluation and authorization unless otherwise agreed.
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
            id="ac-technician-hiring-form"
            sourcePage={SOURCE}
            roleOptions={acTechnicianRoleOptions}
            submitLabel="Start AC Technician Recruitment"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need AC technicians?</strong>
          <small>Share equipment and service area</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_ac_technician_cta", "#final-cta")
          }
        >
          Hire Technicians
        </a>
      </div>
    </article>
  );
}
