"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  Wrench,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  applianceEquipmentOptions,
  applianceExperienceOptions,
  applianceRepairTechnicianHiringFaqs,
  applianceRepairTechnicianHiringPath,
  applianceTechnicianRoleOptions,
} from "@/data/appliance-repair-technician-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = applianceRepairTechnicianHiringPath;

const categories = [
  {
    title: "Washing Machine Technicians",
    body: "For relevant installation, maintenance and repair responsibilities.",
  },
  {
    title: "Refrigerator Service Technicians",
    body: "For qualified refrigeration-related service work.",
  },
  {
    title: "Kitchen Appliance Technicians",
    body: "For relevant household appliance servicing.",
  },
  {
    title: "Multi-Appliance Service Personnel",
    body: "For professionals with demonstrated competence across defined equipment categories.",
  },
  {
    title: "Junior Technical Assistants",
    body: "For appropriately supervised support work.",
  },
  {
    title: "Service Operations Coordinators",
    body: "For relevant scheduling and service administration.",
  },
] as const;

const eligibilityItems = [
  "Appliance categories.",
  "Service, installation or repair responsibilities.",
  "Required technical experience.",
  "Relevant qualifications.",
  "Safety and equipment training.",
  "Reporting location.",
  "Service area.",
  "Compensation and engagement conditions.",
  "Expected joining date.",
] as const;

const useCases = [
  {
    title: "Appliance Service Networks",
    body: "Recruitment for field-service technician requirements.",
  },
  {
    title: "Home-Services Marketplaces",
    body: "Category-specific technical workforce hiring.",
  },
  {
    title: "Independent Repair Businesses",
    body: "Local technician recruitment.",
  },
  {
    title: "Regional Service Expansion",
    body: "Hiring requirements for new operating areas.",
  },
  {
    title: "Replacement Recruitment",
    body: "Recruitment for existing technical vacancies.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Select equipment categories.",
    body: "Define the appliances involved.",
  },
  {
    n: "02",
    title: "Confirm technical eligibility.",
    body: "Specify qualifications and experience.",
  },
  {
    n: "03",
    title: "Share locations.",
    body: "Identify service areas and required headcount.",
  },
  {
    n: "04",
    title: "Explore candidate channels.",
    body: "GigKaro assesses relevant recruitment opportunities.",
  },
  {
    n: "05",
    title: "Conduct technical evaluation.",
    body: "The employer verifies competence and suitability.",
  },
] as const;

const relatedLinks = [
  {
    label: "Home Services Professional Hiring",
    href: "/home-services-professional-hiring/",
  },
  { label: "AC Technician Hiring", href: "/ac-technician-hiring/" },
  { label: "Electrician Recruitment", href: "/electrician-recruitment/" },
  {
    label: "Home Maintenance Workforce",
    href: "/home-maintenance-workforce/",
  },
] as const;

export function ApplianceRepairTechnicianHiringPage() {
  const [brief, setBrief] = useState({
    role: "",
    equipment: [] as string[],
    experience: "",
    city: "",
    areaPincode: "",
    headcount: "",
    joiningDate: "",
    eligibility: "",
  });
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function toggleEquipment(option: string) {
    setBrief((prev) => {
      const exists = prev.equipment.includes(option);
      return {
        ...prev,
        equipment: exists
          ? prev.equipment.filter((item) => item !== option)
          : [...prev.equipment, option],
      };
    });
  }

  function applyBrief() {
    const eligibilityParts = [
      brief.equipment.length
        ? `Appliance categories: ${brief.equipment.join(", ")}`
        : null,
      brief.experience ? `Experience: ${brief.experience}` : null,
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
      "appliance_technician_configurator_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="art-page">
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

      <section className="art-hero">
        <div className="container art-hero-grid">
          <div>
            <Breadcrumb
              items={[{ label: "Appliance Repair Technician Hiring" }]}
            />
            <p className="eyebrow">APPLIANCE SERVICE WORKFORCE</p>
            <h1>
              Every Appliance Service Request Needs the Right Technical Hands.
            </h1>
            <p className="dss-lead">
              A service request can be assigned through software.
            </p>
            <p>
              Diagnosing and repairing an appliance still requires a
              professional with the appropriate technical competence.
            </p>
            <p>
              For appliance service businesses, recruitment must account for
              equipment categories, service responsibilities and operating
              locations.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps employers explore local recruitment for appliance
              service and repair technicians.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_appliance_repair_technicians",
                    "#final-cta",
                  )
                }
              >
                Hire Appliance Repair Technicians
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#appliance-configurator"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "define_technical_requirements",
                    "#appliance-configurator",
                  )
                }
              >
                Define Technical Requirements
              </a>
            </div>
          </div>
          <div className="art-hero-side">
            <figure className="art-hero-visual art-hero-visual--portrait">
              <img
                src="/images/hiring/appliance-repair-technician-hiring.jpg"
                alt="Indian technician servicing a household appliance in a residential setting"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                Appliance repair technicians for home and commercial service calls.
              </figcaption>
            </figure>
            <aside
              className="art-hero-selector"
              aria-label="Minimal equipment-category selector"
            >
              <p className="eyebrow">Equipment focus</p>
              <strong>Select appliance categories</strong>
              <div className="art-equipment-chips" role="list">
                {applianceEquipmentOptions.slice(0, 4).map((option) => (
                  <button
                    key={option}
                    type="button"
                    role="listitem"
                    className={
                      brief.equipment.includes(option)
                        ? "art-chip is-active"
                        : "art-chip"
                    }
                    onClick={() => {
                      toggleEquipment(option);
                      trackEmployerCta(
                        SOURCE,
                        "hero_equipment_category_select",
                        "#appliance-configurator",
                      );
                    }}
                  >
                    {option}
                  </button>
                ))}
              </div>
              <a
                className="button button-primary"
                href="#appliance-configurator"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "open_appliance_configurator",
                    "#appliance-configurator",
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
        <h2>Technical Service Hiring Is Equipment-Specific.</h2>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Category fit</span>
            <p>
              A technician experienced with one appliance category may not be
              qualified to work on another.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Equipment brief</span>
            <p>
              Refrigeration equipment, washing machines, kitchen appliances and
              other devices involve different systems and safety requirements.
              Employers should specify the equipment, tasks and technical
              competence required.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            The objective is to distinguish relevant experience from a generic
            technician title.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Technician categories</p>
          <h2>Recruitment Across Appliance Service Operations</h2>
          <p className="dph-section-intro">
            Employers must confirm qualifications and any mandatory technical
            authorization.
          </p>
          <div className="dss-role-grid">
            {categories.map((item) => (
              <article key={item.title}>
                <span className="icon-tile blue" aria-hidden>
                  <Wrench size={18} />
                </span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="art-eligibility-band">
        <div className="container section dph-block">
          <p className="eyebrow">Define the technical requirement</p>
          <h2>A Better Hiring Brief Starts With the Appliance.</h2>
          <p>
            This helps employers evaluate whether candidates have experience
            relevant to the actual job.
          </p>
          <ul className="pph-checklist">
            {eligibilityItems.map((item) => (
              <li key={item}>{item}</li>
            ))}
          </ul>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The hyperlocal service model</p>
        <h2>Technical Service Networks Operate Across Local Areas.</h2>
        <p>
          An appliance repair business may serve customers across multiple
          neighborhoods. Recruitment requirements should reflect where
          technicians will report and which areas they will cover.
        </p>
        <p>
          GigKaro&apos;s pincode-level approach helps employers define these
          local requirements.
        </p>
      </section>

      <section
        className="container section dph-block"
        id="appliance-configurator"
      >
        <p className="eyebrow">Signature module</p>
        <h2>Appliance Technician Requirement Configurator</h2>
        <p>
          Select one or more equipment categories, then confirm experience,
          service area, headcount and joining date.
        </p>
        <div className="dss-brief panel art-builder">
          <div className="dss-brief-copy">
            <h3>
              <ClipboardList size={18} aria-hidden /> Equipment-led hiring brief
            </h3>
            <p>
              Multiple appliance categories supported in one hiring brief.
            </p>
          </div>
          <fieldset className="art-equipment-fieldset">
            <legend>Appliance categories</legend>
            <div className="art-equipment-grid">
              {applianceEquipmentOptions.map((option) => {
                const checked = brief.equipment.includes(option);
                const inputId = `art-eq-${option.replace(/\W+/g, "-").toLowerCase()}`;
                return (
                  <label key={option} htmlFor={inputId} className="art-check">
                    <input
                      id={inputId}
                      type="checkbox"
                      checked={checked}
                      onChange={() => toggleEquipment(option)}
                    />
                    <span>{option}</span>
                  </label>
                );
              })}
            </div>
          </fieldset>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="art-role">Technician category</label>
              <select
                id="art-role"
                value={brief.role}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, role: e.target.value }))
                }
              >
                <option value="">Select category</option>
                {applianceTechnicianRoleOptions.map((role) => (
                  <option key={role} value={role}>
                    {role}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="art-experience">Experience</label>
              <select
                id="art-experience"
                value={brief.experience}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    experience: e.target.value,
                  }))
                }
              >
                <option value="">Select experience</option>
                {applianceExperienceOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="art-city">City</label>
              <input
                id="art-city"
                value={brief.city}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, city: e.target.value }))
                }
                placeholder="e.g. Chennai"
              />
            </div>
            <div className="form-field">
              <label htmlFor="art-area">Service area</label>
              <input
                id="art-area"
                value={brief.areaPincode}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    areaPincode: e.target.value,
                  }))
                }
                placeholder="e.g. Adyar / 600020"
              />
            </div>
            <div className="form-field">
              <label htmlFor="art-count">Number of professionals</label>
              <input
                id="art-count"
                type="number"
                min={1}
                max={10000}
                value={brief.headcount}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, headcount: e.target.value }))
                }
                placeholder="e.g. 5"
              />
            </div>
            <div className="form-field">
              <label htmlFor="art-joining">Expected joining date</label>
              <input
                id="art-joining"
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
              <label htmlFor="art-eligibility">
                Qualifications, safety or other eligibility
              </label>
              <textarea
                id="art-eligibility"
                value={brief.eligibility}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    eligibility: e.target.value,
                  }))
                }
                placeholder="Tools, training, authorization, travel notes"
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
          <h2>Where Appliance Technician Recruitment Fits</h2>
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
          <h2>From Equipment Brief to Technical Evaluation</h2>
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
                "share_appliance_technician_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Appliance Technician Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Local Recruitment for Equipment-Specific Service Roles.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro&apos;s hyperlocal workforce positioning helps employers
            describe technician vacancies by both service area and technical
            requirement.
          </li>
          <li>
            The objective is to support relevant candidate sourcing discussions
            for defined field-service roles.
          </li>
          <li>
            GigKaro should not be described as certifying technicians, operating
            repair centres or guaranteeing service outcomes.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {applianceRepairTechnicianHiringFaqs.map((item) => (
            <details key={item.question} name="art-faq">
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
              Build the Technical Workforce Behind Your Appliance Service
              Network.
            </h2>
            <p>
              Tell GigKaro what equipment your professionals will service and
              where they are needed.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for technical
              suitability unless otherwise agreed.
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
            id="appliance-repair-technician-hiring-form"
            sourcePage={SOURCE}
            roleOptions={applianceTechnicianRoleOptions}
            submitLabel="Start Appliance Technician Recruitment"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need appliance technicians?</strong>
          <small>Share equipment categories and area</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_appliance_cta", "#final-cta")
          }
        >
          Hire Technicians
        </a>
      </div>
    </article>
  );
}
