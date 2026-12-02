"use client";

import { useMemo, useState } from "react";
import Link from "next/link";
import {
  ArrowLeft,
  ArrowRight,
  Building2,
  ClipboardList,
  Download,
  MapPin,
  Plus,
  Trash2,
  Users,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  gigWorkforcePlannerEngagementOptions,
  gigWorkforcePlannerFaqs,
  gigWorkforcePlannerIndustries,
  gigWorkforcePlannerPath,
  gigWorkforcePlannerRoleOptions,
  gigWorkforcePlannerRolesByIndustry,
  gigWorkforcePlannerShiftOptions,
} from "@/data/gig-workforce-planner";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = gigWorkforcePlannerPath;

type PlannerStep = 1 | 2 | 3 | 4 | 5 | 6 | 7;

type WorkLocation = {
  id: string;
  city: string;
  state: string;
  pincodeOrAddress: string;
  siteName: string;
};

type RequirementRow = {
  id: string;
  locationId: string;
  role: string;
  headcount: string;
  shift: string;
  engagement: string;
  compensation: string;
  experience: string;
  qualifications: string;
  joiningDate: string;
};

const plannerSteps = [
  { step: 1 as const, label: "Industry" },
  { step: 2 as const, label: "Locations" },
  { step: 3 as const, label: "Roles" },
  { step: 4 as const, label: "Headcount" },
  { step: 5 as const, label: "Conditions" },
  { step: 6 as const, label: "Review" },
  { step: 7 as const, label: "Export" },
];

const useCases = [
  {
    title: "New Facility Launches",
    body: "Plan initial operational workforce requirements.",
  },
  {
    title: "Multi-City Expansion",
    body: "Organize roles across markets.",
  },
  {
    title: "High-Volume Recruitment",
    body: "Separate bulk hiring targets into clear requirements.",
  },
  {
    title: "Replacement Hiring",
    body: "Record vacancies across existing locations.",
  },
  {
    title: "New Service Categories",
    body: "Plan workforce requirements for additional operations.",
  },
] as const;

const relatedLinks = [
  {
    label: "Hyperlocal Workforce Infrastructure",
    href: "/hyperlocal-workforce-infrastructure/",
  },
  { label: "Bulk Frontline Hiring", href: "/bulk-frontline-hiring/" },
  {
    label: "Frontline Hiring Cost Calculator",
    href: "/tools/frontline-hiring-cost-calculator/",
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
    label: "Multi-City Workforce Hiring",
    href: "/multi-city-workforce-hiring/",
  },
] as const;

const examplePlan = [
  {
    location: "Location A",
    role: "Delivery Partners and Riders",
    headcount: 30,
  },
  {
    location: "Location B",
    role: "Warehouse Associates",
    headcount: 20,
  },
  {
    location: "Location C",
    role: "Retail Store Personnel",
    headcount: 10,
  },
] as const;

let idSeq = 0;

function nextId(prefix: string) {
  idSeq += 1;
  return `${prefix}-${idSeq}`;
}

function createLocation(seed?: Partial<WorkLocation>): WorkLocation {
  return {
    id: nextId("gwp-loc"),
    city: seed?.city || "",
    state: seed?.state || "",
    pincodeOrAddress: seed?.pincodeOrAddress || "",
    siteName: seed?.siteName || "",
  };
}

function createRequirement(
  seed?: Partial<RequirementRow>,
): RequirementRow {
  return {
    id: nextId("gwp-req"),
    locationId: seed?.locationId || "",
    role: seed?.role || "",
    headcount: seed?.headcount || "",
    shift: seed?.shift || "",
    engagement: seed?.engagement || "",
    compensation: seed?.compensation || "",
    experience: seed?.experience || "",
    qualifications: seed?.qualifications || "",
    joiningDate: seed?.joiningDate || "",
  };
}

function locationLabel(location: WorkLocation): string {
  const parts = [
    location.siteName.trim(),
    location.city.trim(),
    location.state.trim(),
    location.pincodeOrAddress.trim(),
  ].filter(Boolean);
  return parts.length ? parts.join(" · ") : "Location TBD";
}

function parseHeadcount(value: string): number {
  const n = Number(value.replace(/,/g, "").trim());
  return Number.isFinite(n) && n > 0 ? n : 0;
}

function buildSummaryText(
  industry: string,
  locations: WorkLocation[],
  requirements: RequirementRow[],
  totals: {
    plannedHires: number;
    locationCount: number;
    roleCount: number;
    byLocation: { label: string; headcount: number }[];
    byRole: { label: string; headcount: number }[];
  },
): string {
  const locationMap = new Map(locations.map((loc) => [loc.id, loc]));
  const lines = [
    "GigKaro Gig Workforce Planner — requirement summary",
    "Gig workforce planner — requirement summary by location and role.",
    "",
    `Industry: ${industry || "Not specified"}`,
    `Total planned hires: ${totals.plannedHires}`,
    `Total locations: ${totals.locationCount}`,
    `Total role categories: ${totals.roleCount}`,
    "",
    "Requirements:",
  ];

  requirements.forEach((row, index) => {
    const loc = locationMap.get(row.locationId);
    lines.push(
      [
        `${index + 1}.`,
        row.role || "Role TBD",
        loc ? locationLabel(loc) : "Location TBD",
        row.headcount.trim()
          ? `${row.headcount.trim()} planned hires`
          : "headcount TBD",
        row.shift ? `shift ${row.shift}` : null,
        row.engagement ? `engagement ${row.engagement}` : null,
        row.compensation.trim()
          ? `compensation ${row.compensation.trim()}`
          : null,
        row.experience.trim()
          ? `experience ${row.experience.trim()}`
          : null,
        row.qualifications.trim()
          ? `qualifications ${row.qualifications.trim()}`
          : null,
        row.joiningDate ? `joining ${row.joiningDate}` : null,
      ]
        .filter(Boolean)
        .join(" · "),
    );
  });

  lines.push("", "Location breakdown:");
  totals.byLocation.forEach((item) => {
    lines.push(`- ${item.label}: ${item.headcount}`);
  });
  lines.push("", "Role breakdown:");
  totals.byRole.forEach((item) => {
    lines.push(`- ${item.label}: ${item.headcount}`);
  });

  return lines.join("\n");
}

export function GigWorkforcePlannerPage() {
  const [step, setStep] = useState<PlannerStep>(1);
  const [industry, setIndustry] = useState("");
  const [locations, setLocations] = useState<WorkLocation[]>([
    createLocation(),
  ]);
  const [selectedRoles, setSelectedRoles] = useState<string[]>([]);
  const [customRole, setCustomRole] = useState("");
  const [requirements, setRequirements] = useState<RequirementRow[]>([]);
  const [stepError, setStepError] = useState("");
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  const industryRoles = useMemo(() => {
    if (!industry) return [...gigWorkforcePlannerRoleOptions];
    return [
      ...(gigWorkforcePlannerRolesByIndustry[industry] ||
        gigWorkforcePlannerRoleOptions),
    ];
  }, [industry]);

  const roleChoices = useMemo(() => {
    const set = new Set([...industryRoles, ...selectedRoles]);
    return Array.from(set);
  }, [industryRoles, selectedRoles]);

  const totals = useMemo(() => {
    const filled = requirements.filter(
      (row) => row.role.trim() || row.locationId || row.headcount.trim(),
    );
    const plannedHires = filled.reduce(
      (sum, row) => sum + parseHeadcount(row.headcount),
      0,
    );
    const locationIds = new Set(
      filled.map((row) => row.locationId).filter(Boolean),
    );
    const roles = new Set(
      filled.map((row) => row.role.trim()).filter(Boolean),
    );

    const byLocationMap = new Map<string, number>();
    const byRoleMap = new Map<string, number>();
    filled.forEach((row) => {
      const count = parseHeadcount(row.headcount);
      const loc = locations.find((item) => item.id === row.locationId);
      const locKey = loc ? locationLabel(loc) : "Location TBD";
      byLocationMap.set(locKey, (byLocationMap.get(locKey) || 0) + count);
      const roleKey = row.role.trim() || "Role TBD";
      byRoleMap.set(roleKey, (byRoleMap.get(roleKey) || 0) + count);
    });

    return {
      plannedHires,
      locationCount: locationIds.size || locations.filter((l) =>
        l.city.trim() || l.siteName.trim() || l.pincodeOrAddress.trim(),
      ).length,
      roleCount: roles.size || selectedRoles.length,
      byLocation: Array.from(byLocationMap.entries()).map(
        ([label, headcount]) => ({ label, headcount }),
      ),
      byRole: Array.from(byRoleMap.entries()).map(([label, headcount]) => ({
        label,
        headcount,
      })),
      filledCount: filled.length,
    };
  }, [requirements, locations, selectedRoles]);

  function updateLocation(id: string, patch: Partial<WorkLocation>) {
    setLocations((prev) =>
      prev.map((item) => (item.id === id ? { ...item, ...patch } : item)),
    );
  }

  function updateRequirement(id: string, patch: Partial<RequirementRow>) {
    setRequirements((prev) =>
      prev.map((item) => (item.id === id ? { ...item, ...patch } : item)),
    );
  }

  function toggleRole(role: string) {
    setSelectedRoles((prev) =>
      prev.includes(role) ? prev.filter((item) => item !== role) : [...prev, role],
    );
  }

  function addCustomRole() {
    const value = customRole.trim();
    if (!value) return;
    setSelectedRoles((prev) =>
      prev.includes(value) ? prev : [...prev, value],
    );
    setCustomRole("");
    trackEmployerCta(SOURCE, "add_custom_role");
  }

  function syncRequirementMatrix() {
    const usableLocations = locations.filter(
      (loc) =>
        loc.city.trim() ||
        loc.state.trim() ||
        loc.pincodeOrAddress.trim() ||
        loc.siteName.trim(),
    );
    const locationPool =
      usableLocations.length > 0 ? usableLocations : locations;
    const roles =
      selectedRoles.length > 0 ? selectedRoles : industryRoles.slice(0, 1);

    setRequirements((prev) => {
      const existing = new Map(
        prev.map((row) => [`${row.locationId}::${row.role}`, row]),
      );
      const next: RequirementRow[] = [];
      locationPool.forEach((loc) => {
        roles.forEach((role) => {
          const key = `${loc.id}::${role}`;
          const prior = existing.get(key);
          next.push(
            prior ||
              createRequirement({
                locationId: loc.id,
                role,
              }),
          );
        });
      });
      return next.length > 0 ? next : [createRequirement()];
    });
  }

  function goToStep(next: PlannerStep) {
    if (next >= 4 && selectedRoles.length > 0) {
      syncRequirementMatrix();
    }
    setStepError("");
    setStep(next);
    trackEmployerCta(SOURCE, `planner_step_${next}`);
    document.getElementById("planner")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  function validateAndAdvance() {
    if (step === 1) {
      if (!industry) {
        setStepError("Select an industry to continue.");
        return;
      }
      goToStep(2);
      return;
    }
    if (step === 2) {
      const usable = locations.some(
        (loc) =>
          loc.city.trim() ||
          loc.siteName.trim() ||
          loc.pincodeOrAddress.trim(),
      );
      if (!usable) {
        setStepError("Add at least one work location with a city or site.");
        return;
      }
      goToStep(3);
      return;
    }
    if (step === 3) {
      if (selectedRoles.length === 0) {
        setStepError("Select at least one workforce role.");
        return;
      }
      goToStep(4);
      return;
    }
    if (step === 4) {
      const hasHeadcount = requirements.some(
        (row) => parseHeadcount(row.headcount) > 0,
      );
      if (!hasHeadcount) {
        setStepError("Assign headcount for at least one role and location.");
        return;
      }
      goToStep(5);
      return;
    }
    if (step === 5) {
      goToStep(6);
      return;
    }
    if (step === 6) {
      goToStep(7);
    }
  }

  function goBack() {
    if (step === 1) return;
    goToStep((step - 1) as PlannerStep);
  }

  function loadExamplePlan() {
    const locA = createLocation({
      city: "Bengaluru",
      state: "Karnataka",
      siteName: "Location A",
      pincodeOrAddress: "560001",
    });
    const locB = createLocation({
      city: "Hyderabad",
      state: "Telangana",
      siteName: "Location B",
      pincodeOrAddress: "500081",
    });
    const locC = createLocation({
      city: "Pune",
      state: "Maharashtra",
      siteName: "Location C",
      pincodeOrAddress: "411001",
    });
    setIndustry("Quick commerce");
    setLocations([locA, locB, locC]);
    setSelectedRoles([
      "Delivery Partners and Riders",
      "Warehouse Associates",
      "Retail Store Personnel",
    ]);
    setRequirements([
      createRequirement({
        locationId: locA.id,
        role: "Delivery Partners and Riders",
        headcount: "30",
        shift: "Flexible / gig",
        engagement: "Gig / on-demand",
        joiningDate: "",
      }),
      createRequirement({
        locationId: locB.id,
        role: "Warehouse Associates",
        headcount: "20",
        shift: "Day shift",
        engagement: "Full-time employment",
      }),
      createRequirement({
        locationId: locC.id,
        role: "Retail Store Personnel",
        headcount: "10",
        shift: "Rotational",
        engagement: "Contract / temporary",
      }),
    ]);
    setStepError("");
    setStep(6);
    trackEmployerCta(SOURCE, "load_example_plan");
    document.getElementById("planner")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  function downloadSummary() {
    const text = buildSummaryText(industry, locations, requirements, totals);
    const blob = new Blob([text], { type: "text/plain;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const anchor = document.createElement("a");
    anchor.href = url;
    anchor.download = "gigkaro-workforce-plan.txt";
    anchor.click();
    URL.revokeObjectURL(url);
    trackEmployerCta(SOURCE, "download_workforce_plan");
  }

  function submitPlan() {
    const first = requirements.find(
      (row) => row.role || row.headcount.trim() || row.locationId,
    );
    const firstLoc = locations.find((loc) => loc.id === first?.locationId);
    const summary = buildSummaryText(
      industry,
      locations,
      requirements,
      totals,
    );

    setDraft({
      city: firstLoc?.city.trim() || "",
      areaPincode:
        firstLoc?.pincodeOrAddress.trim() ||
        firstLoc?.siteName.trim() ||
        "",
      role: first?.role || "",
      headcount:
        totals.plannedHires > 0 ? String(totals.plannedHires) : "",
      joiningDate: first?.joiningDate || "",
      shiftSchedule: first?.shift || "",
      additionalRequirements: summary,
      eligibility:
        "Gig workforce planner enquiry. Requirement plan by location and role.",
    });
    trackEmployerCta(SOURCE, "submit_workforce_plan", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="dwe-page gwp-page">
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
            <Breadcrumb items={[{ label: "Gig Workforce Planner" }]} />
            <p className="eyebrow">INTERACTIVE WORKFORCE PLANNING</p>
            <h1>Turn Your Workforce Target Into a Hiring Plan.</h1>
            <p className="dss-lead">
              A business may know that it needs more frontline workers.
            </p>
            <p>But before recruitment begins, the requirement should answer several questions.</p>
            <p>Which roles are needed? Where will people work? How many are required? When are they expected to join?</p>
            <p>
              The Gig Workforce Planner helps employers organize these inputs
              into a structured hiring brief.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#planner"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "build_workforce_plan",
                    "#planner",
                  )
                }
              >
                Build Your Workforce Plan
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#how-it-works"
                onClick={() =>
                  trackEmployerCta(SOURCE, "see_how_planning_works", "#how-it-works")
                }
              >
                See How Planning Works
              </a>
            </div>
            <p className="dph-support-line">
              Build a structured workforce requirement plan by location and role.
            </p>
          </div>
          <aside
            className="dwe-hero-panel gwp-hero-panel"
            aria-label="Workforce plan snapshot"
          >
            <div className="dwe-hero-panel-head">
              <ClipboardList size={16} aria-hidden />
              <div>
                <strong>Plan snapshot</strong>
                <span>
                  Live totals from your planner inputs — no availability
                  predictions
                </span>
              </div>
            </div>
            <dl className="gwp-hero-stats" aria-live="polite">
              <div>
                <dt>Total planned hires</dt>
                <dd>{totals.plannedHires.toLocaleString("en-IN")}</dd>
              </div>
              <div>
                <dt>Locations</dt>
                <dd>{totals.locationCount.toLocaleString("en-IN")}</dd>
              </div>
              <div>
                <dt>Role categories</dt>
                <dd>{totals.roleCount.toLocaleString("en-IN")}</dd>
              </div>
              <div>
                <dt>Planner step</dt>
                <dd>
                  {step} / {plannerSteps.length}
                </dd>
              </div>
            </dl>
            <div className="dwe-hero-panel-actions">
              <button
                type="button"
                className="button button-outline"
                onClick={loadExamplePlan}
              >
                Load illustration
              </button>
              <a
                className="button button-primary"
                href="#planner"
                onClick={() =>
                  trackEmployerCta(SOURCE, "hero_open_planner", "#planner")
                }
              >
                Open planner
                <ArrowRight size={15} aria-hidden />
              </a>
            </div>
            <p>No contact details required until you choose to submit.</p>
          </aside>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why workforce planning matters</p>
        <h2>A Headcount Number Is Not a Complete Hiring Requirement.</h2>
        <p>A company may plan to recruit 200 workers.</p>
        <p>
          But those workers may be needed across several roles, shifts and
          locations.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Roles</span>
            <p>Separate requirements by workforce category.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Locations</span>
            <p>Map people to cities, sites and service areas.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Conditions</span>
            <p>Capture shifts, engagement models and joining dates.</p>
          </li>
          <li>
            <span className="dph-challenge-tag">Clarity</span>
            <p>
              Without separating these requirements, the hiring plan can be
              difficult to evaluate.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            A structured workforce brief helps employers communicate what they
            need. The objective is to make recruitment requirements more
            specific and actionable.
          </p>
        </aside>
      </section>

      <section className="container section dph-block" id="planner">
        <p className="eyebrow">The interactive planner</p>
        <h2>Build a Workforce Requirement by Role and Location.</h2>
        <p>
          Progress through each step. Your entries stay in this browser session
          so you can move back, edit rows and review before export or
          submission.
        </p>

        <div className="dss-brief panel gwp-planner">
          <ol className="gwp-stepper" aria-label="Planner steps">
            {plannerSteps.map((item) => (
              <li
                key={item.step}
                className={
                  item.step === step
                    ? "gwp-step gwp-step-active"
                    : item.step < step
                      ? "gwp-step gwp-step-done"
                      : "gwp-step"
                }
              >
                <button
                  type="button"
                  onClick={() => {
                    if (item.step <= step) goToStep(item.step);
                  }}
                  disabled={item.step > step}
                  aria-current={item.step === step ? "step" : undefined}
                >
                  <span>{String(item.step).padStart(2, "0")}</span>
                  {item.label}
                </button>
              </li>
            ))}
          </ol>

          {step === 1 ? (
            <div className="gwp-step-panel">
              <h3>Step 1 — Select Industry</h3>
              <p>Choose the operating category that best matches your plan.</p>
              <div className="gwp-choice-grid">
                {gigWorkforcePlannerIndustries.map((option) => (
                  <button
                    key={option}
                    type="button"
                    className={
                      industry === option
                        ? "gwp-choice gwp-choice-active"
                        : "gwp-choice"
                    }
                    aria-pressed={industry === option}
                    onClick={() => {
                      setIndustry(option);
                      setStepError("");
                      trackEmployerCta(SOURCE, "select_industry");
                    }}
                  >
                    {option}
                  </button>
                ))}
              </div>
            </div>
          ) : null}

          {step === 2 ? (
            <div className="gwp-step-panel">
              <h3>Step 2 — Add Work Locations</h3>
              <p>
                Capture city, state, pincode or work address, and site or
                service area name. Add multiple locations as needed.
              </p>
              <div className="gwp-location-list">
                {locations.map((location, index) => (
                  <div className="gwp-location-card" key={location.id}>
                    <div className="gwp-location-card-head">
                      <strong>
                        <MapPin size={14} aria-hidden /> Location {index + 1}
                      </strong>
                      <button
                        type="button"
                        className="dwe-planner-remove"
                        aria-label={`Remove location ${index + 1}`}
                        disabled={locations.length === 1}
                        onClick={() =>
                          setLocations((prev) =>
                            prev.filter((item) => item.id !== location.id),
                          )
                        }
                      >
                        <Trash2 size={16} aria-hidden />
                      </button>
                    </div>
                    <div className="gwp-location-grid">
                      <div className="form-field">
                        <label htmlFor={`gwp-city-${location.id}`}>City</label>
                        <input
                          id={`gwp-city-${location.id}`}
                          value={location.city}
                          onChange={(e) =>
                            updateLocation(location.id, {
                              city: e.target.value,
                            })
                          }
                          placeholder="City"
                        />
                      </div>
                      <div className="form-field">
                        <label htmlFor={`gwp-state-${location.id}`}>
                          State
                        </label>
                        <input
                          id={`gwp-state-${location.id}`}
                          value={location.state}
                          onChange={(e) =>
                            updateLocation(location.id, {
                              state: e.target.value,
                            })
                          }
                          placeholder="State"
                        />
                      </div>
                      <div className="form-field">
                        <label htmlFor={`gwp-pin-${location.id}`}>
                          Pincode or work address
                        </label>
                        <input
                          id={`gwp-pin-${location.id}`}
                          value={location.pincodeOrAddress}
                          onChange={(e) =>
                            updateLocation(location.id, {
                              pincodeOrAddress: e.target.value,
                            })
                          }
                          placeholder="Pincode / address"
                        />
                      </div>
                      <div className="form-field">
                        <label htmlFor={`gwp-site-${location.id}`}>
                          Site or service area name
                        </label>
                        <input
                          id={`gwp-site-${location.id}`}
                          value={location.siteName}
                          onChange={(e) =>
                            updateLocation(location.id, {
                              siteName: e.target.value,
                            })
                          }
                          placeholder="Facility / store / zone"
                        />
                      </div>
                    </div>
                  </div>
                ))}
              </div>
              <button
                type="button"
                className="button button-outline"
                onClick={() => {
                  setLocations((prev) => [...prev, createLocation()]);
                  trackEmployerCta(SOURCE, "add_location");
                }}
              >
                <Plus size={16} aria-hidden />
                Add location
              </button>
            </div>
          ) : null}

          {step === 3 ? (
            <div className="gwp-step-panel">
              <h3>Step 3 — Select Workforce Roles</h3>
              <p>
                Choose one or more roles relevant to {industry || "your industry"}.
                You can also enter a custom role.
              </p>
              <div className="gwp-choice-grid">
                {roleChoices.map((role) => (
                  <button
                    key={role}
                    type="button"
                    className={
                      selectedRoles.includes(role)
                        ? "gwp-choice gwp-choice-active"
                        : "gwp-choice"
                    }
                    aria-pressed={selectedRoles.includes(role)}
                    onClick={() => toggleRole(role)}
                  >
                    {role}
                  </button>
                ))}
              </div>
              <div className="gwp-custom-role">
                <div className="form-field">
                  <label htmlFor="gwp-custom-role">Custom role</label>
                  <input
                    id="gwp-custom-role"
                    value={customRole}
                    onChange={(e) => setCustomRole(e.target.value)}
                    placeholder="Enter a role not listed above"
                  />
                </div>
                <button
                  type="button"
                  className="button button-outline"
                  onClick={addCustomRole}
                >
                  Add custom role
                </button>
              </div>
            </div>
          ) : null}

          {step === 4 ? (
            <div className="gwp-step-panel">
              <h3>Step 4 — Assign Headcount</h3>
              <p>Specify planned hires for each role and location.</p>
              <div
                className="dwe-planner-table gwp-matrix"
                role="table"
                aria-label="Headcount by role and location"
              >
                <div className="dwe-planner-head" role="row">
                  <span role="columnheader">Location</span>
                  <span role="columnheader">Role</span>
                  <span role="columnheader">Headcount</span>
                  <span role="columnheader" className="sr-only">
                    Remove
                  </span>
                </div>
                {requirements.map((row, index) => {
                  const loc = locations.find(
                    (item) => item.id === row.locationId,
                  );
                  return (
                    <div className="dwe-planner-row" role="row" key={row.id}>
                      <div className="form-field" role="cell">
                        <label
                          className="sr-only"
                          htmlFor={`gwp-hc-loc-${row.id}`}
                        >
                          Location {index + 1}
                        </label>
                        <select
                          id={`gwp-hc-loc-${row.id}`}
                          value={row.locationId}
                          onChange={(e) =>
                            updateRequirement(row.id, {
                              locationId: e.target.value,
                            })
                          }
                        >
                          <option value="">Select location</option>
                          {locations.map((item) => (
                            <option key={item.id} value={item.id}>
                              {locationLabel(item)}
                            </option>
                          ))}
                        </select>
                      </div>
                      <div className="form-field" role="cell">
                        <label
                          className="sr-only"
                          htmlFor={`gwp-hc-role-${row.id}`}
                        >
                          Role {index + 1}
                        </label>
                        <select
                          id={`gwp-hc-role-${row.id}`}
                          value={row.role}
                          onChange={(e) =>
                            updateRequirement(row.id, { role: e.target.value })
                          }
                        >
                          <option value="">Select role</option>
                          {roleChoices.map((role) => (
                            <option key={role} value={role}>
                              {role}
                            </option>
                          ))}
                        </select>
                      </div>
                      <div className="form-field" role="cell">
                        <label
                          className="sr-only"
                          htmlFor={`gwp-hc-count-${row.id}`}
                        >
                          Headcount {index + 1}
                          {loc ? ` at ${locationLabel(loc)}` : ""}
                        </label>
                        <input
                          id={`gwp-hc-count-${row.id}`}
                          type="number"
                          min={1}
                          max={10000}
                          value={row.headcount}
                          onChange={(e) =>
                            updateRequirement(row.id, {
                              headcount: e.target.value.replace(/[^\d]/g, ""),
                            })
                          }
                          placeholder="e.g. 30"
                        />
                      </div>
                      <button
                        type="button"
                        className="dwe-planner-remove"
                        aria-label={`Remove requirement ${index + 1}`}
                        disabled={requirements.length === 1}
                        onClick={() =>
                          setRequirements((prev) =>
                            prev.filter((item) => item.id !== row.id),
                          )
                        }
                      >
                        <Trash2 size={16} aria-hidden />
                      </button>
                    </div>
                  );
                })}
              </div>
              <button
                type="button"
                className="button button-outline"
                onClick={() =>
                  setRequirements((prev) => [
                    ...prev,
                    createRequirement({
                      locationId: locations[0]?.id || "",
                      role: selectedRoles[0] || "",
                    }),
                  ])
                }
              >
                <Plus size={16} aria-hidden />
                Add requirement row
              </button>
            </div>
          ) : null}

          {step === 5 ? (
            <div className="gwp-step-panel">
              <h3>Step 5 — Define Working Conditions</h3>
              <p>
                Capture shift, engagement model, compensation, experience,
                qualifications and expected joining date for each requirement.
              </p>
              <div className="gwp-condition-list">
                {requirements.map((row, index) => {
                  const loc = locations.find(
                    (item) => item.id === row.locationId,
                  );
                  return (
                    <div className="gwp-condition-card" key={row.id}>
                      <strong>
                        {row.role || "Role TBD"} ·{" "}
                        {loc ? locationLabel(loc) : "Location TBD"} ·{" "}
                        {row.headcount || "0"} hires
                      </strong>
                      <div className="gwp-condition-grid">
                        <div className="form-field">
                          <label htmlFor={`gwp-shift-${row.id}`}>
                            Shift {index + 1}
                          </label>
                          <select
                            id={`gwp-shift-${row.id}`}
                            value={row.shift}
                            onChange={(e) =>
                              updateRequirement(row.id, {
                                shift: e.target.value,
                              })
                            }
                          >
                            <option value="">Select shift</option>
                            {gigWorkforcePlannerShiftOptions.map((option) => (
                              <option key={option} value={option}>
                                {option}
                              </option>
                            ))}
                          </select>
                        </div>
                        <div className="form-field">
                          <label htmlFor={`gwp-engage-${row.id}`}>
                            Employment or gig model
                          </label>
                          <select
                            id={`gwp-engage-${row.id}`}
                            value={row.engagement}
                            onChange={(e) =>
                              updateRequirement(row.id, {
                                engagement: e.target.value,
                              })
                            }
                          >
                            <option value="">Select model</option>
                            {gigWorkforcePlannerEngagementOptions.map(
                              (option) => (
                                <option key={option} value={option}>
                                  {option}
                                </option>
                              ),
                            )}
                          </select>
                        </div>
                        <div className="form-field">
                          <label htmlFor={`gwp-comp-${row.id}`}>
                            Compensation
                          </label>
                          <input
                            id={`gwp-comp-${row.id}`}
                            value={row.compensation}
                            onChange={(e) =>
                              updateRequirement(row.id, {
                                compensation: e.target.value,
                              })
                            }
                            placeholder="e.g. INR / day or monthly"
                          />
                        </div>
                        <div className="form-field">
                          <label htmlFor={`gwp-exp-${row.id}`}>
                            Relevant experience
                          </label>
                          <input
                            id={`gwp-exp-${row.id}`}
                            value={row.experience}
                            onChange={(e) =>
                              updateRequirement(row.id, {
                                experience: e.target.value,
                              })
                            }
                            placeholder="e.g. 6+ months delivery"
                          />
                        </div>
                        <div className="form-field gwp-span-2">
                          <label htmlFor={`gwp-qual-${row.id}`}>
                            Mandatory qualifications or documentation
                          </label>
                          <input
                            id={`gwp-qual-${row.id}`}
                            value={row.qualifications}
                            onChange={(e) =>
                              updateRequirement(row.id, {
                                qualifications: e.target.value,
                              })
                            }
                            placeholder="e.g. Aadhaar, two-wheeler, local address"
                          />
                        </div>
                        <div className="form-field">
                          <label htmlFor={`gwp-join-${row.id}`}>
                            Expected joining date
                          </label>
                          <input
                            id={`gwp-join-${row.id}`}
                            type="date"
                            value={row.joiningDate}
                            onChange={(e) =>
                              updateRequirement(row.id, {
                                joiningDate: e.target.value,
                              })
                            }
                          />
                        </div>
                      </div>
                    </div>
                  );
                })}
              </div>
            </div>
          ) : null}

          {step === 6 || step === 7 ? (
            <div className="gwp-step-panel">
              <h3>
                {step === 6
                  ? "Step 6 — Review the Plan"
                  : "Step 7 — Export or Submit"}
              </h3>
              <p>
                {step === 6
                  ? "Review the structured requirement table before export or submission."
                  : "Download a summary or share the completed requirement with GigKaro."}
              </p>
              <div
                className="dwe-planner-table gwp-review-table"
                role="table"
                aria-label="Workforce requirement review"
              >
                <div className="dwe-planner-head" role="row">
                  <span role="columnheader">Location</span>
                  <span role="columnheader">Role</span>
                  <span role="columnheader">Headcount</span>
                  <span role="columnheader">Shift</span>
                  <span role="columnheader">Engagement</span>
                  <span role="columnheader">Joining</span>
                </div>
                {requirements.map((row) => {
                  const loc = locations.find(
                    (item) => item.id === row.locationId,
                  );
                  return (
                    <div className="dwe-planner-row" role="row" key={row.id}>
                      <span role="cell">
                        {loc ? locationLabel(loc) : "—"}
                      </span>
                      <span role="cell">{row.role || "—"}</span>
                      <span role="cell">{row.headcount || "—"}</span>
                      <span role="cell">{row.shift || "—"}</span>
                      <span role="cell">{row.engagement || "—"}</span>
                      <span role="cell">{row.joiningDate || "—"}</span>
                    </div>
                  );
                })}
              </div>
              {step === 7 ? (
                <div className="gwp-export-actions">
                  <button
                    type="button"
                    className="button button-outline"
                    onClick={downloadSummary}
                  >
                    <Download size={16} aria-hidden />
                    Download summary
                  </button>
                  <button
                    type="button"
                    className="button button-primary"
                    onClick={submitPlan}
                  >
                    Submit My Workforce Plan
                    <ArrowRight size={16} aria-hidden />
                  </button>
                </div>
              ) : null}
            </div>
          ) : null}

          {stepError ? (
            <p className="gwp-validation" role="status">
              {stepError}
            </p>
          ) : null}

          <div className="dwe-planner-actions">
            <button
              type="button"
              className="button button-outline"
              onClick={goBack}
              disabled={step === 1}
            >
              <ArrowLeft size={16} aria-hidden />
              Back
            </button>
            {step < 7 ? (
              <button
                type="button"
                className="button button-primary"
                onClick={validateAndAdvance}
              >
                {step === 6 ? "Continue to export" : "Continue"}
                <ArrowRight size={16} aria-hidden />
              </button>
            ) : null}
          </div>
          <p className="gwp-disclaimer">
            Session progress is kept while this page remains open. Contact
            details are requested only if you submit an enquiry.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="summary">
        <p className="eyebrow">Workforce summary</p>
        <h2>See the Complete Requirement Before Recruitment Begins.</h2>
        <p>
          Totals below are calculated from your planner inputs only. Predicted
          availability and hiring success rates are not shown.
        </p>
        <div className="gwp-summary-grid" aria-live="polite">
          <article>
            <Users size={18} aria-hidden />
            <h3>Total Planned Hires</h3>
            <p>{totals.plannedHires.toLocaleString("en-IN")}</p>
          </article>
          <article>
            <MapPin size={18} aria-hidden />
            <h3>Total Locations</h3>
            <p>{totals.locationCount.toLocaleString("en-IN")}</p>
          </article>
          <article>
            <ClipboardList size={18} aria-hidden />
            <h3>Total Role Categories</h3>
            <p>{totals.roleCount.toLocaleString("en-IN")}</p>
          </article>
        </div>
        <div className="gwp-breakdown-grid">
          <div>
            <h3>Location Breakdown</h3>
            {totals.byLocation.length === 0 ? (
              <p>Add headcount in the planner to see location totals.</p>
            ) : (
              <ul>
                {totals.byLocation.map((item) => (
                  <li key={item.label}>
                    <span>{item.label}</span>
                    <strong>{item.headcount}</strong>
                  </li>
                ))}
              </ul>
            )}
          </div>
          <div>
            <h3>Role Breakdown</h3>
            {totals.byRole.length === 0 ? (
              <p>Add headcount in the planner to see role totals.</p>
            ) : (
              <ul>
                {totals.byRole.map((item) => (
                  <li key={item.label}>
                    <span>{item.label}</span>
                    <strong>{item.headcount}</strong>
                  </li>
                ))}
              </ul>
            )}
          </div>
        </div>
      </section>

      <section className="container section dph-block" id="how-it-works">
        <p className="eyebrow">Workforce planning example</p>
        <h2>One Business. Multiple Local Requirements.</h2>
        <p>A multi-location business may plan:</p>
        <ul className="dph-challenge-points">
          {examplePlan.map((item) => (
            <li key={`${item.location}-${item.role}`}>
              <span className="dph-challenge-tag">{item.location}</span>
              <p>
                {item.headcount} {item.role.toLowerCase()} at {item.location}.
              </p>
            </li>
          ))}
        </ul>
        <aside className="dph-callout">
          <p>
            Total planned hires: 60. This example shows how the planner organizes multi-location requirements.
          </p>
        </aside>
        <button
          type="button"
          className="button button-outline gwp-example-cta"
          onClick={loadExamplePlan}
        >
          Load this example into the planner
        </button>
      </section>

      <section className="dss-scenarios-band">
        <div className="container section dph-block">
          <p className="eyebrow">Business use cases</p>
          <h2>When Structured Workforce Planning Helps</h2>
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

      <section className="container section dph-block">
        <p className="eyebrow">From plan to recruitment</p>
        <h2>A Clear Workforce Brief Is the First Step.</h2>
        <p>
          Once the plan is complete, the employer can choose to share it with
          GigKaro.
        </p>
        <p>
          The submission should contain the relevant locations, roles, headcount
          and conditions.
        </p>
        <p>
          GigKaro can then assess suitable recruitment opportunities. The tool
          must not promise automatic recruitment, instant candidate matching or
          guaranteed fulfillment.
        </p>
        <a
          className="button button-primary gwp-estimate-cta"
          href="#final-cta"
          onClick={submitPlan}
        >
          Submit My Workforce Plan
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>Workforce Planning Built Around Local Operating Requirements.</h2>
        <ul className="dph-point-list">
          <li>
            GigKaro&apos;s pincode-level recruitment positioning aligns with
            businesses that hire frontline workers across physical locations.
          </li>
          <li>
            The planner helps employers define those requirements in a
            structured format.
          </li>
          <li>
            GigKaro&apos;s recruitment support can then be discussed based on
            the submitted hiring brief.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {gigWorkforcePlannerFaqs.map((item) => (
            <details key={item.question} name="gwp-faq">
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
            <p className="eyebrow">Final step</p>
            <h2>
              Build the Plan. Define the Locations. Start the Recruitment
              Conversation.
            </h2>
            <p>
              Turn your workforce requirements into a clear, structured hiring
              brief.
            </p>
            <p>
              Contact details are collected only when you choose to submit. The
              planner itself does not require personal information.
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
            id="gig-workforce-planner-form"
            sourcePage={SOURCE}
            roleOptions={gigWorkforcePlannerRoleOptions}
            submitLabel="Create My Workforce Plan"
            draft={draft}
            extraFields={["shiftSchedule", "eligibility"]}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Building a workforce plan?</strong>
          <small>Organize roles, locations and headcount</small>
        </div>
        <a
          className="button button-primary"
          href="#planner"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_planner_cta", "#planner")
          }
        >
          Plan
        </a>
      </div>
    </article>
  );
}
