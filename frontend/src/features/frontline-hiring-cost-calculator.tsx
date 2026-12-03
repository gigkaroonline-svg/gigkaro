"use client";

import { useMemo, useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  Calculator,
  ClipboardList,
  IndianRupee,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  frontlineHiringCostCalculatorFaqs,
  frontlineHiringCostCalculatorPath,
  frontlineHiringCostCalculatorRoleOptions,
} from "@/data/frontline-hiring-cost-calculator";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = frontlineHiringCostCalculatorPath;

type ScenarioId = "base" | "alternative" | "expansion";

type ScenarioInputs = {
  plannedHires: string;
  recruitmentCostPerHire: string;
  onboardingCostPerHire: string;
  fixedCampaignCost: string;
  internalRecruitmentCost: string;
};

type ScenarioConfig = {
  id: ScenarioId;
  label: string;
};

const scenarioConfigs: ScenarioConfig[] = [
  { id: "base", label: "Base Plan" },
  { id: "alternative", label: "Alternative Plan" },
  { id: "expansion", label: "Expansion Plan" },
];

const exampleScenario = (): ScenarioInputs => ({
  plannedHires: "100",
  recruitmentCostPerHire: "2000",
  onboardingCostPerHire: "500",
  fixedCampaignCost: "25000",
  internalRecruitmentCost: "15000",
});

/** Illustrative starter values only — not GigKaro pricing. */
const initialScenarios: Record<ScenarioId, ScenarioInputs> = {
  base: {
    plannedHires: "100",
    recruitmentCostPerHire: "2000",
    onboardingCostPerHire: "500",
    fixedCampaignCost: "25000",
    internalRecruitmentCost: "15000",
  },
  alternative: {
    plannedHires: "60",
    recruitmentCostPerHire: "2800",
    onboardingCostPerHire: "700",
    fixedCampaignCost: "18000",
    internalRecruitmentCost: "12000",
  },
  expansion: {
    plannedHires: "180",
    recruitmentCostPerHire: "1800",
    onboardingCostPerHire: "450",
    fixedCampaignCost: "40000",
    internalRecruitmentCost: "22000",
  },
};

const costComponents = [
  {
    title: "Recruitment Cost",
    body: "Expenses associated with candidate sourcing and recruitment.",
    Icon: Users,
  },
  {
    title: "Internal Recruitment Effort",
    body: "Relevant internal staffing or coordination costs.",
    Icon: ClipboardList,
  },
  {
    title: "Onboarding Cost",
    body: "Expenses related to bringing new workers into the business.",
    Icon: Building2,
  },
  {
    title: "Campaign or Setup Cost",
    body: "Fixed costs associated with a recruitment initiative.",
    Icon: Calculator,
  },
] as const;

const relatedLinks = [
  { label: "Bulk Frontline Hiring", href: "/bulk-frontline-hiring/" },
  {
    label: "Gig Workforce Planner",
    href: "/tools/gig-workforce-planner/",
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

function parseAmount(value: string): number {
  const cleaned = value.replace(/,/g, "").trim();
  if (!cleaned) return 0;
  const n = Number(cleaned);
  return Number.isFinite(n) && n >= 0 ? n : 0;
}

function formatInr(amount: number): string {
  return new Intl.NumberFormat("en-IN", {
    style: "currency",
    currency: "INR",
    maximumFractionDigits: 0,
  }).format(amount);
}

type ScenarioTotals = {
  plannedHires: number;
  variableCostPerHire: number;
  variableHiringCost: number;
  fixedCost: number;
  totalHiringCost: number;
  averageCostPerHire: number | null;
  hasZeroHires: boolean;
  hasInputs: boolean;
};

function computeScenario(inputs: ScenarioInputs): ScenarioTotals {
  const plannedHires = parseAmount(inputs.plannedHires);
  const recruitment = parseAmount(inputs.recruitmentCostPerHire);
  const onboarding = parseAmount(inputs.onboardingCostPerHire);
  const fixedCampaign = parseAmount(inputs.fixedCampaignCost);
  const internal = parseAmount(inputs.internalRecruitmentCost);
  const variableCostPerHire = recruitment + onboarding;
  const variableHiringCost = plannedHires * variableCostPerHire;
  const fixedCost = fixedCampaign + internal;
  const totalHiringCost = variableHiringCost + fixedCost;
  const hasInputs =
    inputs.plannedHires.trim() !== "" ||
    inputs.recruitmentCostPerHire.trim() !== "" ||
    inputs.onboardingCostPerHire.trim() !== "" ||
    inputs.fixedCampaignCost.trim() !== "" ||
    inputs.internalRecruitmentCost.trim() !== "";
  const hasZeroHires = hasInputs && plannedHires === 0;

  return {
    plannedHires,
    variableCostPerHire,
    variableHiringCost,
    fixedCost,
    totalHiringCost,
    averageCostPerHire:
      plannedHires > 0 ? totalHiringCost / plannedHires : null,
    hasZeroHires,
    hasInputs,
  };
}

function Field({
  id,
  label,
  value,
  onChange,
  prefix,
}: {
  id: string;
  label: string;
  value: string;
  onChange: (next: string) => void;
  prefix?: boolean;
}) {
  return (
    <div className="form-field fhcc-field">
      <label htmlFor={id}>{label}</label>
      <div className={prefix ? "fhcc-input-prefix" : undefined}>
        {prefix ? <span aria-hidden>₹</span> : null}
        <input
          id={id}
          inputMode="decimal"
          value={value}
          onChange={(e) =>
            onChange(e.target.value.replace(/[^\d.]/g, ""))
          }
          placeholder="0"
        />
      </div>
    </div>
  );
}

export function FrontlineHiringCostCalculatorPage() {
  const [activeScenario, setActiveScenario] = useState<ScenarioId>("base");
  const [scenarios, setScenarios] =
    useState<Record<ScenarioId, ScenarioInputs>>(initialScenarios);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  const totals = useMemo(() => {
    return {
      base: computeScenario(scenarios.base),
      alternative: computeScenario(scenarios.alternative),
      expansion: computeScenario(scenarios.expansion),
    };
  }, [scenarios]);

  const activeInputs = scenarios[activeScenario];
  const activeTotals = totals[activeScenario];

  function updateActive(patch: Partial<ScenarioInputs>) {
    setScenarios((prev) => ({
      ...prev,
      [activeScenario]: { ...prev[activeScenario], ...patch },
    }));
  }

  function loadExample() {
    setScenarios((prev) => ({
      ...prev,
      [activeScenario]: exampleScenario(),
    }));
    trackEmployerCta(SOURCE, "load_example_scenario");
  }

  function continueWithEstimate() {
    const lines = scenarioConfigs.map((config) => {
      const input = scenarios[config.id];
      const result = totals[config.id];
      if (!result.hasInputs) {
        return `${config.label}: no inputs yet`;
      }
      return [
        `${config.label}:`,
        `${result.plannedHires} planned hires`,
        `variable ${formatInr(result.variableHiringCost)}`,
        `fixed ${formatInr(result.fixedCost)}`,
        `total ${formatInr(result.totalHiringCost)}`,
        result.averageCostPerHire !== null
          ? `avg ${formatInr(result.averageCostPerHire)}`
          : "avg N/A (zero planned hires)",
        `assumptions recruitment ₹${input.recruitmentCostPerHire || "0"} / onboarding ₹${input.onboardingCostPerHire || "0"} / campaign ₹${input.fixedCampaignCost || "0"} / internal ₹${input.internalRecruitmentCost || "0"}`,
      ].join(" · ");
    });

    setDraft({
      city: "",
      areaPincode: "",
      role: "",
      headcount:
        activeTotals.plannedHires > 0
          ? String(activeTotals.plannedHires)
          : "",
      additionalRequirements: `Frontline hiring cost calculator scenarios (illustrative user assumptions, not GigKaro pricing):\n${lines.join("\n")}`,
      eligibility:
        "Cost calculator enquiry. Estimates are based on user inputs and are not a GigKaro quotation.",
    });
    trackEmployerCta(SOURCE, "discuss_hiring_requirement", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="dwe-page fhcc-page">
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

      <section className="dwe-hero">
        <div className="container dwe-hero-grid">
          <div className="dwe-hero-copy">
            <Breadcrumb
              items={[{ label: "Frontline Hiring Cost Calculator" }]}
            />
            <p className="eyebrow">FREE WORKFORCE PLANNING TOOL</p>
            <h1>Know the Hiring Budget Before You Start Hiring.</h1>
            <p className="dss-lead">
              Recruitment planning often begins with a headcount target.
            </p>
            <p>But headcount alone does not explain the budget.</p>
            <p>
              Hiring costs may include recruitment expenses, internal team
              effort, onboarding and other relevant items.
            </p>
            <p>
              Use this calculator to build an illustrative frontline hiring
              budget based on your own assumptions.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#calculator"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "calculate_hiring_cost",
                    "#calculator",
                  )
                }
              >
                Calculate Hiring Cost
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#formula"
                onClick={() =>
                  trackEmployerCta(SOURCE, "understand_the_formula", "#formula")
                }
              >
                Understand the Formula
              </a>
            </div>
            <p className="dph-support-line">
              Estimates are based on user inputs. They are not a GigKaro
              quotation.
            </p>
          </div>
          <aside
            className="dwe-hero-panel fhcc-hero-panel"
            aria-label="Interactive hiring cost calculator"
          >
            <div className="dwe-hero-panel-head">
              <IndianRupee size={16} aria-hidden />
              <div>
                <strong>Hiring cost calculator</strong>
                <span>
                  Enter your assumptions — illustrative estimate only, not
                  GigKaro pricing
                </span>
              </div>
            </div>
            <div className="fhcc-hero-fields">
              <Field
                id="fhcc-hero-hires"
                label="Planned hires"
                value={activeInputs.plannedHires}
                onChange={(plannedHires) => updateActive({ plannedHires })}
              />
              <Field
                id="fhcc-hero-recruit"
                label="Recruitment cost per hire"
                value={activeInputs.recruitmentCostPerHire}
                onChange={(recruitmentCostPerHire) =>
                  updateActive({ recruitmentCostPerHire })
                }
                prefix
              />
              <Field
                id="fhcc-hero-onboard"
                label="Onboarding cost per hire"
                value={activeInputs.onboardingCostPerHire}
                onChange={(onboardingCostPerHire) =>
                  updateActive({ onboardingCostPerHire })
                }
                prefix
              />
              <Field
                id="fhcc-hero-campaign"
                label="Fixed campaign / setup cost"
                value={activeInputs.fixedCampaignCost}
                onChange={(fixedCampaignCost) =>
                  updateActive({ fixedCampaignCost })
                }
                prefix
              />
              <Field
                id="fhcc-hero-internal"
                label="Internal recruitment cost"
                value={activeInputs.internalRecruitmentCost}
                onChange={(internalRecruitmentCost) =>
                  updateActive({ internalRecruitmentCost })
                }
                prefix
              />
            </div>
            <dl className="fhcc-hero-stats" aria-live="polite">
              <div>
                <dt>Variable hiring cost</dt>
                <dd>
                  {activeTotals.hasInputs
                    ? formatInr(activeTotals.variableHiringCost)
                    : "—"}
                </dd>
              </div>
              <div>
                <dt>Total estimated cost</dt>
                <dd>
                  {activeTotals.hasInputs
                    ? formatInr(activeTotals.totalHiringCost)
                    : "—"}
                </dd>
              </div>
              <div>
                <dt>Average cost per hire</dt>
                <dd>
                  {activeTotals.averageCostPerHire !== null
                    ? formatInr(activeTotals.averageCostPerHire)
                    : activeTotals.hasZeroHires
                      ? "Enter planned hires"
                      : "—"}
                </dd>
              </div>
            </dl>
            {activeTotals.hasZeroHires ? (
              <p className="fhcc-validation" role="status">
                Enter planned hires greater than zero to calculate average cost
                per hire.
              </p>
            ) : null}
            <div className="dwe-hero-panel-actions">
              <button
                type="button"
                className="button button-outline"
                onClick={loadExample}
              >
                Load illustration
              </button>
              <button
                type="button"
                className="button button-primary"
                onClick={continueWithEstimate}
              >
                Continue to enquiry
                <ArrowRight size={15} aria-hidden />
              </button>
            </div>
            <p>
              Currency: INR. No personal information is required to calculate.
            </p>
          </aside>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why cost planning matters</p>
        <h2>A Hiring Target Becomes More Useful When It Has a Budget.</h2>
        <p>
          A company planning to recruit frontline workers may need to compare
          different hiring scenarios.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Fewer hires</span>
            <p>
              One scenario may involve fewer hires with higher recruitment
              costs.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Higher volume</span>
            <p>
              Another may involve more hires with different onboarding
              requirements.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Assumptions</span>
            <p>
              A transparent calculator can help employers understand how
              assumptions affect the total estimated budget.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">No guarantee</span>
            <p>
              It should not present an estimate as a guaranteed market rate.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Use the tool for scenario planning. Discuss commercial terms
            separately based on your actual hiring requirement.
          </p>
        </aside>
      </section>

      <section className="container section dph-block" id="calculator">
        <p className="eyebrow">Interactive calculator</p>
        <h2>Build Your Frontline Hiring Budget</h2>
        <p>
          Enter your own assumptions. Fields are blank by default and are not
          prefilled with GigKaro pricing.
        </p>

        <div className="dss-brief panel fhcc-calculator">
          <div className="fhcc-scenario-tabs" role="tablist" aria-label="Scenarios">
            {scenarioConfigs.map((config) => (
              <button
                key={config.id}
                type="button"
                role="tab"
                aria-selected={activeScenario === config.id}
                className={
                  activeScenario === config.id
                    ? "fhcc-tab fhcc-tab-active"
                    : "fhcc-tab"
                }
                onClick={() => {
                  setActiveScenario(config.id);
                  trackEmployerCta(SOURCE, `select_${config.id}_scenario`);
                }}
              >
                {config.label}
              </button>
            ))}
          </div>

          <div className="dss-brief-copy">
            <h3>{scenarioConfigs.find((s) => s.id === activeScenario)?.label}</h3>
            <p>
              Variable cost per hire = recruitment cost per hire + onboarding
              cost per hire. Total = variable hiring cost + fixed campaign cost
              + internal recruitment cost.
            </p>
          </div>

          <div className="fhcc-grid">
            <Field
              id={`fhcc-hires-${activeScenario}`}
              label="Planned hires"
              value={activeInputs.plannedHires}
              onChange={(plannedHires) => updateActive({ plannedHires })}
            />
            <Field
              id={`fhcc-recruit-${activeScenario}`}
              label="Recruitment cost per successful hire"
              value={activeInputs.recruitmentCostPerHire}
              onChange={(recruitmentCostPerHire) =>
                updateActive({ recruitmentCostPerHire })
              }
              prefix
            />
            <Field
              id={`fhcc-onboard-${activeScenario}`}
              label="Onboarding cost per hire"
              value={activeInputs.onboardingCostPerHire}
              onChange={(onboardingCostPerHire) =>
                updateActive({ onboardingCostPerHire })
              }
              prefix
            />
            <Field
              id={`fhcc-campaign-${activeScenario}`}
              label="Fixed recruitment campaign or setup cost"
              value={activeInputs.fixedCampaignCost}
              onChange={(fixedCampaignCost) =>
                updateActive({ fixedCampaignCost })
              }
              prefix
            />
            <Field
              id={`fhcc-internal-${activeScenario}`}
              label="Optional internal recruitment cost"
              value={activeInputs.internalRecruitmentCost}
              onChange={(internalRecruitmentCost) =>
                updateActive({ internalRecruitmentCost })
              }
              prefix
            />
          </div>

          <div className="fhcc-results" aria-live="polite">
            {activeTotals.hasZeroHires ? (
              <p className="fhcc-validation" role="status">
                Enter a planned hire count greater than zero to calculate
                average cost per hire. Totals below still show fixed costs.
              </p>
            ) : null}
            <div className="fhcc-result-grid">
              <article>
                <h4>Variable cost per hire</h4>
                <p>{formatInr(activeTotals.variableCostPerHire)}</p>
              </article>
              <article>
                <h4>Estimated variable hiring cost</h4>
                <p>{formatInr(activeTotals.variableHiringCost)}</p>
              </article>
              <article>
                <h4>Estimated total hiring cost</h4>
                <p>{formatInr(activeTotals.totalHiringCost)}</p>
              </article>
              <article>
                <h4>Estimated average cost per hire</h4>
                <p>
                  {activeTotals.averageCostPerHire !== null
                    ? formatInr(activeTotals.averageCostPerHire)
                    : "—"}
                </p>
              </article>
            </div>
          </div>

          <div className="dwe-planner-actions">
            <button
              type="button"
              className="button button-outline"
              onClick={loadExample}
            >
              Load editable illustration
            </button>
            <button
              type="button"
              className="button button-primary"
              onClick={continueWithEstimate}
            >
              Discuss Your Frontline Hiring Requirement
              <ArrowRight size={16} aria-hidden />
            </button>
          </div>
          <p className="fhcc-disclaimer">
            Illustrative inputs only — not verified market benchmarks or GigKaro
            rates.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="formula">
        <p className="eyebrow">Core formula</p>
        <h2>How the Estimate Is Calculated</h2>
        <ol className="dph-steps">
          <li>
            <span>01</span>
            <div>
              <h3>Variable cost per hire</h3>
              <p>Recruitment cost per hire + onboarding cost per hire</p>
            </div>
          </li>
          <li>
            <span>02</span>
            <div>
              <h3>Estimated variable hiring cost</h3>
              <p>Planned hires × variable cost per hire</p>
            </div>
          </li>
          <li>
            <span>03</span>
            <div>
              <h3>Estimated total hiring cost</h3>
              <p>
                Estimated variable hiring cost + fixed campaign cost + internal
                recruitment cost
              </p>
            </div>
          </li>
          <li>
            <span>04</span>
            <div>
              <h3>Estimated average cost per hire</h3>
              <p>
                Estimated total hiring cost ÷ planned hires (validated when
                planned hires is zero)
              </p>
            </div>
          </li>
        </ol>
        <aside className="dph-callout">
          <p>
            Example illustration: 100 hires, ₹2,000 recruitment, ₹500
            onboarding, ₹25,000 campaign and ₹15,000 internal cost yields
            ₹2,50,000 variable cost, ₹2,90,000 total and ₹2,900 average cost per
            hire. These figures are editable assumptions, not GigKaro rates.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band">
        <div className="container section dph-block">
          <p className="eyebrow">Cost components explained</p>
          <h2>What Should Be Included in a Hiring Budget?</h2>
          <p className="dph-section-intro">
            Salary, statutory benefits, equipment, training, travel and
            replacement costs are not automatically included in the core
            estimate.
          </p>
          <div className="dss-role-grid">
            {costComponents.map(({ title, body, Icon }) => (
              <article key={title}>
                <span className="icon-tile blue" aria-hidden>
                  <Icon size={18} />
                </span>
                <h3>{title}</h3>
                <p>{body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="dss-scenarios-band" id="scenarios">
        <div className="container section dph-block">
          <p className="eyebrow">Scenario comparison</p>
          <h2>Compare Hiring Plans Before Committing a Budget.</h2>
          <p className="dph-section-intro">
            Compare up to three scenarios from the calculator above. No
            fictional GigKaro savings percentages are shown.
          </p>
          <div className="fhcc-compare-grid">
            {scenarioConfigs.map((config) => {
              const result = totals[config.id];
              return (
                <article key={config.id}>
                  <h3>{config.label}</h3>
                  <dl>
                    <div>
                      <dt>Planned hires</dt>
                      <dd>
                        {result.hasInputs
                          ? result.plannedHires.toLocaleString("en-IN")
                          : "—"}
                      </dd>
                    </div>
                    <div>
                      <dt>Variable cost</dt>
                      <dd>
                        {result.hasInputs
                          ? formatInr(result.variableHiringCost)
                          : "—"}
                      </dd>
                    </div>
                    <div>
                      <dt>Fixed cost</dt>
                      <dd>
                        {result.hasInputs ? formatInr(result.fixedCost) : "—"}
                      </dd>
                    </div>
                    <div>
                      <dt>Total estimated cost</dt>
                      <dd>
                        {result.hasInputs
                          ? formatInr(result.totalHiringCost)
                          : "—"}
                      </dd>
                    </div>
                    <div>
                      <dt>Average cost per hire</dt>
                      <dd>
                        {result.averageCostPerHire !== null
                          ? formatInr(result.averageCostPerHire)
                          : result.hasZeroHires
                            ? "Enter hires"
                            : "—"}
                      </dd>
                    </div>
                  </dl>
                </article>
              );
            })}
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">How to use the estimate</p>
        <h2>Turn a Budget Estimate Into a Recruitment Brief.</h2>
        <p>
          Once you calculate a scenario, describe the roles and locations behind
          the hiring plan.
        </p>
        <a
          className="button button-primary fhcc-estimate-cta"
          href="#final-cta"
          onClick={continueWithEstimate}
        >
          Discuss Your Frontline Hiring Requirement
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>From Workforce Budgeting to Location-Specific Recruitment.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro helps businesses explore frontline hiring requirements
            across operating locations.
          </li>
          <li>
            The calculator is a planning tool.
          </li>
          <li>
            GigKaro&apos;s recruitment proposition should be discussed
            separately based on the employer&apos;s actual hiring requirement
            and agreed commercial terms.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {frontlineHiringCostCalculatorFaqs.map((item) => (
            <details key={item.question} name="fhcc-faq">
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
              Your Hiring Budget Is a Starting Point. Your Workforce Plan Comes
              Next.
            </h2>
            <p>
              Share your roles, locations and headcount to discuss relevant
              recruitment opportunities.
            </p>
            <p>
              Optional lead capture is separate from calculator access. Scenario
              assumptions are included only when you choose to submit an
              enquiry.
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
            id="frontline-hiring-cost-calculator-form"
            sourcePage={SOURCE}
            roleOptions={frontlineHiringCostCalculatorRoleOptions}
            submitLabel="Talk to GigKaro About Hiring"
            draft={draft}
            extraFields={["eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Planning a hiring budget?</strong>
          <small>Illustrative estimates from your inputs</small>
        </div>
        <a
          className="button button-primary"
          href="#calculator"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_calculator_cta", "#calculator")
          }
        >
          Calculate
        </a>
      </div>
    </article>
  );
}
