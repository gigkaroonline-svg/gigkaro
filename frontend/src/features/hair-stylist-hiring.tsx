"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  Scissors,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  hairStylistExperienceOptions,
  hairStylistHiringFaqs,
  hairStylistHiringPath,
  hairStylistRoleOptions,
  hairStylistWorkModelOptions,
} from "@/data/hair-stylist-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = hairStylistHiringPath;

const categories = [
  {
    title: "Hair Cutting Professionals",
    body: "For relevant haircutting and styling services.",
  },
  {
    title: "Hair Styling Specialists",
    body: "For appropriate styling responsibilities.",
  },
  {
    title: "Hair Color Professionals",
    body: "For color services within their qualifications.",
  },
  {
    title: "Hair Treatment Professionals",
    body: "For suitable non-medical hair treatment services.",
  },
  {
    title: "At-Home Hair Stylists",
    body: "For relevant home-service appointments.",
  },
  {
    title: "Junior Salon Hair Assistants",
    body: "For supervised support work.",
  },
] as const;

const skillItems = [
  "Hair service specializations.",
  "Required practical experience.",
  "Relevant qualifications or training.",
  "Salon-based or at-home work.",
  "Service location.",
  "Product and equipment familiarity.",
  "Compensation and engagement conditions.",
  "Expected joining date.",
] as const;

const useCases = [
  {
    title: "Salon Chains",
    body: "Outlet-specific hair stylist requirements.",
  },
  {
    title: "Independent Hair Studios",
    body: "Local recruitment for relevant styling roles.",
  },
  {
    title: "At-Home Beauty Platforms",
    body: "Professional requirements by service area.",
  },
  {
    title: "New Salon Openings",
    body: "Hiring for initial styling teams.",
  },
  {
    title: "Service Expansion",
    body: "Recruitment for additional hair service specializations.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the styling role.",
    body: "Specify services and responsibilities.",
  },
  {
    n: "02",
    title: "Confirm experience.",
    body: "Clarify practical skill expectations.",
  },
  {
    n: "03",
    title: "Share operating locations.",
    body: "Identify outlets or service zones.",
  },
  {
    n: "04",
    title: "Explore candidate channels.",
    body: "GigKaro assesses relevant recruitment opportunities.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The business verifies skills and suitability.",
  },
] as const;

const relatedLinks = [
  { label: "Salon Staff Recruitment", href: "/salon-staff-recruitment/" },
  {
    label: "Beauty Professional Recruitment",
    href: "/beauty-professional-hiring/",
  },
  {
    label: "At-Home Salon Hiring",
    href: "/at-home-salon-professional-hiring/",
  },
  { label: "Beautician Recruitment", href: "/beautician-recruitment/" },
  { label: "Nail Technician Hiring", href: "/nail-technician-hiring/" },
] as const;

export function HairStylistHiringPage() {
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
      role: config.specialization || hairStylistRoleOptions[0],
      headcount: config.headcount.trim(),
      joiningDate: config.joiningDate,
      eligibility: eligibilityParts.join(" · "),
    });
    trackEmployerCta(
      SOURCE,
      "hair_stylist_skill_builder_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="act-page hsh-page">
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
            <Breadcrumb items={[{ label: "Hair Stylist Recruitment" }]} />
            <p className="eyebrow">HAIR STYLING PROFESSIONAL RECRUITMENT</p>
            <h1>
              The Right Stylist Makes the Service. The Right Hiring Plan Builds
              the Team.
            </h1>
            <p className="dss-lead">
              Hair services depend on practical skill, experience and an
              understanding of the work being performed.
            </p>
            <p>
              A salon may need professionals for cutting and styling. Another
              business may require specialists for particular treatments. An
              at-home service platform may have additional operating
              expectations.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps employers explore local recruitment for hair
              styling professionals based on their actual service requirements.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(SOURCE, "hire_hair_stylists", "#final-cta")
                }
              >
                Hire Hair Stylists
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#skill-config"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "define_styling_requirements",
                    "#skill-config",
                  )
                }
              >
                Define Styling Requirements
              </a>
            </div>
          </div>
          <div className="act-hero-side">
            <figure className="act-hero-visual act-hero-visual--portrait">
              <img
                src="/images/hiring/hair-stylist-hiring.jpg"
                alt="Indian hair stylist working with a client in a modern salon"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                Salon styling work — cuts, colour and treatments on the floor.
              </figcaption>
            </figure>
            <aside
              className="act-hero-module"
              aria-label="Compact hair specialization selector"
            >
              <p className="eyebrow">Specialization selector</p>
              <strong>Cutting · color · treatments · location</strong>
              <p>
                Choose hair service specialization and operating area before the full hiring enquiry.
              </p>
              <a
                className="button button-primary"
                href="#skill-config"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "open_hair_stylist_skill_builder",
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
        <p className="eyebrow">The hiring challenge</p>
        <h2>A Hair Stylist Is Not One Universal Skill Category.</h2>
        <p>Hair styling responsibilities can vary across businesses.</p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Everyday styling</span>
            <p>Some roles focus on everyday cutting and styling.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Color & treatments</span>
            <p>
              Others may require experience with coloring, treatments or
              particular techniques.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Service brief</span>
            <p>
              Employers should define the services professionals are expected to
              perform.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Skill match</span>
            <p>
              A clear hiring brief helps distinguish relevant practical
              experience from a general job title.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Recruit against the actual styling services offered, not a universal
            stylist title.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Professional categories</p>
          <h2>Recruitment for Different Hair Service Requirements</h2>
          <p className="dph-section-intro">
            Employers should confirm service competence, hygiene and
            product-handling requirements.
          </p>
          <div className="dss-role-grid">
            {categories.map((item) => (
              <article key={item.title}>
                <span className="icon-tile blue" aria-hidden>
                  <Scissors size={18} />
                </span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Define the skill requirement</p>
        <h2>Recruit for the Services Your Business Offers.</h2>
        <p>A useful hair stylist hiring brief includes:</p>
        <ul className="pph-checklist">
          {skillItems.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
        <p>
          Employers may conduct practical assessments where appropriate.
        </p>
      </section>

      <section className="act-location-band">
        <div className="container section dph-block">
          <p className="eyebrow">Local hiring</p>
          <h2>
            Professional Requirements Change by Outlet and Service Area.
          </h2>
          <p>Salon chains recruit by branch.</p>
          <p>At-home beauty platforms recruit by service zone.</p>
          <p>
            GigKaro&apos;s pincode-level recruitment approach helps businesses
            describe hair stylist vacancies around actual operating locations.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="skill-config">
        <p className="eyebrow">Signature module</p>
        <h2>Hair Stylist Skill Builder</h2>
        <p>
          Select service specialization, experience level, work model, city and
          area, headcount and expected joining date before the full enquiry.
        </p>
        <div className="dss-brief panel act-config hsh-builder">
          <div className="dss-brief-copy">
            <h3>
              <ClipboardList size={18} aria-hidden /> Skill-based hiring brief
            </h3>
            <p>
              Specialization, experience and work model are distinct fields for your brief.
            </p>
          </div>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="hsh-specialization">Service specialization</label>
              <select
                id="hsh-specialization"
                value={config.specialization}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    specialization: e.target.value,
                  }))
                }
              >
                <option value="">Select specialization</option>
                {hairStylistRoleOptions.map((role) => (
                  <option key={role} value={role}>
                    {role}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="hsh-experience">Experience level</label>
              <select
                id="hsh-experience"
                value={config.experience}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    experience: e.target.value,
                  }))
                }
              >
                <option value="">Select experience</option>
                {hairStylistExperienceOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="hsh-model">Work model</label>
              <select
                id="hsh-model"
                value={config.workModel}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    workModel: e.target.value,
                  }))
                }
              >
                <option value="">Select work model</option>
                {hairStylistWorkModelOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="hsh-city">City</label>
              <input
                id="hsh-city"
                value={config.city}
                onChange={(e) =>
                  setConfig((prev) => ({ ...prev, city: e.target.value }))
                }
                placeholder="e.g. Bengaluru"
              />
            </div>
            <div className="form-field">
              <label htmlFor="hsh-area">City and area</label>
              <input
                id="hsh-area"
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
              <label htmlFor="hsh-count">Required headcount</label>
              <input
                id="hsh-count"
                type="number"
                min={1}
                max={10000}
                value={config.headcount}
                onChange={(e) =>
                  setConfig((prev) => ({ ...prev, headcount: e.target.value }))
                }
                placeholder="e.g. 4"
              />
            </div>
            <div className="form-field">
              <label htmlFor="hsh-joining">Expected joining date</label>
              <input
                id="hsh-joining"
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
              <label htmlFor="hsh-eligibility">
                Techniques, products or hygiene notes
              </label>
              <textarea
                id="hsh-eligibility"
                value={config.eligibility}
                onChange={(e) =>
                  setConfig((prev) => ({
                    ...prev,
                    eligibility: e.target.value,
                  }))
                }
                placeholder="Cut types, color systems, treatments, tools, hygiene standards"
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
          <h2>Where Hair Stylist Recruitment Fits</h2>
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
          <h2>From Styling Role to Employer Evaluation</h2>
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
                "share_hair_stylist_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Hair Stylist Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Local Recruitment for Skill-Specific Beauty Roles.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro helps employers describe hair stylist vacancies through
            specialization and operating location.
          </li>
          <li>
            The objective is to support relevant local candidate sourcing for
            defined professional roles.
          </li>
          <li>
            GigKaro should not claim to certify hair stylists or guarantee their
            practical competence.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {hairStylistHiringFaqs.map((item) => (
            <details key={item.question} name="hsh-faq">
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
              Your Next Great Salon Experience Needs the Professional Behind
              It.
            </h2>
            <p>
              Share the styling skills and locations your business requires.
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
            id="hair-stylist-hiring-form"
            sourcePage={SOURCE}
            roleOptions={hairStylistRoleOptions}
            submitLabel="Start Hair Stylist Recruitment"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need hair stylists?</strong>
          <small>Share specialization and location</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_hair_stylist_cta", "#final-cta")
          }
        >
          Hire Hair Stylists
        </a>
      </div>
    </article>
  );
}
