"use client";

import { useMemo, useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Building2,
  CheckSquare,
  ClipboardList,
  Download,
  MapPin,
  RotateCcw,
  Store,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  newCityWorkforceLaunchChecklistCategories,
  newCityWorkforceLaunchChecklistFaqs,
  newCityWorkforceLaunchChecklistPath,
  newCityWorkforceLaunchChecklistRoleOptions,
  newCityWorkforceLaunchChecklistUseCases,
} from "@/data/new-city-workforce-launch-checklist";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = newCityWorkforceLaunchChecklistPath;

const ALL_ITEMS = newCityWorkforceLaunchChecklistCategories.flatMap(
  (category) => category.items,
);

const TOTAL_ITEMS = ALL_ITEMS.length;

const relatedLinks = [
  {
    label: "Multi-City Workforce Hiring",
    href: "/multi-city-workforce-hiring/",
  },
  {
    label: "Gig Workforce Planner",
    href: "/tools/gig-workforce-planner/",
  },
  {
    label: "Frontline Hiring Readiness",
    href: "/tools/frontline-hiring-readiness/",
  },
  {
    label: "Pincode-Level Hiring",
    href: "/pincode-level-hiring/",
  },
  {
    label: "Frontline Workforce Attrition Planning",
    href: "/frontline-workforce-attrition-planning/",
  },
] as const;

const heroPreviewIds = ["a1", "b1", "c1", "d1", "e1", "f1"] as const;

type ItemState = {
  done: boolean;
  note: string;
};

function emptyState(): Record<string, ItemState> {
  return Object.fromEntries(
    ALL_ITEMS.map((item) => [item.id, { done: false, note: "" }]),
  );
}

function buildExportText(
  states: Record<string, ItemState>,
  completed: number,
) {
  const lines = [
    "GigKaro — New City Workforce Launch Checklist",
    `Progress: ${completed} of ${TOTAL_ITEMS} items marked complete`,
    "Completion is based only on user-selected answers.",
    "This checklist does not certify legal compliance or guarantee launch readiness.",
    "",
  ];

  for (const category of newCityWorkforceLaunchChecklistCategories) {
    lines.push(`${category.letter}. ${category.title}`);
    for (const item of category.items) {
      const state = states[item.id];
      const mark = state?.done ? "[x]" : "[ ]";
      lines.push(`  ${mark} ${item.label}`);
      if (state?.note.trim()) {
        lines.push(`      Note: ${state.note.trim()}`);
      }
    }
    lines.push("");
  }

  return lines.join("\n");
}

export function NewCityWorkforceLaunchChecklistPage() {
  const [states, setStates] = useState<Record<string, ItemState>>(emptyState);
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);
  const [exportNotice, setExportNotice] = useState("");

  const completed = useMemo(
    () => ALL_ITEMS.filter((item) => states[item.id]?.done).length,
    [states],
  );

  const progressPercent = Math.round((completed / TOTAL_ITEMS) * 100);

  function toggleItem(id: string) {
    setStates((prev) => ({
      ...prev,
      [id]: { ...prev[id], done: !prev[id].done },
    }));
  }

  function updateNote(id: string, note: string) {
    setStates((prev) => ({
      ...prev,
      [id]: { ...prev[id], note },
    }));
  }

  function resetChecklist() {
    setStates(emptyState());
    setExportNotice("");
    trackEmployerCta(SOURCE, "checklist_reset");
  }

  async function exportChecklist() {
    const text = buildExportText(states, completed);
    try {
      if (navigator.clipboard?.writeText) {
        await navigator.clipboard.writeText(text);
        setExportNotice("Checklist copied to clipboard.");
      }
    } catch {
      setExportNotice("");
    }

    const blob = new Blob([text], { type: "text/plain;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const anchor = document.createElement("a");
    anchor.href = url;
    anchor.download = "gigkaro-new-city-workforce-launch-checklist.txt";
    anchor.click();
    URL.revokeObjectURL(url);
    trackEmployerCta(SOURCE, "checklist_export");
    if (!navigator.clipboard?.writeText) {
      setExportNotice("Checklist downloaded.");
    }
  }

  function continueToPlan(cta: string) {
    const incomplete = ALL_ITEMS.filter((item) => !states[item.id]?.done).map(
      (item) => item.label,
    );
    const notes = ALL_ITEMS.filter((item) => states[item.id]?.note.trim()).map(
      (item) => `${item.label} — ${states[item.id].note.trim()}`,
    );

    setDraft({
      eligibility:
        "New city workforce launch checklist enquiry. Planning checklist only — not a legal compliance certification or launch-readiness guarantee.",
      additionalRequirements: [
        `Checklist progress: ${completed}/${TOTAL_ITEMS} (${progressPercent}%)`,
        incomplete.length
          ? `Still open:\n${incomplete.map((label) => `- ${label}`).join("\n")}`
          : "All checklist items marked complete by the user.",
        notes.length ? `Notes:\n${notes.map((n) => `- ${n}`).join("\n")}` : null,
      ]
        .filter(Boolean)
        .join("\n\n"),
    });
    trackEmployerCta(SOURCE, cta, "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="dwe-page ncwl-page">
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
                { label: "Resources", href: "/hire/" },
                { label: "New City Workforce Launch Checklist" },
              ]}
            />
            <p className="eyebrow">CITY EXPANSION WORKFORCE CHECKLIST</p>
            <h1>Before You Launch a New City, Know Who Needs to Work There.</h1>
            <p className="dss-lead">
              Entering a new market requires decisions about locations, services
              and operations.
            </p>
            <p>It also requires a workforce plan.</p>
            <p>Which roles will be needed?</p>
            <p>Where will workers report?</p>
            <p>What qualifications are required?</p>
            <p>When should recruitment begin?</p>
            <p>
              Use this checklist to organize the people-related requirements of
              a new city launch.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#interactive-checklist"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "view_the_launch_checklist",
                    "#interactive-checklist",
                  )
                }
              >
                View the Launch Checklist
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#final-cta"
                onClick={(e) => {
                  e.preventDefault();
                  continueToPlan("build_a_workforce_plan");
                }}
              >
                Build a Workforce Plan
              </a>
            </div>
            <p className="dph-support-line">
              Roles | Locations | Headcount | Joining requirements
            </p>
          </div>

          <aside
            className="dwe-hero-panel ncwl-hero-panel"
            aria-label="Launch checklist preview"
          >
            <div className="dwe-hero-panel-head">
              <CheckSquare size={16} aria-hidden />
              <div>
                <strong>Launch checklist</strong>
                <span>
                  Useful items shown immediately — not locked behind a form
                </span>
              </div>
            </div>
            <ul className="ncwl-hero-list">
              {heroPreviewIds.map((id) => {
                const item = ALL_ITEMS.find((entry) => entry.id === id);
                if (!item) return null;
                return (
                  <li key={id}>
                    <button
                      type="button"
                      className={
                        states[id]?.done
                          ? "ncwl-check ncwl-check-done"
                          : "ncwl-check"
                      }
                      aria-pressed={states[id]?.done}
                      onClick={() => toggleItem(id)}
                    >
                      <span aria-hidden />
                      {item.label}
                    </button>
                  </li>
                );
              })}
            </ul>
            <div className="ncwl-hero-progress" aria-live="polite">
              <div
                className="ncwl-progress-bar"
                role="progressbar"
                aria-valuemin={0}
                aria-valuemax={100}
                aria-valuenow={progressPercent}
                aria-label="Checklist completion"
              >
                <span style={{ width: `${progressPercent}%` }} />
              </div>
              <p>
                {completed} of {TOTAL_ITEMS} complete ({progressPercent}%)
              </p>
            </div>
          </aside>
        </div>
      </section>

      <section className="container section dph-block" id="expansion-problem">
        <p className="eyebrow">The expansion problem</p>
        <h2>A City Launch Is a Collection of Local Operating Requirements.</h2>
        <p>
          A business may plan to open stores, establish delivery zones or launch
          a new service network.
        </p>
        <p>Each operating model creates different workforce requirements.</p>
        <p>
          Recruitment planning should begin with approved locations, job
          responsibilities and operating conditions.
        </p>
        <aside className="dph-callout">
          <p>
            A city-level headcount is useful, but it is not a complete hiring
            brief.
          </p>
        </aside>
      </section>

      <section className="container section dph-block" id="static-checklist">
        <p className="eyebrow">The city launch checklist</p>
        <h2>Your Frontline Workforce Launch Checklist</h2>
        <p className="dph-section-intro">
          Six categories cover the people-related decisions that typically sit
          behind a new-market launch.
        </p>
        <div className="ncwl-category-grid">
          {newCityWorkforceLaunchChecklistCategories.map((category) => (
            <article key={category.id}>
              <span aria-hidden>{category.letter}</span>
              <h3>{category.title}</h3>
              <ul>
                {category.items.map((item) => (
                  <li key={item.id}>{item.label}</li>
                ))}
              </ul>
            </article>
          ))}
        </div>
      </section>

      <section
        className="container section dph-block"
        id="interactive-checklist"
      >
        <p className="eyebrow">Signature UI</p>
        <h2>Track What Is Ready and What Still Needs Attention.</h2>
        <p className="dph-section-intro">
          City Launch Workforce Checklist — mark items complete, add optional
          notes, export progress and reset when you start a new city. Completion
          is based only on your selections.
        </p>

        <div className="dss-brief panel ncwl-checklist">
          <div className="ncwl-toolbar">
            <div className="ncwl-toolbar-progress" aria-live="polite">
              <strong>
                {completed}/{TOTAL_ITEMS}
              </strong>
              <span>{progressPercent}% complete</span>
              <div
                className="ncwl-progress-bar"
                role="progressbar"
                aria-valuemin={0}
                aria-valuemax={100}
                aria-valuenow={progressPercent}
                aria-label="Interactive checklist completion"
              >
                <span style={{ width: `${progressPercent}%` }} />
              </div>
            </div>
            <div className="ncwl-toolbar-actions">
              <button
                type="button"
                className="button button-outline"
                onClick={() => void exportChecklist()}
              >
                <Download size={16} aria-hidden />
                Export checklist
              </button>
              <button
                type="button"
                className="button button-outline"
                onClick={resetChecklist}
              >
                <RotateCcw size={16} aria-hidden />
                Reset
              </button>
            </div>
          </div>
          {exportNotice ? (
            <p className="ncwl-export-notice" role="status">
              {exportNotice}
            </p>
          ) : null}

          <div className="ncwl-interactive-list">
            {newCityWorkforceLaunchChecklistCategories.map((category) => {
              const categoryDone = category.items.filter(
                (item) => states[item.id]?.done,
              ).length;
              return (
                <section
                  key={category.id}
                  className="ncwl-category"
                  aria-labelledby={`ncwl-${category.id}-title`}
                >
                  <header>
                    <span aria-hidden>{category.letter}</span>
                    <div>
                      <h3 id={`ncwl-${category.id}-title`}>
                        {category.title}
                      </h3>
                      <p>
                        {categoryDone} of {category.items.length} ready
                      </p>
                    </div>
                  </header>
                  <ul>
                    {category.items.map((item, index) => {
                      const state = states[item.id];
                      const isLast = index === category.items.length - 1;
                      const noteId = `ncwl-note-${item.id}`;
                      return (
                        <li key={item.id}>
                          <label className="ncwl-item">
                            <input
                              type="checkbox"
                              checked={Boolean(state?.done)}
                              onChange={() => toggleItem(item.id)}
                            />
                            <span>{item.label}</span>
                          </label>
                          {isLast ? (
                            <>
                              <label className="sr-only" htmlFor={noteId}>
                                Optional note for {category.title}
                              </label>
                              <input
                                id={noteId}
                                className="ncwl-note"
                                value={state?.note || ""}
                                onChange={(e) =>
                                  updateNote(item.id, e.target.value)
                                }
                                placeholder="Optional note"
                              />
                            </>
                          ) : null}
                        </li>
                      );
                    })}
                  </ul>
                </section>
              );
            })}
          </div>

          <aside className="ncwl-disclaimer">
            <p>
              A completed checklist does not certify legal compliance or
              guarantee launch readiness. It supports preparation only.
            </p>
          </aside>

          <div className="ncwl-estimate-cta">
            <button
              type="button"
              className="button button-primary"
              onClick={() => continueToPlan("checklist_continue_workforce_plan")}
            >
              Continue to workforce plan
              <ArrowRight size={16} aria-hidden />
            </button>
          </div>
        </div>
      </section>

      <section className="container section dph-block" id="hiring-plan">
        <p className="eyebrow">From checklist to hiring plan</p>
        <h2>Turn Your Launch Requirements Into Recruitment Briefs.</h2>
        <p>
          Once roles, locations and headcount are confirmed, employers can
          prepare a structured hiring requirement.
        </p>
        <p>
          GigKaro can assess relevant local recruitment opportunities.
        </p>
        <aside className="dph-callout">
          <p>
            The checklist supports preparation; it does not replace operational,
            legal or financial review.
          </p>
        </aside>
        <div className="banner-actions" style={{ marginTop: 18 }}>
          <a
            className="button button-primary"
            href="#final-cta"
            onClick={(e) => {
              e.preventDefault();
              continueToPlan("discuss_from_hiring_plan");
            }}
          >
            Discuss New City Workforce Hiring
            <ArrowRight size={16} aria-hidden />
          </a>
          <Link
            className="button button-outline"
            href="/tools/frontline-hiring-readiness/"
            prefetch={false}
          >
            Check hiring readiness
          </Link>
        </div>
      </section>

      <section className="container section dph-block" id="use-cases">
        <p className="eyebrow">Use cases</p>
        <h2>Where City Launch Checklists Help</h2>
        <div className="ncwl-usecase-grid">
          {newCityWorkforceLaunchChecklistUseCases.map((item) => (
            <article key={item.title}>
              <span className="icon-tile blue" aria-hidden>
                {item.title.includes("Retail") ||
                item.title.includes("Food") ? (
                  <Store size={18} />
                ) : item.title.includes("Delivery") ||
                  item.title.includes("Home") ? (
                  <MapPin size={18} />
                ) : (
                  <ClipboardList size={18} />
                )}
              </span>
              <h3>{item.title}</h3>
              <p>{item.body}</p>
            </article>
          ))}
        </div>
      </section>

      <section className="container section dph-block ncwl-visual-band">
        <div className="mswe-visual-grid">
          <figure className="mswe-visual">
            <img
              src="/images/hiring/multi-city-workforce-hiring.jpg"
              alt="Operations team planning frontline workforce requirements for a new city launch"
              width={1200}
              height={800}
              decoding="async"
            />
            <figcaption>
              New-city workforce launch checklist for expansion preparation.
            </figcaption>
          </figure>
          <div>
            <p className="eyebrow">How GigKaro fits</p>
            <h2>From Expansion Planning to Hyperlocal Recruitment.</h2>
            <p>
              GigKaro focuses on local gig and frontline hiring requirements.
            </p>
            <p>
              Once a business has defined the workforce needed for a new city, it
              can share the role and location details for recruitment assessment.
            </p>
            <div className="ncwl-fit-points">
              <span>
                <MapPin size={15} aria-hidden />
                Location-specific briefs
              </span>
              <span>
                <Users size={15} aria-hidden />
                Frontline role planning
              </span>
            </div>
          </div>
        </div>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {newCityWorkforceLaunchChecklistFaqs.map((item) => (
            <details key={item.question} name="ncwl-faq">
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
              A New Market Needs a Workforce Plan Before It Needs a Launch
              Announcement.
            </h2>
            <p>
              Organize your hiring requirements and explore local recruitment
              opportunities.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Checklist completion is a planning aid only.
              Employers remain responsible for eligibility, suitability and
              onboarding decisions unless otherwise agreed.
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
            id="new-city-workforce-launch-checklist-form"
            sourcePage={SOURCE}
            roleOptions={newCityWorkforceLaunchChecklistRoleOptions}
            submitLabel="Discuss New City Workforce Hiring"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Planning a new city launch?</strong>
          <small>Organize hiring requirements first</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={(e) => {
            e.preventDefault();
            continueToPlan("sticky_discuss_new_city");
          }}
        >
          Discuss Hiring
        </a>
      </div>
    </article>
  );
}
