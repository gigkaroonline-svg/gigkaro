"use client";

import { useMemo, useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  ClipboardList,
  MapPin,
  Plus,
  Trash2,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  frontlineWorkforceAttritionPlanningFaqs,
  frontlineWorkforceAttritionPlanningPath,
  frontlineWorkforceAttritionPlanningPeriodOptions,
  frontlineWorkforceAttritionPlanningRoleOptions,
} from "@/data/frontline-workforce-attrition-planning";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = frontlineWorkforceAttritionPlanningPath;

type LocationRow = {
  id: string;
  location: string;
  headcount: string;
  attritionRate: string;
  additionalPositions: string;
  approvedVacancies: string;
};

const continuityFramework = [
  {
    stage: "01",
    title: "Review Existing Headcount",
    body: "Identify active workers by location and role.",
  },
  {
    stage: "02",
    title: "Review Historical Exits",
    body: "Use available internal attrition data.",
  },
  {
    stage: "03",
    title: "Estimate Replacement Needs",
    body: "Apply transparent assumptions.",
  },
  {
    stage: "04",
    title: "Add Growth Requirements",
    body: "Separate expansion vacancies from replacements.",
  },
  {
    stage: "05",
    title: "Prepare Recruitment Briefs",
    body: "Define roles, locations, eligibility and joining priorities.",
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
    label: "Gig Workforce Planner",
    href: "/tools/gig-workforce-planner/",
  },
] as const;

let rowSeq = 0;

function nextRowId() {
  rowSeq += 1;
  return `fwap-loc-${rowSeq}`;
}

function createLocationRow(seed?: Partial<LocationRow>): LocationRow {
  return {
    id: nextRowId(),
    location: seed?.location || "",
    headcount: seed?.headcount || "",
    attritionRate: seed?.attritionRate || "",
    additionalPositions: seed?.additionalPositions || "",
    approvedVacancies: seed?.approvedVacancies || "",
  };
}

function parseNonNegative(value: string): number {
  const cleaned = value.replace(/,/g, "").trim();
  if (!cleaned) return 0;
  const n = Number(cleaned);
  return Number.isFinite(n) && n >= 0 ? n : 0;
}

/**
 * Rounding rule (disclosed in UI): estimated departures are rounded to the
 * nearest whole person using standard half-up rounding (Math.round).
 */
function estimateDepartures(headcount: number, attritionPercent: number) {
  return Math.round(headcount * (attritionPercent / 100));
}

function estimateRequirement(
  departures: number,
  additional: number,
  vacancies: number,
) {
  return departures + additional + vacancies;
}

type Estimate = {
  headcount: number;
  attritionPercent: number;
  additional: number;
  vacancies: number;
  departures: number;
  requirement: number;
  hasInputs: boolean;
};

function computeEstimate(inputs: {
  headcount: string;
  attritionRate: string;
  additionalPositions: string;
  approvedVacancies: string;
}): Estimate {
  const headcount = parseNonNegative(inputs.headcount);
  const attritionPercent = parseNonNegative(inputs.attritionRate);
  const additional = parseNonNegative(inputs.additionalPositions);
  const vacancies = parseNonNegative(inputs.approvedVacancies);
  const departures = estimateDepartures(headcount, attritionPercent);
  const requirement = estimateRequirement(departures, additional, vacancies);
  const hasInputs =
    inputs.headcount.trim() !== "" ||
    inputs.attritionRate.trim() !== "" ||
    inputs.additionalPositions.trim() !== "" ||
    inputs.approvedVacancies.trim() !== "";

  return {
    headcount,
    attritionPercent,
    additional,
    vacancies,
    departures,
    requirement,
    hasInputs,
  };
}

export function FrontlineWorkforceAttritionPlanningPage() {
  const [headcount, setHeadcount] = useState("200");
  const [attritionRate, setAttritionRate] = useState("10");
  const [additionalPositions, setAdditionalPositions] = useState("20");
  const [approvedVacancies, setApprovedVacancies] = useState("5");
  const [planningPeriod, setPlanningPeriod] = useState("Next 90 days");
  const [locationRows, setLocationRows] = useState<LocationRow[]>([
    createLocationRow({ location: "" }),
  ]);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  const overall = useMemo(
    () =>
      computeEstimate({
        headcount,
        attritionRate,
        additionalPositions,
        approvedVacancies,
      }),
    [headcount, attritionRate, additionalPositions, approvedVacancies],
  );

  const locationEstimates = useMemo(
    () =>
      locationRows.map((row) => ({
        row,
        estimate: computeEstimate({
          headcount: row.headcount,
          attritionRate: row.attritionRate,
          additionalPositions: row.additionalPositions,
          approvedVacancies: row.approvedVacancies,
        }),
      })),
    [locationRows],
  );

  const locationTotals = useMemo(() => {
    return locationEstimates.reduce(
      (acc, item) => {
        if (!item.estimate.hasInputs && !item.row.location.trim()) return acc;
        return {
          departures: acc.departures + item.estimate.departures,
          requirement: acc.requirement + item.estimate.requirement,
          filledRows: acc.filledRows + (item.estimate.hasInputs ? 1 : 0),
        };
      },
      { departures: 0, requirement: 0, filledRows: 0 },
    );
  }, [locationEstimates]);

  function updateLocation(id: string, patch: Partial<LocationRow>) {
    setLocationRows((prev) =>
      prev.map((row) => (row.id === id ? { ...row, ...patch } : row)),
    );
  }

  function continueToEnquiry(cta: string) {
    const locationLines = locationEstimates
      .filter(
        (item) => item.row.location.trim() || item.estimate.hasInputs,
      )
      .map((item, index) => {
        const parts = [
          `Location ${index + 1}: ${item.row.location.trim() || "TBD"}`,
          `headcount ${item.estimate.headcount}`,
          `attrition ${item.estimate.attritionPercent}%`,
          `estimated departures ${item.estimate.departures}`,
          `additional ${item.estimate.additional}`,
          `approved vacancies ${item.estimate.vacancies}`,
          `estimated recruitment requirement ${item.estimate.requirement}`,
        ];
        return parts.join(" · ");
      });

    setDraft({
      headcount: String(overall.requirement),
      eligibility:
        "Frontline replacement hiring enquiry from the attrition planning page. Planning estimate only — not predictive attrition software or a fulfillment guarantee.",
      additionalRequirements: [
        `Planning period: ${planningPeriod || "Not specified"}`,
        `Overall current headcount: ${overall.headcount}`,
        `Expected attrition rate: ${overall.attritionPercent}%`,
        `Estimated departures (rounded): ${overall.departures}`,
        `Planned additional positions: ${overall.additional}`,
        `Current approved vacancies: ${overall.vacancies}`,
        `Estimated recruitment requirement: ${overall.requirement}`,
        "Rounding rule: departures = round(headcount × attrition rate).",
        "Assumption: vacancy and growth inputs are distinct; estimated departures are not already included in approved vacancies.",
        locationLines.length
          ? `Location-level rows:\n${locationLines.join("\n")}`
          : null,
      ]
        .filter(Boolean)
        .join("\n"),
    });
    trackEmployerCta(SOURCE, cta, "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="dwe-page fwap-page">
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
              items={[{ label: "Frontline Workforce Attrition Planning" }]}
            />
            <p className="eyebrow">WORKFORCE CONTINUITY PLANNING</p>
            <h1>Hiring Is Not Finished When the First Team Joins.</h1>
            <p className="dss-lead">
              Frontline operations depend on people continuing to work across
              stores, facilities, service zones and field locations.
            </p>
            <p>
              When workers leave, businesses may need replacement recruitment to
              maintain their intended workforce levels.
            </p>
            <p>
              Planning for attrition helps employers understand potential hiring
              requirements before vacancies accumulate.
            </p>
            <p>
              GigKaro helps businesses explore local recruitment for replacement
              and additional frontline workforce needs.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#estimator"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "plan_replacement_hiring",
                    "#estimator",
                  )
                }
              >
                Plan Replacement Hiring
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#what-it-means"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "understand_attrition_planning",
                    "#what-it-means",
                  )
                }
              >
                Understand Attrition Planning
              </a>
            </div>
            <p className="dph-support-line">
              Replacement hiring | Location continuity | Transparent planning
              assumptions
            </p>
          </div>

          <aside
            className="dwe-hero-panel fwap-hero-panel"
            aria-label="Replacement hiring preview"
          >
            <div className="dwe-hero-panel-head">
              <ClipboardList size={16} aria-hidden />
              <div>
                <strong>Replacement preview</strong>
                <span>
                  Editable planning inputs — not industry attrition benchmarks
                </span>
              </div>
            </div>
            <dl className="fwap-hero-stats">
              <div>
                <dt>Current headcount</dt>
                <dd>{overall.headcount || "—"}</dd>
              </div>
              <div>
                <dt>Expected attrition</dt>
                <dd>
                  {attritionRate.trim() ? `${overall.attritionPercent}%` : "—"}
                </dd>
              </div>
              <div>
                <dt>Estimated departures</dt>
                <dd>{overall.hasInputs ? overall.departures : "—"}</dd>
              </div>
              <div>
                <dt>Recruitment requirement</dt>
                <dd>{overall.hasInputs ? overall.requirement : "—"}</dd>
              </div>
            </dl>
            <p>
              Use the estimator below to adjust headcount, exits, growth and
              approved vacancies. No personal contact details are required to
              calculate.
            </p>
          </aside>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The continuity challenge</p>
        <h2>Workforce Requirements Change After Joining.</h2>
        <p>
          A business may recruit an initial team for a new location.
        </p>
        <p>
          Over time, employees may resign, change roles or leave for other
          reasons.
        </p>
        <p>The organization may also expand its operations.</p>
        <p>These changes affect workforce requirements.</p>
        <aside className="dph-callout">
          <p>
            A practical hiring plan should distinguish replacement vacancies
            from additional growth-related positions.
          </p>
        </aside>
      </section>

      <section className="container section dph-block" id="what-it-means">
        <p className="eyebrow">What attrition planning means</p>
        <h2>From Current Headcount to Future Hiring Requirements.</h2>
        <p>
          Workforce attrition planning involves estimating how many workers may
          leave during a defined period.
        </p>
        <p>
          Businesses can use their own historical records and operating
          assumptions.
        </p>
        <p>
          The objective is not to predict every individual departure.
        </p>
        <p>
          It is to prepare a reasonable recruitment plan using available
          information.
        </p>
      </section>

      <section className="container section dph-block" id="estimator">
        <p className="eyebrow">Signature module</p>
        <h2>Calculate an Illustrative Replacement Requirement.</h2>
        <p className="dph-section-intro">
          Frontline Replacement Hiring Estimator — transparent arithmetic from
          your inputs. These values are illustrative and are not an industry
          benchmark.
        </p>

        <div className="dss-brief panel fwap-estimator">
          <div className="dss-brief-copy">
            <h3>Overall planning inputs</h3>
            <p>
              Estimated departures = current headcount × expected attrition rate
              (rounded to whole people). Estimated recruitment requirement =
              estimated departures + planned additional positions + current
              approved vacancies.
            </p>
          </div>

          <div className="fwap-grid">
            <div className="form-field">
              <label htmlFor="fwap-headcount">Current workforce headcount</label>
              <input
                id="fwap-headcount"
                inputMode="numeric"
                value={headcount}
                onChange={(e) => setHeadcount(e.target.value)}
                placeholder="e.g. 200"
              />
            </div>
            <div className="form-field">
              <label htmlFor="fwap-attrition">
                Expected attrition rate for the selected period (%)
              </label>
              <input
                id="fwap-attrition"
                inputMode="decimal"
                value={attritionRate}
                onChange={(e) => setAttritionRate(e.target.value)}
                placeholder="e.g. 10"
              />
            </div>
            <div className="form-field">
              <label htmlFor="fwap-additional">
                Planned additional positions
              </label>
              <input
                id="fwap-additional"
                inputMode="numeric"
                value={additionalPositions}
                onChange={(e) => setAdditionalPositions(e.target.value)}
                placeholder="e.g. 20"
              />
            </div>
            <div className="form-field">
              <label htmlFor="fwap-vacancies">
                Current approved vacancies
              </label>
              <input
                id="fwap-vacancies"
                inputMode="numeric"
                value={approvedVacancies}
                onChange={(e) => setApprovedVacancies(e.target.value)}
                placeholder="e.g. 5"
              />
            </div>
            <div className="form-field fwap-span-2">
              <label htmlFor="fwap-period">Planning period</label>
              <select
                id="fwap-period"
                value={planningPeriod}
                onChange={(e) => setPlanningPeriod(e.target.value)}
              >
                {frontlineWorkforceAttritionPlanningPeriodOptions.map(
                  (option) => (
                    <option key={option} value={option}>
                      {option}
                    </option>
                  ),
                )}
              </select>
            </div>
          </div>

          <div className="fwap-results" aria-live="polite">
            <article>
              <h4>Estimated departures</h4>
              <p>{overall.hasInputs ? overall.departures : "—"}</p>
              <small>
                {overall.headcount} × {overall.attritionPercent}% → rounded
              </small>
            </article>
            <article>
              <h4>Estimated recruitment requirement</h4>
              <p>{overall.hasInputs ? overall.requirement : "—"}</p>
              <small>
                {overall.departures} + {overall.additional} +{" "}
                {overall.vacancies}
              </small>
            </article>
          </div>

          <aside className="fwap-assumptions">
            <p>
              <strong>Rounding rule:</strong> estimated departures are rounded
              to the nearest whole person using standard half-up rounding.
            </p>
            <p>
              <strong>Important:</strong> this simple model assumes the vacancy
              and growth inputs are distinct and that estimated departures are
              not already included in approved vacancies. Avoid double-counting
              vacancies already captured in another input.
            </p>
            <p>
              Example values shown (200 headcount, 10% attrition, 20 additional,
              5 vacancies) produce 20 estimated departures and 45 estimated
              recruitment requirement. Illustrative only — not a benchmark.
            </p>
          </aside>

          <div className="fwap-estimate-cta">
            <button
              type="button"
              className="button button-primary"
              onClick={() => continueToEnquiry("estimator_continue_enquiry")}
            >
              Continue with this estimate
              <ArrowRight size={16} aria-hidden />
            </button>
          </div>
        </div>
      </section>

      <section className="container section dph-block" id="location-planning">
        <p className="eyebrow">Location-level attrition</p>
        <h2>A Company-Wide Rate Can Hide Local Requirements.</h2>
        <p>
          A business may operate several warehouses or stores. Workforce changes
          can differ by location.
        </p>
        <p>
          A useful planning model should therefore allow employers to estimate
          replacement requirements separately for each operating site.
        </p>
        <p>
          GigKaro&apos;s hyperlocal positioning supports recruitment discussions
          based on those local requirements.
        </p>

        <div className="dss-brief panel fwap-location-panel">
          <div className="dss-brief-copy">
            <h3>Optional location-level rows</h3>
            <p>
              Add operating sites to separate replacement and growth needs by
              location. Contact details are not required to use this planner.
            </p>
          </div>

          <div
            className="dwe-planner-table fwap-location-table"
            role="table"
            aria-label="Location-level replacement hiring estimator"
          >
            <div className="dwe-planner-head" role="row">
              <span role="columnheader">Location / site</span>
              <span role="columnheader">Headcount</span>
              <span role="columnheader">Attrition %</span>
              <span role="columnheader">Additional</span>
              <span role="columnheader">Vacancies</span>
              <span role="columnheader">Est. need</span>
              <span role="columnheader" className="sr-only">
                Remove
              </span>
            </div>
            {locationEstimates.map(({ row, estimate }, index) => (
              <div className="dwe-planner-row" role="row" key={row.id}>
                <div className="form-field" role="cell">
                  <label
                    className="sr-only"
                    htmlFor={`fwap-loc-${row.id}`}
                  >
                    Location {index + 1}
                  </label>
                  <input
                    id={`fwap-loc-${row.id}`}
                    value={row.location}
                    onChange={(e) =>
                      updateLocation(row.id, { location: e.target.value })
                    }
                    placeholder="City / site / pincode"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label
                    className="sr-only"
                    htmlFor={`fwap-hc-${row.id}`}
                  >
                    Headcount {index + 1}
                  </label>
                  <input
                    id={`fwap-hc-${row.id}`}
                    inputMode="numeric"
                    value={row.headcount}
                    onChange={(e) =>
                      updateLocation(row.id, { headcount: e.target.value })
                    }
                    placeholder="e.g. 40"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label
                    className="sr-only"
                    htmlFor={`fwap-rate-${row.id}`}
                  >
                    Attrition rate {index + 1}
                  </label>
                  <input
                    id={`fwap-rate-${row.id}`}
                    inputMode="decimal"
                    value={row.attritionRate}
                    onChange={(e) =>
                      updateLocation(row.id, {
                        attritionRate: e.target.value,
                      })
                    }
                    placeholder="e.g. 12"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label
                    className="sr-only"
                    htmlFor={`fwap-add-${row.id}`}
                  >
                    Additional positions {index + 1}
                  </label>
                  <input
                    id={`fwap-add-${row.id}`}
                    inputMode="numeric"
                    value={row.additionalPositions}
                    onChange={(e) =>
                      updateLocation(row.id, {
                        additionalPositions: e.target.value,
                      })
                    }
                    placeholder="e.g. 5"
                  />
                </div>
                <div className="form-field" role="cell">
                  <label
                    className="sr-only"
                    htmlFor={`fwap-vac-${row.id}`}
                  >
                    Approved vacancies {index + 1}
                  </label>
                  <input
                    id={`fwap-vac-${row.id}`}
                    inputMode="numeric"
                    value={row.approvedVacancies}
                    onChange={(e) =>
                      updateLocation(row.id, {
                        approvedVacancies: e.target.value,
                      })
                    }
                    placeholder="e.g. 2"
                  />
                </div>
                <div className="fwap-need-cell" role="cell">
                  <span>
                    {estimate.hasInputs ? estimate.requirement : "—"}
                  </span>
                  <small>
                    {estimate.hasInputs
                      ? `${estimate.departures} exits`
                      : "Enter inputs"}
                  </small>
                </div>
                <button
                  type="button"
                  className="dwe-planner-remove"
                  aria-label={`Remove location row ${index + 1}`}
                  disabled={locationRows.length === 1}
                  onClick={() =>
                    setLocationRows((prev) =>
                      prev.filter((item) => item.id !== row.id),
                    )
                  }
                >
                  <Trash2 size={16} aria-hidden />
                </button>
              </div>
            ))}
          </div>

          <div className="dwe-planner-actions">
            <button
              type="button"
              className="button button-outline"
              onClick={() => {
                setLocationRows((prev) => [...prev, createLocationRow()]);
                trackEmployerCta(SOURCE, "location_row_add");
              }}
            >
              <Plus size={16} aria-hidden />
              Add location
            </button>
            {locationTotals.filledRows > 0 ? (
              <p className="fwap-location-total">
                Location rows estimated need:{" "}
                <strong>{locationTotals.requirement}</strong> across{" "}
                {locationTotals.filledRows} site
                {locationTotals.filledRows === 1 ? "" : "s"} (
                {locationTotals.departures} estimated departures). Keep overall
                and location totals separate if you already entered company-wide
                figures above.
              </p>
            ) : null}
          </div>
        </div>
      </section>

      <section className="dwe-framework-band" id="framework">
        <div className="container section dph-block">
          <p className="eyebrow">Workforce continuity framework</p>
          <h2>Five Steps to Better Replacement Planning</h2>
          <div className="dwe-framework-grid">
            {continuityFramework.map((item) => (
              <article key={item.stage}>
                <span>{item.stage}</span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="container section dph-block fwap-visual-band">
        <div className="mswe-visual-grid">
          <figure className="mswe-visual">
            <img
              src="/images/hiring/multi-city-workforce-hiring.jpg"
              alt="Operations team reviewing multi-location frontline workforce continuity planning"
              width={1200}
              height={800}
              decoding="async"
            />
            <figcaption>
              Authentic operations planning context — replacement hiring
              discussion, not predictive attrition claims.
            </figcaption>
          </figure>
          <div>
            <p className="eyebrow">How GigKaro fits</p>
            <h2>From Replacement Planning to Local Recruitment.</h2>
            <p>
              Once a business identifies replacement vacancies, it can share the
              relevant role and location requirements.
            </p>
            <p>
              GigKaro can assess suitable candidate sourcing opportunities.
            </p>
            <p>
              GigKaro should not be presented as a workforce retention platform,
              employee monitoring system or predictive attrition software.
            </p>
            <div className="fwap-fit-points">
              <span>
                <Users size={15} aria-hidden />
                Replacement hiring briefs
              </span>
              <span>
                <MapPin size={15} aria-hidden />
                Location-specific requirements
              </span>
            </div>
          </div>
        </div>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {frontlineWorkforceAttritionPlanningFaqs.map((item) => (
            <details key={item.question} name="fwap-faq">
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
              Workforce Continuity Starts With Knowing What You May Need to
              Replace.
            </h2>
            <p>
              Build your replacement hiring requirements by role and location.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Estimator outputs are planning aids only. Employers
              remain responsible for eligibility, suitability and onboarding
              decisions unless otherwise agreed.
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
            id="frontline-workforce-attrition-planning-form"
            sourcePage={SOURCE}
            roleOptions={frontlineWorkforceAttritionPlanningRoleOptions}
            submitLabel="Discuss Frontline Replacement Hiring"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Planning replacement hiring?</strong>
          <small>Share role and location requirements</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={(e) => {
            e.preventDefault();
            continueToEnquiry("sticky_replacement_hiring");
          }}
        >
          Discuss Hiring
        </a>
      </div>
    </article>
  );
}
