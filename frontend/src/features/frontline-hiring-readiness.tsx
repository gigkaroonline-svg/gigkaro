"use client";

import { useMemo, useState } from "react";
import Link from "next/link";
import {
  ArrowLeft,
  ArrowRight,
  Building2,
  CheckCircle2,
  ClipboardCheck,
  Copy,
  Download,
  ListChecks,
  RotateCcw,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  frontlineHiringReadinessAnswerScores,
  frontlineHiringReadinessBands,
  frontlineHiringReadinessFaqs,
  frontlineHiringReadinessMaxScore,
  frontlineHiringReadinessPath,
  frontlineHiringReadinessQuestions,
  frontlineHiringReadinessRoleOptions,
  type ReadinessAnswer,
} from "@/data/frontline-hiring-readiness";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = frontlineHiringReadinessPath;

const relatedLinks = [
  { label: "Bulk Frontline Hiring", href: "/bulk-frontline-hiring/" },
  {
    label: "Gig Workforce Planner",
    href: "/tools/gig-workforce-planner/",
  },
  {
    label: "Frontline Hiring Cost Calculator",
    href: "/tools/frontline-hiring-cost-calculator/",
  },
  {
    label: "New City Workforce Launch Checklist",
    href: "/resources/new-city-workforce-launch-checklist/",
  },
  {
    label: "Multi-City Workforce Hiring",
    href: "/multi-city-workforce-hiring/",
  },
] as const;

const answerOptions: { value: ReadinessAnswer; label: string }[] = [
  { value: "yes", label: "Yes" },
  { value: "partially", label: "Partially" },
  { value: "no", label: "No" },
];

type Answers = Record<string, ReadinessAnswer | null>;

function emptyAnswers(): Answers {
  return Object.fromEntries(
    frontlineHiringReadinessQuestions.map((q) => [q.id, null]),
  );
}

function scoreAnswers(answers: Answers) {
  return frontlineHiringReadinessQuestions.reduce((total, question) => {
    const answer = answers[question.id];
    if (!answer) return total;
    return total + frontlineHiringReadinessAnswerScores[answer];
  }, 0);
}

function readinessBand(score: number) {
  return (
    frontlineHiringReadinessBands.find(
      (band) => score >= band.min && score <= band.max,
    ) || frontlineHiringReadinessBands[0]
  );
}

function buildExportText(
  answers: Answers,
  score: number,
  percent: number,
  actions: string[],
) {
  const band = readinessBand(score);
  const lines = [
    "GigKaro — Frontline Hiring Readiness Assessment",
    `Score: ${score} / ${frontlineHiringReadinessMaxScore} (${percent}%)`,
    `Category: ${band.title}`,
    band.body,
    "Planning category based on your readiness answers.",
    "",
    "Answers:",
  ];

  for (const question of frontlineHiringReadinessQuestions) {
    const answer = answers[question.id];
    lines.push(
      `${question.number}. ${question.prompt} → ${answer ? answerOptions.find((o) => o.value === answer)?.label : "Not answered"}`,
    );
  }

  lines.push("");
  lines.push("Recommended actions:");
  if (actions.length === 0) {
    lines.push("- No open actions from Partially / No answers.");
  } else {
    for (const action of actions) {
      lines.push(`- ${action}`);
    }
  }

  return lines.join("\n");
}

export function FrontlineHiringReadinessPage() {
  const [answers, setAnswers] = useState<Answers>(emptyAnswers);
  const [step, setStep] = useState(0);
  const [showResults, setShowResults] = useState(false);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);
  const [exportNotice, setExportNotice] = useState("");

  const answeredCount = useMemo(
    () =>
      frontlineHiringReadinessQuestions.filter((q) => answers[q.id] !== null)
        .length,
    [answers],
  );

  const allAnswered =
    answeredCount === frontlineHiringReadinessQuestions.length;

  const score = useMemo(() => scoreAnswers(answers), [answers]);
  const percent = Math.round(
    (score / frontlineHiringReadinessMaxScore) * 100,
  );
  const band = readinessBand(score);

  const actions = useMemo(() => {
    return frontlineHiringReadinessQuestions
      .filter((question) => {
        const answer = answers[question.id];
        return answer === "partially" || answer === "no";
      })
      .map((question) => question.action);
  }, [answers]);

  const currentQuestion = frontlineHiringReadinessQuestions[step];

  function setAnswer(questionId: string, value: ReadinessAnswer) {
    setAnswers((prev) => ({ ...prev, [questionId]: value }));
    trackEmployerCta(SOURCE, `answer_${questionId}_${value}`);
  }

  function goNext() {
    if (step < frontlineHiringReadinessQuestions.length - 1) {
      setStep((prev) => prev + 1);
      return;
    }
    setShowResults(true);
    trackEmployerCta(SOURCE, "view_assessment_results", "#results");
  }

  function goBack() {
    if (showResults) {
      setShowResults(false);
      setStep(frontlineHiringReadinessQuestions.length - 1);
      return;
    }
    setStep((prev) => Math.max(0, prev - 1));
  }

  function resetAssessment() {
    setAnswers(emptyAnswers());
    setStep(0);
    setShowResults(false);
    setExportNotice("");
    trackEmployerCta(SOURCE, "assessment_reset");
  }

  async function exportResults(mode: "download" | "copy") {
    const text = buildExportText(answers, score, percent, actions);
    if (mode === "copy") {
      try {
        await navigator.clipboard.writeText(text);
        setExportNotice("Results copied to clipboard.");
        trackEmployerCta(SOURCE, "results_copy");
      } catch {
        setExportNotice("Copy failed. Try download instead.");
      }
      return;
    }

    const blob = new Blob([text], { type: "text/plain;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const anchor = document.createElement("a");
    anchor.href = url;
    anchor.download = "gigkaro-frontline-hiring-readiness.txt";
    anchor.click();
    URL.revokeObjectURL(url);
    setExportNotice("Results downloaded.");
    trackEmployerCta(SOURCE, "results_download");
  }

  function continueToEnquiry(cta: string) {
    const answerLines = frontlineHiringReadinessQuestions.map((question) => {
      const answer = answers[question.id];
      const label = answer
        ? answerOptions.find((o) => o.value === answer)?.label
        : "Not answered";
      return `${question.number}. ${question.prompt} → ${label}`;
    });

    setDraft({
      eligibility:
        "Frontline hiring readiness assessment enquiry. Planning completeness score only — not a prediction of candidate availability or hiring outcomes.",
      additionalRequirements: [
        `Readiness score: ${score}/${frontlineHiringReadinessMaxScore} (${percent}%)`,
        `Category: ${band.title}`,
        band.body,
        `Answers:\n${answerLines.join("\n")}`,
        actions.length
          ? `Recommended actions:\n${actions.map((a) => `- ${a}`).join("\n")}`
          : "No open actions from Partially / No answers.",
      ].join("\n\n"),
    });
    trackEmployerCta(SOURCE, cta, "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  function startAssessment(cta: string) {
    setShowResults(false);
    setStep(0);
    trackEmployerCta(SOURCE, cta, "#assessment");
    document.getElementById("assessment")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="dwe-page fhr-page">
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
              items={[
                { label: "Tools", href: "/tools/gig-workforce-planner/" },
                { label: "Frontline Hiring Readiness" },
              ]}
            />
            <p className="eyebrow">FRONTLINE HIRING READINESS</p>
            <h1>Ready to Hire? First Make Sure the Requirement Is Ready.</h1>
            <p className="dss-lead">
              Many recruitment delays begin before candidate sourcing.
            </p>
            <p>The role may not be clearly defined.</p>
            <p>The work location may be incomplete.</p>
            <p>Compensation may still be under review.</p>
            <p>The required headcount may not be approved.</p>
            <p>
              This tool helps employers identify whether the information needed
              for frontline recruitment has been prepared.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#assessment"
                onClick={(e) => {
                  e.preventDefault();
                  startAssessment("check_hiring_readiness");
                }}
              >
                Check Hiring Readiness
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#criteria"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "see_the_assessment_criteria",
                    "#criteria",
                  )
                }
              >
                See the Assessment Criteria
              </a>
            </div>
            <p className="dph-support-line">
              This is a planning assessment, not a guarantee of hiring outcomes.
            </p>
          </div>

          <aside
            className="dwe-hero-panel fhr-hero-panel"
            aria-label="Readiness assessment preview"
          >
            <div className="dwe-hero-panel-head">
              <ClipboardCheck size={16} aria-hidden />
              <div>
                <strong>Hiring readiness</strong>
                <span>Eight planning questions · no contact details required</span>
              </div>
            </div>
            <dl className="fhr-hero-stats">
              <div>
                <dt>Questions</dt>
                <dd>8</dd>
              </div>
              <div>
                <dt>Max score</dt>
                <dd>{frontlineHiringReadinessMaxScore}</dd>
              </div>
              <div>
                <dt>Your progress</dt>
                <dd>
                  {answeredCount}/{frontlineHiringReadinessQuestions.length}
                </dd>
              </div>
              <div>
                <dt>Current score</dt>
                <dd>{answeredCount ? score : "—"}</dd>
              </div>
            </dl>
            <p>
              Yes = 2 · Partially = 1 · No = 0. Score reflects how complete your hiring brief is.
            </p>
          </aside>
        </div>
      </section>

      <section className="container section dph-block" id="why-readiness">
        <p className="eyebrow">Why readiness matters</p>
        <h2>A Clear Hiring Brief Makes the Next Conversation More Useful.</h2>
        <p>
          Recruitment requires decisions about roles, locations, eligibility and
          working conditions.
        </p>
        <p>
          When those decisions are incomplete, employers may need to revisit the
          requirement.
        </p>
        <p>
          A readiness assessment helps identify missing information before a
          hiring enquiry is submitted.
        </p>
        <aside className="dph-callout">
          <p>
            It does not predict candidate availability or recruitment success.
          </p>
        </aside>
      </section>

      <section className="container section dph-block" id="criteria">
        <p className="eyebrow">Assessment criteria</p>
        <h2>What the Tool Reviews</h2>
        <div className="fhr-criteria-grid">
          {frontlineHiringReadinessQuestions.map((question) => (
            <article key={question.id}>
              <span aria-hidden>
                {String(question.number).padStart(2, "0")}
              </span>
              <h3>{question.prompt}</h3>
            </article>
          ))}
        </div>
      </section>

      <section className="container section dph-block" id="assessment">
        <p className="eyebrow">Signature UI</p>
        <h2>Evaluate Your Frontline Hiring Preparation.</h2>
        <p className="dph-section-intro">
          Hiring Readiness Assessment — answer one question at a time, move back
          freely, and review score plus actions instantly. Contact details are
          not required to complete the assessment.
        </p>

        <div className="dss-brief panel fhr-assessment">
          {!showResults ? (
            <>
              <div className="fhr-stepper" aria-label="Assessment progress">
                {frontlineHiringReadinessQuestions.map((question, index) => {
                  const answered = answers[question.id] !== null;
                  const active = index === step;
                  return (
                    <button
                      key={question.id}
                      type="button"
                      className={
                        active
                          ? "fhr-step fhr-step-active"
                          : answered
                            ? "fhr-step fhr-step-done"
                            : "fhr-step"
                      }
                      aria-current={active ? "step" : undefined}
                      onClick={() => setStep(index)}
                    >
                      {question.number}
                    </button>
                  );
                })}
              </div>

              <div className="fhr-question" aria-live="polite">
                <p className="fhr-question-meta">
                  Question {currentQuestion.number} of{" "}
                  {frontlineHiringReadinessQuestions.length}
                </p>
                <h3>{currentQuestion.prompt}</h3>
                <div
                  className="fhr-answer-grid"
                  role="radiogroup"
                  aria-label={currentQuestion.prompt}
                >
                  {answerOptions.map((option) => {
                    const selected =
                      answers[currentQuestion.id] === option.value;
                    return (
                      <button
                        key={option.value}
                        type="button"
                        role="radio"
                        aria-checked={selected}
                        className={
                          selected
                            ? "fhr-answer fhr-answer-active"
                            : "fhr-answer"
                        }
                        onClick={() =>
                          setAnswer(currentQuestion.id, option.value)
                        }
                      >
                        <strong>{option.label}</strong>
                        <span>
                          {option.value === "yes"
                            ? "2 points"
                            : option.value === "partially"
                              ? "1 point"
                              : "0 points"}
                        </span>
                      </button>
                    );
                  })}
                </div>
              </div>

              <div className="fhr-nav">
                <button
                  type="button"
                  className="button button-outline"
                  onClick={goBack}
                  disabled={step === 0}
                >
                  <ArrowLeft size={16} aria-hidden />
                  Back
                </button>
                <button
                  type="button"
                  className="button button-primary"
                  onClick={goNext}
                  disabled={answers[currentQuestion.id] === null}
                >
                  {step === frontlineHiringReadinessQuestions.length - 1
                    ? "See results"
                    : "Next"}
                  <ArrowRight size={16} aria-hidden />
                </button>
              </div>

              <div className="fhr-compact" aria-label="All questions">
                <p className="fhr-compact-label">
                  <ListChecks size={15} aria-hidden />
                  Or answer all questions in one view
                </p>
                <div className="fhr-compact-list">
                  {frontlineHiringReadinessQuestions.map((question) => (
                    <fieldset key={`compact-${question.id}`}>
                      <legend>
                        {question.number}. {question.prompt}
                      </legend>
                      <div className="fhr-compact-options">
                        {answerOptions.map((option) => (
                          <label key={`${question.id}-${option.value}`}>
                            <input
                              type="radio"
                              name={`fhr-${question.id}`}
                              checked={answers[question.id] === option.value}
                              onChange={() =>
                                setAnswer(question.id, option.value)
                              }
                            />
                            {option.label}
                          </label>
                        ))}
                      </div>
                    </fieldset>
                  ))}
                </div>
                <button
                  type="button"
                  className="button button-primary"
                  disabled={!allAnswered}
                  onClick={() => {
                    setShowResults(true);
                    trackEmployerCta(
                      SOURCE,
                      "compact_view_results",
                      "#results",
                    );
                  }}
                >
                  Calculate readiness score
                  <ArrowRight size={16} aria-hidden />
                </button>
              </div>
            </>
          ) : (
            <div className="fhr-results" id="results" aria-live="polite">
              <div className="fhr-score-card">
                <p className="eyebrow">Your readiness score</p>
                <p className="fhr-score-value">
                  {score}
                  <span>/{frontlineHiringReadinessMaxScore}</span>
                </p>
                <p className="fhr-score-percent">{percent}% readiness</p>
                <div
                  className="fhr-progress-bar"
                  role="progressbar"
                  aria-valuemin={0}
                  aria-valuemax={100}
                  aria-valuenow={percent}
                  aria-label="Readiness percentage"
                >
                  <span style={{ width: `${percent}%` }} />
                </div>
                <h3>{band.title}</h3>
                <p>{band.body}</p>
                <p className="fhr-band-note">
                  These bands reflect preparation completeness based on your answers.
                </p>
              </div>

              <div className="fhr-actions-panel">
                <h3>
                  <CheckCircle2 size={18} aria-hidden />
                  Turn Missing Answers Into Actions
                </h3>
                {actions.length === 0 ? (
                  <p>
                    No open actions from Partially or No answers. You can still
                    refine the brief before sharing a recruitment requirement.
                  </p>
                ) : (
                  <ul>
                    {actions.map((action) => (
                      <li key={action}>{action}</li>
                    ))}
                  </ul>
                )}
              </div>

              <div className="fhr-result-toolbar">
                <button
                  type="button"
                  className="button button-outline"
                  onClick={() => void exportResults("copy")}
                >
                  <Copy size={16} aria-hidden />
                  Copy results
                </button>
                <button
                  type="button"
                  className="button button-outline"
                  onClick={() => void exportResults("download")}
                >
                  <Download size={16} aria-hidden />
                  Download
                </button>
                <button
                  type="button"
                  className="button button-outline"
                  onClick={resetAssessment}
                >
                  <RotateCcw size={16} aria-hidden />
                  Reset
                </button>
                <button
                  type="button"
                  className="button button-outline"
                  onClick={goBack}
                >
                  <ArrowLeft size={16} aria-hidden />
                  Edit answers
                </button>
              </div>
              {exportNotice ? (
                <p className="fhr-export-notice" role="status">
                  {exportNotice}
                </p>
              ) : null}

              <div className="fhr-estimate-cta">
                <button
                  type="button"
                  className="button button-primary"
                  onClick={() =>
                    continueToEnquiry("share_my_hiring_requirement")
                  }
                >
                  Share My Hiring Requirement
                  <ArrowRight size={16} aria-hidden />
                </button>
              </div>
            </div>
          )}
        </div>
      </section>

      <section className="container section dph-block" id="scoring">
        <p className="eyebrow">Scoring model</p>
        <h2>A Transparent Planning Score.</h2>
        <div className="fhr-scoring-grid">
          <article>
            <h3>Points</h3>
            <ul>
              <li>Yes = 2 points</li>
              <li>Partially = 1 point</li>
              <li>No = 0 points</li>
              <li>Maximum score: 16</li>
            </ul>
          </article>
          <article>
            <h3>Readiness percentage</h3>
            <p>Total points ÷ 16 × 100</p>
          </article>
          <article>
            <h3>Suggested results</h3>
            <ul>
              {frontlineHiringReadinessBands.map((item) => (
                <li key={item.id}>
                  <strong>
                    {item.min}–{item.max}: {item.title}
                  </strong>
                  <span>{item.body}</span>
                </li>
              ))}
            </ul>
          </article>
        </div>
      </section>

      <section className="container section dph-block" id="from-assessment">
        <p className="eyebrow">From assessment to recruitment</p>
        <h2>Once the Requirement Is Clear, Share It.</h2>
        <p>
          Employers can use the readiness results to improve their hiring brief.
        </p>
        <p>
          Once relevant details are confirmed, they can submit the requirement to
          GigKaro for recruitment assessment.
        </p>
        <aside className="dph-callout">
          <p>
            Do not treat a high score as a guarantee of candidate availability or
            faster hiring.
          </p>
        </aside>
        <div className="banner-actions" style={{ marginTop: 18 }}>
          <a
            className="button button-primary"
            href="#final-cta"
            onClick={(e) => {
              e.preventDefault();
              continueToEnquiry("share_from_assessment_section");
            }}
          >
            Share My Hiring Requirement
            <ArrowRight size={16} aria-hidden />
          </a>
          <Link
            className="button button-outline"
            href="/resources/new-city-workforce-launch-checklist/"
            prefetch={false}
          >
            Use the city launch checklist
          </Link>
        </div>
      </section>

      <section className="container section dph-block fhr-visual-band">
        <div className="mswe-visual-grid">
          <figure className="mswe-visual">
            <img
              src="/images/hiring/bulk-frontline-hiring.jpg"
              alt="Employer reviewing a structured frontline hiring brief before recruitment"
              width={1200}
              height={800}
              decoding="async"
            />
            <figcaption>
              Hiring readiness score for preparation before recruitment starts.
            </figcaption>
          </figure>
          <div>
            <p className="eyebrow">Why GigKaro</p>
            <h2>Clear Requirements Support Better Recruitment Conversations.</h2>
            <ul className="dph-point-list">
              <li>
                GigKaro focuses on local gig and frontline workforce
                requirements.
              </li>
              <li>
                The readiness tool helps employers define those requirements
                before approaching candidate sourcing.
              </li>
              <li>
                The objective is to connect workforce planning with a more
                structured recruitment enquiry.
              </li>
            </ul>
          </div>
        </div>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {frontlineHiringReadinessFaqs.map((item) => (
            <details key={item.question} name="fhr-faq">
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
            <h2>Better Hiring Begins With a Better-Defined Requirement.</h2>
            <p>
              Check your preparation, complete missing details and explore local
              frontline recruitment.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Readiness scores are planning aids only. Employers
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
            id="frontline-hiring-readiness-form"
            sourcePage={SOURCE}
            roleOptions={frontlineHiringReadinessRoleOptions}
            submitLabel="Share My Hiring Requirement"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Is your hiring brief ready?</strong>
          <small>Assess preparation before sourcing</small>
        </div>
        <a
          className="button button-primary"
          href="#assessment"
          onClick={(e) => {
            e.preventDefault();
            startAssessment("sticky_start_assessment");
          }}
        >
          Start Assessment
        </a>
      </div>
    </article>
  );
}
