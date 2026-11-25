"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  Hand,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  nailTechnicianExperienceOptions,
  nailTechnicianHiringFaqs,
  nailTechnicianHiringPath,
  nailTechnicianRoleOptions,
  nailTechnicianWorkModelOptions,
} from "@/data/nail-technician-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = nailTechnicianHiringPath;

const categories = [
  {
    title: "Manicure Professionals",
    body: "For relevant nail care services.",
  },
  {
    title: "Pedicure Professionals",
    body: "For suitable pedicure responsibilities.",
  },
  {
    title: "Nail Art Technicians",
    body: "For relevant nail design and styling work.",
  },
  {
    title: "Nail Enhancement Professionals",
    body: "For appropriate enhancement services within their training.",
  },
  {
    title: "At-Home Nail Professionals",
    body: "For suitable home-service nail appointments.",
  },
  {
    title: "Nail Studio Assistants",
    body: "For relevant support activities.",
  },
] as const;

const skillItems = [
  "Nail service categories.",
  "Required practical techniques.",
  "Experience expectations.",
  "Training or qualifications.",
  "Hygiene and sanitation requirements.",
  "Salon or at-home work.",
  "Operating location.",
  "Compensation and joining conditions.",
] as const;

const useCases = [
  {
    title: "Nail Studios",
    body: "Recruitment for specialized nail service roles.",
  },
  {
    title: "Salon Chains",
    body: "Outlet-level nail professional requirements.",
  },
  {
    title: "At-Home Beauty Platforms",
    body: "Service-zone recruitment.",
  },
  {
    title: "New Studio Openings",
    body: "Initial workforce requirements.",
  },
  {
    title: "Service Menu Expansion",
    body: "Hiring for additional nail techniques.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define nail services.",
    body: "Specify required techniques and responsibilities.",
  },
  {
    n: "02",
    title: "Confirm experience and training.",
    body: "Clarify practical skill expectations.",
  },
  {
    n: "03",
    title: "Share locations and headcount.",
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
    body: "The business verifies hygiene practices and professional competence.",
  },
] as const;

const relatedLinks = [
  {
    label: "Beauty Professional Recruitment",
    href: "/beauty-professional-hiring/",
  },
  { label: "Salon Staff Recruitment", href: "/salon-staff-recruitment/" },
  {
    label: "At-Home Salon Hiring",
    href: "/at-home-salon-professional-hiring/",
  },
  { label: "Beautician Recruitment", href: "/beautician-recruitment/" },
  { label: "Hair Stylist Hiring", href: "/hair-stylist-hiring/" },
] as const;

export function NailTechnicianHiringPage() {
  const [config, setConfig] = useState({
    specializations: [] as string[],
    experience: "",
    workModel: "",
    city: "",
    areaPincode: "",
    headcount: "",
    joiningDate: "",
    eligibility: "",
  });
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function toggleSpecialization(role: string) {
    setConfig((prev) => {
      const selected = prev.specializations.includes(role)
        ? prev.specializations.filter((item) => item !== role)
        : [...prev.specializations, role];
      return { ...prev, specializations: selected };
    });
  }

  function applyConfig() {
    const specializationLabel =
      config.specializations.length > 0
        ? config.specializations.join(", ")
        : "";
    const eligibilityParts = [
      specializationLabel
        ? `Specializations: ${specializationLabel}`
        : null,
      config.experience ? `Experience: ${config.experience}` : null,
      config.workModel ? `Work model: ${config.workModel}` : null,
      config.eligibility.trim() || null,
    ].filter(Boolean);

    setDraft({
      city: config.city.trim(),
      areaPincode: config.areaPincode.trim(),
      role: config.specializations[0] || nailTechnicianRoleOptions[0],
      headcount: config.headcount.trim(),
      joiningDate: config.joiningDate,
      eligibility: eligibilityParts.join(" · "),
    });
    trackEmployerCta(
      SOURCE,
      "nail_technician_skill_matrix_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="act-page nth-page">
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
            <Breadcrumb items={[{ label: "Nail Technician Recruitment" }]} />
            <p className="eyebrow">NAIL SERVICE PROFESSIONAL RECRUITMENT</p>
            <h1>
              Precision Is the Service. Skilled Professionals Make It Possible.
            </h1>
            <p className="dss-lead">
              Nail services depend on practical technique, hygiene and attention
              to detail.
            </p>
            <p>
              For nail studios and beauty businesses, recruitment requires
              clarity around the services offered and the professional skills
              expected.
            </p>
            <p>
              A business hiring for basic nail care may have different
              requirements from one offering specialized nail enhancements.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps employers explore local recruitment for nail
              technicians and relevant beauty service professionals.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_nail_technicians",
                    "#final-cta",
                  )
                }
              >
                Hire Nail Technicians
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#skill-config"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "define_nail_service_skills",
                    "#skill-config",
                  )
                }
              >
                Define Nail Service Skills
              </a>
            </div>
          </div>
          <div className="act-hero-side">
            <figure className="act-hero-visual act-hero-visual--portrait">
              <img
                src="/images/hiring/nail-technician-hiring.jpg"
                alt="Indian nail technician working at a manicure station in a modern nail studio"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                Nail studio service work — manicure, pedicure and nail art.
              </figcaption>
            </figure>
            <aside
              className="act-hero-module"
              aria-label="Minimal nail skills requirement panel"
            >
              <p className="eyebrow">Skills requirement panel</p>
              <strong>Manicure · pedicure · art · enhancements</strong>
              <p>
                Select one or more nail specializations and the operating area
                before submitting a full hiring enquiry.
              </p>
              <a
                className="button button-primary"
                href="#skill-config"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "open_nail_skill_matrix",
                    "#skill-config",
                  )
                }
              >
                Open skill matrix
                <ArrowRight size={15} aria-hidden />
              </a>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The specialization challenge</p>
        <h2>
          Nail Services Require More Than a General Beauty Job Title.
        </h2>
        <p>
          Nail care and styling can involve different techniques, products and
          equipment.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Service scope</span>
            <p>
              Employers should define which services professionals will perform.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Practical skill</span>
            <p>
              Practical experience may be relevant to suitability for the role.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Hygiene</span>
            <p>
              Hygiene knowledge and product-handling competence should be
              assessed.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Clear briefs</span>
            <p>
              A clear hiring brief helps evaluate candidates against the actual
              work.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Recruit against the specific nail services offered, not a generic
            beauty title.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Nail workforce categories</p>
          <h2>Recruitment for Different Nail Service Requirements</h2>
          <p className="dph-section-intro">
            Employers should verify hygiene, training and product safety
            requirements.
          </p>
          <div className="dss-role-grid">
            {categories.map((item) => (
              <article key={item.title}>
                <span className="icon-tile blue" aria-hidden>
                  <Hand size={18} />
                </span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Define the professional requirement</p>
        <h2>The Right Hiring Brief Starts With the Service Menu.</h2>
        <p>Employers should specify:</p>
        <ul className="pph-checklist">
          {skillItems.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
      </section>

      <section className="act-location-band">
        <div className="container section dph-block">
          <p className="eyebrow">Local recruitment</p>
          <h2>Specialist Professionals Are Needed at Specific Locations.</h2>
          <p>A nail studio may recruit for an individual outlet.</p>
          <p>A salon chain may need specialists across several branches.</p>
          <p>An at-home beauty platform may recruit by service area.</p>
          <p>
            GigKaro&apos;s hyperlocal approach helps employers define these
            location-specific requirements.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="skill-config">
        <p className="eyebrow">Signature module</p>
        <h2>Nail Technician Skill Matrix</h2>
        <p>
          Select one or more nail service specializations, then experience
          level, work model, city and operating area, headcount and joining
          date.
        </p>
        <div className="dss-brief panel act-config nth-builder">
          <div className="dss-brief-copy">
            <h3>
              <ClipboardList size={18} aria-hidden /> Nail skills matrix
            </h3>
            <p>
              Multiple specializations can be selected. This planner captures
              requirements — it does not show live candidate inventory.
            </p>
          </div>
          <fieldset className="nth-specialization-fieldset">
            <legend>Nail service specialization</legend>
            <div className="nth-specialization-grid" role="group">
              {nailTechnicianRoleOptions.map((role) => {
                const checked = config.specializations.includes(role);
                const id = `nth-spec-${role.toLowerCase().replace(/\s+/g, "-")}`;
                return (
                  <label
                    key={role}
                    htmlFor={id}
                    className={`nth-specialization-option${checked ? " is-selected" : ""}`}
                  >
                    <input
                      id={id}
                      type="checkbox"
                      checked={checked}
                      onChange={() => toggleSpecialization(role)}
                    />
                    <span>{role}</span>
                  </label>
                );
              })}
            </div>
          </fieldset>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="nth-experience">Experience level</label>
              <select
                id="nth-experience"
                value={config.experience}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    experience: e.target.value,
                  }))
                }
              >
                <option value="">Select experience</option>
                {nailTechnicianExperienceOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="nth-model">Work model</label>
              <select
                id="nth-model"
                value={config.workModel}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    workModel: e.target.value,
                  }))
                }
              >
                <option value="">Select work model</option>
                {nailTechnicianWorkModelOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="nth-city">City</label>
              <input
                id="nth-city"
                value={config.city}
                onChange={(e) =>
                  setConfig((prev) => ({ ...prev, city: e.target.value }))
                }
                placeholder="e.g. Hyderabad"
              />
            </div>
            <div className="form-field">
              <label htmlFor="nth-area">Operating area</label>
              <input
                id="nth-area"
                value={config.areaPincode}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    areaPincode: e.target.value,
                  }))
                }
                placeholder="Studio / neighborhood / pincode"
              />
            </div>
            <div className="form-field">
              <label htmlFor="nth-count">Headcount</label>
              <input
                id="nth-count"
                type="number"
                min={1}
                max={10000}
                value={config.headcount}
                onChange={(e) =>
                  setConfig((prev) => ({ ...prev, headcount: e.target.value }))
                }
                placeholder="e.g. 3"
              />
            </div>
            <div className="form-field">
              <label htmlFor="nth-joining">Expected joining date</label>
              <input
                id="nth-joining"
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
              <label htmlFor="nth-eligibility">
                Techniques, hygiene or product notes
              </label>
              <textarea
                id="nth-eligibility"
                value={config.eligibility}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    eligibility: e.target.value,
                  }))
                }
                placeholder="Gel, acrylic, sanitation standards, product brands, tools"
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
          <h2>Where Nail Technician Recruitment Fits</h2>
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
          <h2>From Nail Services to Employer Evaluation</h2>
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
                "share_nail_technician_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Nail Technician Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Local Recruitment for Specialized Beauty Services.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro&apos;s recruitment approach helps employers describe nail
            technician vacancies through service specialization and operating
            location.
          </li>
          <li>
            The objective is to explore relevant candidate sourcing
            opportunities for defined professional requirements.
          </li>
          <li>
            GigKaro does not certify nail technicians. Employers remain
            responsible for verifying hygiene practices and professional
            suitability.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {nailTechnicianHiringFaqs.map((item) => (
            <details key={item.question} name="nth-faq">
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
            <h2>Build the Specialist Team Behind Your Nail Services.</h2>
            <p>
              Tell GigKaro which skills your business needs and where
              professionals are required.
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
            id="nail-technician-hiring-form"
            sourcePage={SOURCE}
            roleOptions={nailTechnicianRoleOptions}
            submitLabel="Start Nail Technician Recruitment"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need nail technicians?</strong>
          <small>Share skills and operating area</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(
              SOURCE,
              "sticky_nail_technician_cta",
              "#final-cta",
            )
          }
        >
          Hire Nail Technicians
        </a>
      </div>
    </article>
  );
}
