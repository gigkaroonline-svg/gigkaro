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
  homeCleaningExperienceOptions,
  homeCleaningRoleOptions,
  homeCleaningScheduleOptions,
  homeCleaningStaffHiringFaqs,
  homeCleaningStaffHiringPath,
} from "@/data/home-cleaning-staff-hiring";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = homeCleaningStaffHiringPath;

const categories = [
  {
    title: "Home Cleaning Professionals",
    body: "For routine residential cleaning requirements.",
  },
  {
    title: "Deep Cleaning Personnel",
    body: "For relevant intensive cleaning tasks.",
  },
  {
    title: "Kitchen Cleaning Staff",
    body: "For kitchen-specific cleaning responsibilities.",
  },
  {
    title: "Bathroom Cleaning Personnel",
    body: "For relevant bathroom cleaning tasks.",
  },
  {
    title: "Residential Housekeeping Staff",
    body: "For ongoing housekeeping requirements.",
  },
  {
    title: "Cleaning Team Support",
    body: "For relevant coordination and operational assistance.",
  },
] as const;

const useCases = [
  {
    title: "At-Home Cleaning Platforms",
    body: "Recruitment for neighborhood-based service networks.",
  },
  {
    title: "Residential Cleaning Companies",
    body: "Hiring for routine or specialized cleaning services.",
  },
  {
    title: "Housekeeping Service Providers",
    body: "Recruitment for relevant residential housekeeping roles.",
  },
  {
    title: "Multi-City Service Businesses",
    body: "Location-specific workforce planning.",
  },
  {
    title: "New Service Category Launches",
    body: "Hiring requirements for additional cleaning offerings.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the service.",
    body: "Describe cleaning responsibilities and operating conditions.",
  },
  {
    n: "02",
    title: "Specify the workforce requirement.",
    body: "Confirm headcount and service areas.",
  },
  {
    n: "03",
    title: "Clarify eligibility.",
    body: "Share experience, training and schedule expectations.",
  },
  {
    n: "04",
    title: "Explore recruitment options.",
    body: "GigKaro assesses relevant candidate sourcing channels.",
  },
  {
    n: "05",
    title: "Conduct employer evaluation.",
    body: "The business confirms suitability and required checks.",
  },
] as const;

const relatedLinks = [
  {
    label: "Home Services Professional Hiring",
    href: "/home-services-professional-hiring/",
  },
  {
    label: "Pest Control Technician Hiring",
    href: "/pest-control-technician-hiring/",
  },
  { label: "Carpenter Hiring", href: "/carpenter-hiring/" },
  { label: "Plumber Hiring", href: "/plumber-hiring/" },
] as const;

export function HomeCleaningStaffHiringPage() {
  const [brief, setBrief] = useState({
    serviceCategory: "",
    city: "",
    areaPincode: "",
    headcount: "",
    experience: "",
    schedule: "",
    equipmentTraining: "",
    joiningDate: "",
  });
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function applyBrief() {
    const eligibilityParts = [
      brief.experience ? `Experience: ${brief.experience}` : null,
      brief.schedule ? `Schedule: ${brief.schedule}` : null,
      brief.equipmentTraining.trim()
        ? `Equipment / training: ${brief.equipmentTraining.trim()}`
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
      "cleaning_workforce_planner_continue",
      "#final-cta",
    );
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="hcl-page">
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

      <section className="hcl-hero">
        <div className="container hcl-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Home Cleaning Staff Hiring" }]} />
            <p className="eyebrow">HOME CLEANING WORKFORCE</p>
            <h1>A Clean Home Starts With the People Behind the Service.</h1>
            <p className="dss-lead">A cleaning service may be booked online.</p>
            <p>
              But the actual experience depends on people who understand the
              work, follow appropriate procedures and arrive at the service
              location.
            </p>
            <p>
              For businesses operating residential cleaning services, recruitment
              must account for the type of work, operating area and expectations
              of the role.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for home
              cleaning professionals and relevant service personnel.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_home_cleaning_professionals",
                    "#final-cta",
                  )
                }
              >
                Hire Home Cleaning Professionals
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#categories"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_cleaning_workforce_categories",
                    "#categories",
                  )
                }
              >
                Explore Cleaning Workforce Categories
              </a>
            </div>
          </div>
          <div className="hcl-hero-side">
            <figure className="hcl-hero-visual hcl-hero-visual--portrait">
              <img
                src="/images/hiring/home-cleaning-staff-hiring.jpg"
                alt="Indian home cleaning professional working respectfully in a residential setting"
                width={765}
                height={1024}
                decoding="async"
              />
              <figcaption>
                Respectful residential service context — not a stereotypical or
                demeaning portrayal.
              </figcaption>
            </figure>
            <aside
              className="hcl-hero-selector"
              aria-label="Restrained cleaning service-category selector"
            >
              <p className="eyebrow">Service category</p>
              <strong>Select cleaning focus</strong>
              <div className="hcl-category-chips" role="list">
                {homeCleaningRoleOptions.slice(0, 4).map((role) => (
                  <button
                    key={role}
                    type="button"
                    role="listitem"
                    className={
                      brief.serviceCategory === role
                        ? "hcl-chip is-active"
                        : "hcl-chip"
                    }
                    onClick={() => {
                      setBrief((prev) => ({ ...prev, serviceCategory: role }));
                      trackEmployerCta(
                        SOURCE,
                        "hero_cleaning_category_select",
                        "#cleaning-planner",
                      );
                    }}
                  >
                    {role}
                  </button>
                ))}
              </div>
              <a
                className="button button-primary"
                href="#cleaning-planner"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "open_cleaning_planner",
                    "#cleaning-planner",
                  )
                }
              >
                Open workforce planner
                <ArrowRight size={15} aria-hidden />
              </a>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The business problem</p>
        <h2>A Service Experience Depends on Workforce Readiness.</h2>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Service mix</span>
            <p>
              Cleaning businesses may offer routine home cleaning, deep
              cleaning, move-in cleaning or other specialized services.
              Different services involve different tools, procedures and work
              conditions.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Hiring context</span>
            <p>
              A company expanding into a new neighborhood may need additional
              professionals. Another may require workers for recurring
              appointments. Recruitment should therefore reflect the service
              model and actual job responsibilities.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Employers should communicate expectations clearly and provide
            appropriate training, equipment and safety procedures.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Workforce categories</p>
          <h2>Recruitment Across Residential Cleaning Services</h2>
          <p className="dph-section-intro">
            Use of chemicals and equipment requires appropriate training and
            safety precautions.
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
        <p className="eyebrow">Local service coverage</p>
        <h2>Every Service Zone Needs a Workforce Plan.</h2>
        <p>
          A home cleaning business may operate across multiple neighborhoods.
          Its workforce requirements can vary according to service category,
          operating schedule and reporting arrangements.
        </p>
        <p>
          GigKaro&apos;s hyperlocal recruitment approach helps employers define
          requirements by city, area and role.
        </p>
      </section>

      <section className="container section dph-block" id="cleaning-planner">
        <p className="eyebrow">Signature module</p>
        <h2>Cleaning Service Workforce Planner</h2>
        <p>
          Make service category and multi-area inputs clear before submitting
          the full employer enquiry.
        </p>
        <div className="dss-brief panel hcl-planner">
          <div className="dss-brief-copy">
            <h3>
              <ClipboardList size={18} aria-hidden /> Service-zone hiring
              planner
            </h3>
            <p>
              Category and operating area first — then headcount and schedule.
            </p>
          </div>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="hcl-category">Cleaning service category</label>
              <select
                id="hcl-category"
                value={brief.serviceCategory}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    serviceCategory: e.target.value,
                  }))
                }
              >
                <option value="">Select category</option>
                {homeCleaningRoleOptions.map((role) => (
                  <option key={role} value={role}>
                    {role}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="hcl-experience">Experience expectations</label>
              <select
                id="hcl-experience"
                value={brief.experience}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    experience: e.target.value,
                  }))
                }
              >
                <option value="">Select experience</option>
                {homeCleaningExperienceOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="hcl-city">Operating city</label>
              <input
                id="hcl-city"
                value={brief.city}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, city: e.target.value }))
                }
                placeholder="e.g. Mumbai"
              />
            </div>
            <div className="form-field">
              <label htmlFor="hcl-area">Service area</label>
              <input
                id="hcl-area"
                value={brief.areaPincode}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    areaPincode: e.target.value,
                  }))
                }
                placeholder="e.g. Andheri West / 400053"
              />
            </div>
            <div className="form-field">
              <label htmlFor="hcl-count">Required professionals</label>
              <input
                id="hcl-count"
                type="number"
                min={1}
                max={10000}
                value={brief.headcount}
                onChange={(e) =>
                  setBrief((prev) => ({ ...prev, headcount: e.target.value }))
                }
                placeholder="e.g. 12"
              />
            </div>
            <div className="form-field">
              <label htmlFor="hcl-schedule">
                Shift or appointment schedule
              </label>
              <select
                id="hcl-schedule"
                value={brief.schedule}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    schedule: e.target.value,
                  }))
                }
              >
                <option value="">Select schedule</option>
                {homeCleaningScheduleOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="hcl-joining">Expected joining date</label>
              <input
                id="hcl-joining"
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
              <label htmlFor="hcl-equipment">
                Equipment or training requirements
              </label>
              <textarea
                id="hcl-equipment"
                value={brief.equipmentTraining}
                onChange={(e) =>
                  setBrief((prev) => ({
                    ...prev,
                    equipmentTraining: e.target.value,
                  }))
                }
                placeholder="Tools, chemicals, PPE, safety procedures, onboarding notes"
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
          <h2>Where Cleaning Workforce Recruitment Fits</h2>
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
          <h2>From Cleaning Requirement to Employer Evaluation</h2>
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
                "share_cleaning_workforce_requirement",
                "#final-cta",
              )
            }
          >
            Share Your Cleaning Workforce Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Recruitment That Starts With the Service Location.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro focuses on local frontline workforce requirements. For
            cleaning service businesses, the operating area and type of service
            are important recruitment inputs.
          </li>
          <li>
            The objective is to help employers describe those needs clearly and
            explore relevant local recruitment opportunities.
          </li>
          <li>
            GigKaro should not be presented as training cleaning professionals,
            managing customer service delivery or guaranteeing worker
            availability.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {homeCleaningStaffHiringFaqs.map((item) => (
            <details key={item.question} name="hcl-faq">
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
            <h2>Build the Workforce Behind Every Cleaning Appointment.</h2>
            <p>
              Tell GigKaro what services you provide and where you need
              professionals.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for training, safety
              procedures and suitability checks unless otherwise agreed.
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
            id="home-cleaning-staff-hiring-form"
            sourcePage={SOURCE}
            roleOptions={homeCleaningRoleOptions}
            submitLabel="Start Home Cleaning Recruitment"
            draft={draft}
            extraFields={["eligibility", "shiftSchedule"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need home cleaning staff?</strong>
          <small>Share service area and headcount</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_cleaning_cta", "#final-cta")
          }
        >
          Hire Cleaning Staff
        </a>
      </div>
    </article>
  );
}
