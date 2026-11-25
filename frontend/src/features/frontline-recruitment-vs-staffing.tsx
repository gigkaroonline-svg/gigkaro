"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  Scale,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  frontlineRecruitmentVsStaffingComparison,
  frontlineRecruitmentVsStaffingFaqs,
  frontlineRecruitmentVsStaffingPath,
  frontlineRecruitmentVsStaffingRoleOptions,
} from "@/data/frontline-recruitment-vs-staffing";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = frontlineRecruitmentVsStaffingPath;

const recruitmentFits = [
  "Hire workers directly.",
  "Manage its own employee or gig worker relationships.",
  "Control selection and onboarding.",
  "Establish internal workforce processes.",
  "Recruit across several operating locations.",
] as const;

const decisionQuestions = [
  {
    n: "01",
    title: "Who will employ or engage the worker?",
  },
  {
    n: "02",
    title: "Who will manage payroll and statutory obligations?",
  },
  {
    n: "03",
    title: "Who will supervise daily work?",
  },
  {
    n: "04",
    title: "What happens if a worker leaves?",
  },
  {
    n: "05",
    title: "What commercial and contractual responsibilities apply?",
  },
] as const;

const relatedLinks = [
  { label: "Bulk Frontline Hiring", href: "/bulk-frontline-hiring/" },
  {
    label: "Multi-City Workforce Hiring",
    href: "/multi-city-workforce-hiring/",
  },
  {
    label: "Frontline Hiring Readiness",
    href: "/tools/frontline-hiring-readiness/",
  },
  {
    label: "New City Workforce Launch Checklist",
    href: "/resources/new-city-workforce-launch-checklist/",
  },
  {
    label: "Frontline Workforce Attrition Planning",
    href: "/frontline-workforce-attrition-planning/",
  },
] as const;

export function FrontlineRecruitmentVsStaffingPage() {
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function startRecruitmentDiscussion(cta: string) {
    setDraft({
      eligibility:
        "Frontline recruitment enquiry from the recruitment vs staffing comparison page. Employer is evaluating a recruitment-led workforce model. Not a staffing, EOR or payroll outsourcing request unless separately confirmed.",
      additionalRequirements:
        "Context: comparing frontline recruitment vs staffing. Employer wants to discuss GigKaro recruitment for defined roles and work locations.",
    });
    trackEmployerCta(SOURCE, cta, "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="dwe-page frvs-page">
      <div className="dph-employer-bar">
        <div className="container dph-employer-bar-inner">
          <span>
            <Building2 size={15} aria-hidden />
            Employer hiring
          </span>
          <nav aria-label="Related employer pages">
            {relatedLinks.slice(0, 5).map((link) => (
              <Link key={link.href} href={link.href} prefetch={false}>
                {link.label}
              </Link>
            ))}
          </nav>
        </div>
      </div>

      <section className="dwe-hero">
        <div className="container dwe-hero-grid">
          <div className="dwe-hero-copy">
            <Breadcrumb
              items={[{ label: "Frontline Recruitment vs Staffing" }]}
            />
            <p className="eyebrow">WORKFORCE SOURCING MODEL COMPARISON</p>
            <h1>
              Recruitment Finds the People. Staffing Can Change Who Manages
              Them.
            </h1>
            <p className="dss-lead">
              Businesses hiring frontline workers often encounter two different
              approaches: recruitment services and staffing arrangements.
            </p>
            <p>Both can help organizations access workers.</p>
            <p>
              But they may differ in employment relationships, payroll
              responsibilities, supervision, contractual obligations and pricing.
            </p>
            <p>
              Understanding these differences helps employers select a workforce
              model that fits their operating requirements.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={(e) => {
                  e.preventDefault();
                  startRecruitmentDiscussion("discuss_frontline_recruitment");
                }}
              >
                Discuss Frontline Recruitment
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#comparison-table"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "compare_the_models",
                    "#comparison-table",
                  )
                }
              >
                Compare the Models
              </a>
            </div>
            <p className="dph-support-line">
              Direct recruitment | Contract staffing | Workforce responsibilities
            </p>
          </div>

          <aside
            className="dwe-hero-panel frvs-hero-panel"
            aria-label="Side-by-side model comparison"
          >
            <div className="dwe-hero-panel-head">
              <Scale size={16} aria-hidden />
              <div>
                <strong>Model snapshot</strong>
                <span>
                  Neutral comparison — neither model is universally superior
                </span>
              </div>
            </div>
            <div className="frvs-hero-compare">
              <article>
                <span className="icon-tile blue" aria-hidden>
                  <Users size={18} />
                </span>
                <strong>Recruitment</strong>
                <p>
                  Identifies and introduces candidates for the employer&apos;s
                  vacancies. The employer generally manages selection,
                  employment or engagement, and day-to-day work arrangements.
                </p>
              </article>
              <article>
                <span className="icon-tile teal" aria-hidden>
                  <ClipboardList size={18} />
                </span>
                <strong>Staffing</strong>
                <p>
                  Can involve a third-party provider supplying workers under a
                  defined contractual arrangement. Employment, payroll or
                  administration responsibilities depend on the agreement.
                </p>
              </article>
            </div>
            <p>
              Exact responsibilities vary by contract and applicable law. Use
              the table below for a structured comparison.
            </p>
          </aside>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The core difference</p>
        <h2>Recruitment and Staffing Solve Related but Different Problems.</h2>
        <div className="frvs-definition-grid">
          <article>
            <h3>Recruitment</h3>
            <ol className="frvs-numbered-points">
              <li>
                <span aria-hidden>01</span>
                <p>
                  Focuses on identifying and introducing candidates for an
                  employer&apos;s vacancies.
                </p>
              </li>
              <li>
                <span aria-hidden>02</span>
                <p>
                  The employer generally manages selection, employment or
                  engagement, and day-to-day work arrangements.
                </p>
              </li>
            </ol>
          </article>
          <article>
            <h3>Staffing</h3>
            <ol className="frvs-numbered-points">
              <li>
                <span aria-hidden>01</span>
                <p>
                  Can involve a third-party provider supplying workers under a
                  defined contractual arrangement.
                </p>
              </li>
              <li>
                <span aria-hidden>02</span>
                <p>
                  Depending on the agreement, the staffing provider may have
                  responsibilities relating to employment, payroll or workforce
                  administration.
                </p>
              </li>
              <li>
                <span aria-hidden>03</span>
                <p>
                  The exact arrangement varies by contract and applicable law.
                </p>
              </li>
            </ol>
          </article>
        </div>
      </section>

      <section
        className="container section dph-block"
        id="comparison-table"
      >
        <p className="eyebrow">Signature comparison</p>
        <h2>Frontline Recruitment vs Staffing</h2>
        <p className="dph-section-intro">
          This is a general comparison. Specific responsibilities must be
          determined from the contract and applicable employment laws.
        </p>

        <div
          className="frvs-table-wrap"
          role="region"
          aria-label="Frontline recruitment versus staffing comparison"
        >
          <table className="frvs-table">
            <thead>
              <tr>
                <th scope="col">Dimension</th>
                <th scope="col">Recruitment</th>
                <th scope="col">Staffing</th>
              </tr>
            </thead>
            <tbody>
              {frontlineRecruitmentVsStaffingComparison.map((row) => (
                <tr key={row.dimension}>
                  <th scope="row">{row.dimension}</th>
                  <td data-label="Recruitment">{row.recruitment}</td>
                  <td data-label="Staffing">{row.staffing}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        <div className="frvs-mobile-cards" aria-hidden="false">
          {frontlineRecruitmentVsStaffingComparison.map((row) => (
            <article key={`card-${row.dimension}`}>
              <h3>{row.dimension}</h3>
              <dl>
                <div>
                  <dt>Recruitment</dt>
                  <dd>{row.recruitment}</dd>
                </div>
                <div>
                  <dt>Staffing</dt>
                  <dd>{row.staffing}</dd>
                </div>
              </dl>
            </article>
          ))}
        </div>

        <aside className="dph-callout">
          <p>
            This is a general comparison. Confirm responsibilities from your contract and applicable employment laws.
          </p>
        </aside>
      </section>

      <section className="container section dph-block frvs-fit-band">
        <p className="eyebrow">When each model may fit</p>
        <h2>Choose the Arrangement That Matches How You Want to Operate.</h2>
        <div className="frvs-fit-columns">
          <article className="frvs-fit-column">
            <h3>Choose Recruitment When You Want to Build Your Own Workforce.</h3>
            <p>
              Recruitment may be appropriate when a business wants to:
            </p>
            <ul className="frvs-point-list">
              {recruitmentFits.map((item) => (
                <li key={item}>{item}</li>
              ))}
            </ul>
            <p className="frvs-fit-note">
              The business must still account for recruitment effort, worker
              management and applicable legal obligations.
            </p>
          </article>
          <article className="frvs-fit-column frvs-fit-column-alt">
            <h3>
              Choose Staffing When the Contractual Workforce Arrangement Matters.
            </h3>
            <ul className="frvs-point-list">
              <li>
                Staffing may be appropriate when a business requires a defined
                third-party workforce supply arrangement.
              </li>
              <li>
                The scope can include different combinations of worker sourcing,
                employment administration and other agreed services.
              </li>
              <li>
                Businesses should examine the actual agreement rather than assume
                that all staffing providers offer identical responsibilities.
              </li>
            </ul>
          </article>
        </div>
      </section>

      <section className="container section dph-block frvs-visual-band">
        <div className="mswe-visual-grid">
          <figure className="mswe-visual">
            <img
              src="/images/hiring/bulk-frontline-hiring.jpg"
              alt="Employer and hiring facilitator reviewing frontline workforce requirements"
              width={1200}
              height={800}
              decoding="async"
            />
            <figcaption>
              Frontline hiring model comparison for recruitment planning.
            </figcaption>
          </figure>
          <div>
            <p className="eyebrow">How GigKaro fits</p>
            <h2>GigKaro Focuses on Frontline Recruitment Requirements.</h2>
            <p>
              GigKaro&apos;s stated proposition is success-based gig and
              frontline hiring.
            </p>
            <p>
              It helps employers explore local candidate recruitment for defined
              roles and work locations.
            </p>
            <p>
              This page does not describe GigKaro as an employer-of-record,
              payroll outsourcing provider or contract staffing operator unless
              those services are separately verified and contractually available.
            </p>
            <a
              className="button button-primary"
              href="#final-cta"
              onClick={(e) => {
                e.preventDefault();
                startRecruitmentDiscussion("explore_gigkaro_recruitment");
              }}
            >
              Explore GigKaro Recruitment
              <ArrowRight size={16} aria-hidden />
            </a>
          </div>
        </div>
      </section>

      <section className="dwe-framework-band" id="decision-framework">
        <div className="container section dph-block">
          <p className="eyebrow">Decision framework</p>
          <h2>Five Questions Before Choosing a Workforce Model</h2>
          <p className="dph-section-intro">
            A clear answer to these questions is more useful than choosing a
            provider based on terminology alone.
          </p>
          <div className="dwe-framework-grid">
            {decisionQuestions.map((item) => (
              <article key={item.n}>
                <span>{item.n}</span>
                <h3>{item.title}</h3>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {frontlineRecruitmentVsStaffingFaqs.map((item) => (
            <details key={item.question} name="frvs-faq">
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
            <h2>Choose the Workforce Model That Fits Your Operations.</h2>
            <p>
              If your business needs to recruit frontline workers across
              locations, share your requirements with GigKaro.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Success-based commercial terms must be confirmed in
              the actual employer agreement. Employers remain responsible for
              eligibility, suitability and onboarding decisions unless otherwise
              agreed.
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
            id="frontline-recruitment-vs-staffing-form"
            sourcePage={SOURCE}
            roleOptions={frontlineRecruitmentVsStaffingRoleOptions}
            submitLabel="Discuss Your Hiring Model"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Evaluating recruitment vs staffing?</strong>
          <small>Discuss a frontline recruitment model</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={(e) => {
            e.preventDefault();
            startRecruitmentDiscussion("sticky_discuss_hiring_model");
          }}
        >
          Discuss Model
        </a>
      </div>
    </article>
  );
}
