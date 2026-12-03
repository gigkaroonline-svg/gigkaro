"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  Sparkles,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  beauticianExperienceOptions,
  beauticianRecruitmentFaqs,
  beauticianRecruitmentPath,
  beauticianRoleOptions,
  beauticianWorkModelOptions,
} from "@/data/beautician-recruitment";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = beauticianRecruitmentPath;

const categories = [
  {
    title: "General Beauticians",
    body: "For relevant routine beauty and personal care services.",
  },
  {
    title: "Salon Beauticians",
    body: "For outlet-based beauty service responsibilities.",
  },
  {
    title: "At-Home Beauticians",
    body: "For appropriate home-service beauty appointments.",
  },
  {
    title: "Skincare Service Professionals",
    body: "For non-medical skincare services within their competence.",
  },
  {
    title: "Beauty Service Assistants",
    body: "For relevant support activities.",
  },
  {
    title: "Multi-Service Beauty Professionals",
    body: "For candidates with demonstrated competence across defined service categories.",
  },
] as const;

const skillItems = [
  "Beauty service categories.",
  "Practical skills required.",
  "Relevant training or qualifications.",
  "Professional experience.",
  "Salon-based or at-home work.",
  "Operating location.",
  "Engagement and compensation conditions.",
  "Expected joining date.",
] as const;

const useCases = [
  {
    title: "Salon Chains",
    body: "Outlet-specific beautician recruitment.",
  },
  {
    title: "At-Home Beauty Platforms",
    body: "Service-area professional requirements.",
  },
  {
    title: "Independent Beauty Businesses",
    body: "Local recruitment for suitable beauty roles.",
  },
  {
    title: "Wellness Operators",
    body: "Relevant personal care workforce needs.",
  },
  {
    title: "Multi-City Beauty Businesses",
    body: "Location-specific hiring requirements.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the beautician role.",
    body: "Specify services and responsibilities.",
  },
  {
    n: "02",
    title: "Confirm skills and experience.",
    body: "Clarify training and practical expectations.",
  },
  {
    n: "03",
    title: "Share hiring locations.",
    body: "Identify outlets or service areas.",
  },
  {
    n: "04",
    title: "Explore candidate channels.",
    body: "GigKaro assesses relevant recruitment opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The business confirms practical competence and suitability.",
  },
] as const;

const relatedLinks = [
  {
    label: "Beauty Professional Recruitment",
    href: "/beauty-professional-hiring/",
  },
  {
    label: "At-Home Salon Professional Hiring",
    href: "/at-home-salon-professional-hiring/",
  },
  { label: "Salon Staff Recruitment", href: "/salon-staff-recruitment/" },
  { label: "Hair Stylist Hiring", href: "/hair-stylist-hiring/" },
  { label: "Nail Technician Hiring", href: "/nail-technician-hiring/" },
] as const;

export function BeauticianRecruitmentPage() {
  const [config, setConfig] = useState({
    specialization: "",
    experience: "",
    workModel: "",
    city: "",
    areaPincode: "",
    headcount: "",
    joiningDate: "",
    eligibility: "",
  });
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function applyConfig() {
    const eligibilityParts = [
      config.specialization
        ? `Specialization: ${config.specialization}`
        : null,
      config.experience ? `Experience: ${config.experience}` : null,
      config.workModel ? `Work model: ${config.workModel}` : null,
      config.eligibility.trim() || null,
    ].filter(Boolean);

    setDraft({
      city: config.city.trim(),
      areaPincode: config.areaPincode.trim(),
      role: config.specialization || beauticianRoleOptions[0],
      headcount: config.headcount.trim(),
      joiningDate: config.joiningDate,
      eligibility: eligibilityParts.join(" · "),
    });
    trackEmployerCta(
      SOURCE,
      "beautician_skill_location_builder_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="act-page brc-page">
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
            <Breadcrumb items={[{ label: "Beautician Recruitment" }]} />
            <p className="eyebrow">BEAUTICIAN WORKFORCE RECRUITMENT</p>
            <h1>Great Beauty Services Begin With the Right Beautician.</h1>
            <p className="dss-lead">
              A beauty business can attract customers through its brand and
              booking experience.
            </p>
            <p>
              But the service is delivered by a professional with practical
              skills and an understanding of the work.
            </p>
            <p>
              For salons and at-home beauty platforms, recruiting beauticians
              requires clarity around service categories, experience and
              operating locations.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps employers explore local beautician recruitment
              for relevant business requirements.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(SOURCE, "hire_beauticians", "#final-cta")
                }
              >
                Hire Beauticians
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#skill-config"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "define_skill_requirements",
                    "#skill-config",
                  )
                }
              >
                Define Your Skill Requirements
              </a>
            </div>
          </div>
          <div className="act-hero-side">
            <figure className="act-hero-visual act-hero-visual--portrait">
              <img
                src="/images/hiring/beautician-recruitment.jpg"
                alt="Indian beautician working in a professional salon environment"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                Salon workforce — beauticians and assistants on the floor.
              </figcaption>
            </figure>
            <aside
              className="act-hero-module"
              aria-label="Compact skill-based hiring brief"
            >
              <p className="eyebrow">Skill-based brief</p>
              <strong>Specialization · experience · location</strong>
              <p>
                Define beautician skills and operating area before submitting a full hiring enquiry.
              </p>
              <a
                className="button button-primary"
                href="#skill-config"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "open_beautician_skill_builder",
                    "#skill-config",
                  )
                }
              >
                Open skill builder
                <ArrowRight size={15} aria-hidden />
              </a>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The recruitment challenge</p>
        <h2>The Job Title Is the Beginning. The Skill Set Is What Matters.</h2>
        <p>The term &ldquo;beautician&rdquo; can cover different responsibilities.</p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Routine services</span>
            <p>Some roles focus on routine beauty services.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Specialized skills</span>
            <p>Others may require specialized practical skills.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Work model</span>
            <p>
              An at-home service business may also have different operational
              expectations from a salon.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Employers should specify the services professionals will perform and
            the experience required. A clear hiring brief helps distinguish
            relevant skills from a broad job title.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Beautician role categories</p>
          <h2>Recruitment for Different Beauty Service Requirements</h2>
          <p className="dph-section-intro">
            Employers should verify hygiene practices, qualifications and
            applicable service requirements.
          </p>
          <div className="dss-role-grid">
            {categories.map((item) => (
              <article key={item.title}>
                <span className="icon-tile blue" aria-hidden>
                  <Sparkles size={18} />
                </span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Define the skills</p>
        <h2>Hire for the Services Your Business Actually Offers.</h2>
        <p>Employers should specify:</p>
        <ul className="pph-checklist">
          {skillItems.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
        <p>
          Where appropriate, the employer should conduct practical skill
          assessments before selection.
        </p>
      </section>

      <section className="act-location-band">
        <div className="container section dph-block">
          <p className="eyebrow">Hyperlocal beautician recruitment</p>
          <h2>Professional Requirements Are Local.</h2>
          <p>A salon chain may recruit by outlet.</p>
          <p>An at-home beauty business may recruit by service zone.</p>
          <p>
            GigKaro&apos;s pincode-level approach helps employers describe
            beautician vacancies around these actual operating locations.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="skill-config">
        <p className="eyebrow">Signature module</p>
        <h2>Beautician Skill &amp; Location Builder</h2>
        <p>
          Select service specialization, experience level, salon or at-home
          model, city, operating area, headcount and joining date before the
          full enquiry.
        </p>
        <div className="dss-brief panel act-config">
          <div className="dss-brief-copy">
            <h3>
              <ClipboardList size={18} aria-hidden /> Skill-based hiring brief
            </h3>
            <p>
              Specialization, experience and work model are prominent fields for your brief.
            </p>
          </div>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="brc-specialization">Service specialization</label>
              <select
                id="brc-specialization"
                value={config.specialization}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    specialization: e.target.value,
                  }))
                }
              >
                <option value="">Select specialization</option>
                {beauticianRoleOptions.map((role) => (
                  <option key={role} value={role}>
                    {role}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="brc-experience">Experience level</label>
              <select
                id="brc-experience"
                value={config.experience}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    experience: e.target.value,
                  }))
                }
              >
                <option value="">Select experience</option>
                {beauticianExperienceOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="brc-model">Salon or at-home model</label>
              <select
                id="brc-model"
                value={config.workModel}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    workModel: e.target.value,
                  }))
                }
              >
                <option value="">Select work model</option>
                {beauticianWorkModelOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="brc-city">City</label>
              <input
                id="brc-city"
                value={config.city}
                onChange={(e) =>
                  setConfig((prev) => ({ ...prev, city: e.target.value }))
                }
                placeholder="e.g. Mumbai"
              />
            </div>
            <div className="form-field">
              <label htmlFor="brc-area">Operating area</label>
              <input
                id="brc-area"
                value={config.areaPincode}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    areaPincode: e.target.value,
                  }))
                }
                placeholder="Outlet / neighborhood / pincode"
              />
            </div>
            <div className="form-field">
              <label htmlFor="brc-count">Headcount</label>
              <input
                id="brc-count"
                type="number"
                min={1}
                max={10000}
                value={config.headcount}
                onChange={(e) =>
                  setConfig((prev) => ({ ...prev, headcount: e.target.value }))
                }
                placeholder="e.g. 5"
              />
            </div>
            <div className="form-field">
              <label htmlFor="brc-joining">Expected joining date</label>
              <input
                id="brc-joining"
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
              <label htmlFor="brc-eligibility">
                Additional skills or hygiene notes
              </label>
              <textarea
                id="brc-eligibility"
                value={config.eligibility}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    eligibility: e.target.value,
                  }))
                }
                placeholder="Service categories, training, hygiene standards, tools"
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
          <h2>Where Beautician Recruitment Fits</h2>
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
          <h2>From Beautician Role to Employer Evaluation</h2>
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
                "share_beautician_hiring_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Beautician Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>
          Local Recruitment for Beauty Businesses That Depend on Professional
          Skills.
        </h2>
        <ul className="dph-point-list">
          <li>
            GigKaro helps employers describe beautician hiring needs through
            role requirements and operating locations.
          </li>
          <li>
            The objective is to support suitable local candidate sourcing
            discussions.
          </li>
          <li>
            GigKaro should not be presented as providing professional
            certification, guaranteed skill assessment or beauty service
            operations.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {beauticianRecruitmentFaqs.map((item) => (
            <details key={item.question} name="brc-faq">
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
              Your Next Beauty Appointment Needs the Professional Behind It.
            </h2>
            <p>
              Tell GigKaro which beautician skills your business needs and where
              they are required.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for practical skill
              evaluation and professional suitability unless otherwise agreed.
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
            id="beautician-recruitment-form"
            sourcePage={SOURCE}
            roleOptions={beauticianRoleOptions}
            submitLabel="Start Beautician Recruitment"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need beauticians?</strong>
          <small>Share skills and operating area</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_beautician_cta", "#final-cta")
          }
        >
          Hire Beauticians
        </a>
      </div>
    </article>
  );
}
