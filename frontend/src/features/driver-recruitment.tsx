"use client";

import { useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  Bike,
  Building2,
  IdCard,
  MapPinned,
  Route,
  Truck,
  Van,
} from "lucide-react";
import { Breadcrumb } from "@/components/primitives";
import {
  driverLicenseOptions,
  driverRecruitmentFaqs,
  driverRecruitmentPath,
  driverRoleOptions,
  driverVehicleOptions,
} from "@/data/driver-recruitment";
import {
  EmployerHiringForm,
  trackEmployerCta,
  type EmployerRequirementDraft,
} from "@/features/employer-hiring-form";

const SOURCE = driverRecruitmentPath;

const categories = [
  {
    title: "Delivery Van Drivers",
    body: "For relevant local delivery and distribution operations.",
    Icon: Van,
  },
  {
    title: "Commercial Vehicle Drivers",
    body: "For businesses requiring appropriately licensed commercial drivers.",
    Icon: Truck,
  },
  {
    title: "Light Commercial Vehicle Drivers",
    body: "For eligible LCV-related roles.",
    Icon: Truck,
  },
  {
    title: "Route Delivery Drivers",
    body: "For assigned distribution and delivery routes.",
    Icon: Route,
  },
  {
    title: "Fleet Support Drivers",
    body: "For relevant operational driving requirements.",
    Icon: MapPinned,
  },
  {
    title: "Two-Wheeler Delivery Riders",
    body: "For businesses with motorcycle-based delivery operations.",
    Icon: Bike,
  },
] as const;

const eligibilityItems = [
  "Vehicle type and category.",
  "Applicable driving license.",
  "Required experience.",
  "Reporting location.",
  "Route or operating geography.",
  "Shift and working conditions.",
  "Compensation and contractual terms.",
  "Any mandatory statutory or safety requirements.",
] as const;

const scenarios = [
  {
    title: "Fleet Expansion",
    body: "Additional vehicles may require new drivers.",
  },
  {
    title: "New Operating Locations",
    body: "New depots or routes may create location-specific vacancies.",
  },
  {
    title: "Replacement Recruitment",
    body: "Existing driver departures may require additional sourcing.",
  },
  {
    title: "Multiple Vehicle Categories",
    body: "A fleet may need separate recruitment criteria for different vehicle types.",
  },
] as const;

const steps = [
  {
    n: "01",
    title: "Define the fleet requirement.",
    body: "Share vehicle category, location and headcount.",
  },
  {
    n: "02",
    title: "Confirm eligibility.",
    body: "Specify licenses, experience and mandatory conditions.",
  },
  {
    n: "03",
    title: "Explore candidate channels.",
    body: "GigKaro assesses relevant recruitment opportunities.",
  },
  {
    n: "04",
    title: "Conduct employer checks.",
    body: "The employer verifies licenses, suitability and other requirements.",
  },
  {
    n: "05",
    title: "Coordinate joining.",
    body: "Proceed according to the agreed recruitment scope.",
  },
] as const;

const relatedLinks = [
  { label: "Bike Rider Recruitment", href: "/bike-rider-recruitment/" },
  { label: "Last-Mile Delivery Hiring", href: "/last-mile-delivery-hiring/" },
  { label: "Logistics Hub Staffing", href: "/logistics-hub-staffing/" },
  {
    label: "Delivery Workforce Expansion",
    href: "/delivery-workforce-expansion/",
  },
] as const;

export function DriverRecruitmentPage() {
  const [selector, setSelector] = useState({
    city: "",
    areaPincode: "",
    role: "",
    headcount: "",
    vehicleCategory: "",
    licenseRequirement: "",
    shiftSchedule: "",
    joiningDate: "",
    eligibility: "",
  });
  const [draft, setDraft] = useState<EmployerRequirementDraft | null>(null);

  function applySelector() {
    setDraft({
      city: selector.city.trim(),
      areaPincode: selector.areaPincode.trim(),
      role: selector.role,
      headcount: selector.headcount.trim(),
      vehicleCategory: selector.vehicleCategory,
      licenseRequirement: selector.licenseRequirement,
      shiftSchedule: selector.shiftSchedule.trim(),
      joiningDate: selector.joiningDate,
      eligibility: selector.eligibility.trim(),
    });
    trackEmployerCta(SOURCE, "vehicle_category_selector_continue", "#final-cta");
    document.getElementById("final-cta")?.scrollIntoView({
      behavior: "smooth",
      block: "start",
    });
  }

  return (
    <article className="drv-page">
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

      <section className="drv-hero">
        <div className="container drv-hero-grid">
          <div>
            <Breadcrumb items={[{ label: "Driver Recruitment" }]} />
            <p className="eyebrow">COMMERCIAL DRIVER RECRUITMENT</p>
            <h1>A Vehicle Is an Asset. A Qualified Driver Puts It to Work.</h1>
            <p className="dss-lead">
              Fleet operations depend on vehicles, routes, schedules and people
              who are legally and practically qualified to drive.
            </p>
            <p>
              When a business expands its fleet or needs replacement drivers,
              recruitment must account for vehicle category, operating geography
              and mandatory eligibility.
            </p>
            <p>
              GigKaro, a pincode-level gig and frontline hiring network built by
              EarlyJobs, helps businesses explore local recruitment for suitable
              commercial driving roles.
            </p>
            <div className="banner-actions">
              <a
                className="button button-primary"
                href="#final-cta"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "hire_drivers_for_fleet",
                    "#final-cta",
                  )
                }
              >
                Hire Drivers for Your Fleet
                <ArrowRight size={17} aria-hidden />
              </a>
              <a
                className="button button-outline"
                href="#categories"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "explore_driver_categories",
                    "#categories",
                  )
                }
              >
                Explore Driver Categories
              </a>
            </div>
          </div>
          <div className="drv-hero-side">
            <figure className="drv-hero-visual">
              <img
                src="/images/hiring/driver-recruitment.jpg"
                alt="Drivers and helpers loading delivery vans at an Indian logistics depot"
                width={960}
                height={720}
                decoding="async"
              />
              <figcaption>
                Fleet drivers for local and city route operations.
              </figcaption>
            </figure>
            <aside className="drv-hero-module" aria-label="Eligibility enquiry module">
              <p className="eyebrow">Compact enquiry</p>
              <strong>Vehicle + license first</strong>
              <p>
                Use the selector below to define vehicle category and license
                requirements before submitting a full hiring brief.
              </p>
              <a
                className="button button-primary"
                href="#vehicle-selector"
                onClick={() =>
                  trackEmployerCta(
                    SOURCE,
                    "open_vehicle_selector",
                    "#vehicle-selector",
                  )
                }
              >
                Open vehicle selector
                <ArrowRight size={15} aria-hidden />
              </a>
            </aside>
          </div>
        </div>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">The fleet hiring challenge</p>
        <h2>Hiring a Driver Is Not the Same as Filling a Generic Vacancy.</h2>
        <p>
          Different vehicles and operating environments require different
          qualifications.
        </p>
        <ul className="dph-challenge-points">
          <li>
            <span className="dph-challenge-tag">Role variance</span>
            <p>
              A local delivery van driver may have different responsibilities
              from a driver working on longer distribution routes.
            </p>
          </li>
          <li>
            <span className="dph-challenge-tag">Eligibility</span>
            <p>
              Employers must define the relevant vehicle category, license
              requirements, experience expectations and work schedule.
            </p>
          </li>
        </ul>
        <aside className="dph-callout">
          <p>
            Where applicable, they should also specify route conditions,
            reporting locations and mandatory documentation. Driver recruitment
            must prioritize legal eligibility and suitability.
          </p>
        </aside>
      </section>

      <section className="dss-roles-band" id="categories">
        <div className="container section dph-block">
          <p className="eyebrow">Driver categories</p>
          <h2>Recruitment for Different Fleet Requirements</h2>
          <p className="dph-section-intro">
            Each category requires separate eligibility criteria. GigKaro does
            not imply that every category is available in every location.
          </p>
          <div className="dss-role-grid">
            {categories.map(({ title, body, Icon }) => (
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

      <section className="container section dph-block">
        <p className="eyebrow">Eligibility first</p>
        <h2>The Right Driver Starts With the Right Requirements.</h2>
        <p>Employers should define:</p>
        <ul className="pph-checklist">
          {eligibilityItems.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
        <p>
          The employer remains responsible for legal compliance and appropriate
          verification unless responsibilities are specifically agreed
          otherwise.
        </p>
      </section>

      <section className="dss-scenarios-band">
        <div className="container section dph-block">
          <p className="eyebrow">Fleet expansion and replacement hiring</p>
          <h2>Different Fleet Plans Create Different Recruitment Needs.</h2>
          <div className="dss-scenario-grid">
            {scenarios.map((item) => (
              <article key={item.title}>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
          <p className="dph-section-intro">
            GigKaro can assess relevant recruitment requirements according to the
            operating location and role conditions.
          </p>
        </div>
      </section>

      <section className="container section dph-block" id="vehicle-selector">
        <p className="eyebrow">Signature recruitment module</p>
        <h2>Vehicle-Category Recruitment Selector</h2>
        <p>
          Define the fleet role around vehicle category and license before
          submitting the full employer enquiry.
        </p>
        <div className="dss-brief panel drv-selector">
          <div className="dss-brief-copy">
            <h3>
              <IdCard size={18} aria-hidden /> Vehicle &amp; eligibility brief
            </h3>
            <p>
              Prominent vehicle and license fields for fleet hiring requirements.
            </p>
          </div>
          <div className="dss-brief-grid">
            <div className="form-field">
              <label htmlFor="drv-city">City</label>
              <input
                id="drv-city"
                value={selector.city}
                onChange={(e) =>
                  setSelector((prev) => ({ ...prev, city: e.target.value }))
                }
                placeholder="e.g. Hyderabad"
              />
            </div>
            <div className="form-field">
              <label htmlFor="drv-depot">Depot / reporting location</label>
              <input
                id="drv-depot"
                value={selector.areaPincode}
                onChange={(e) =>
                  setSelector((prev) => ({
                    ...prev,
                    areaPincode: e.target.value,
                  }))
                }
                placeholder="e.g. Gachibowli / 500032"
              />
            </div>
            <div className="form-field">
              <label htmlFor="drv-role">Driver category</label>
              <select
                id="drv-role"
                value={selector.role}
                onChange={(e) =>
                  setSelector((prev) => ({ ...prev, role: e.target.value }))
                }
              >
                <option value="">Select category</option>
                {driverRoleOptions.map((role) => (
                  <option key={role} value={role}>
                    {role}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="drv-count">Number of drivers</label>
              <input
                id="drv-count"
                type="number"
                min={1}
                max={10000}
                value={selector.headcount}
                onChange={(e) =>
                  setSelector((prev) => ({
                    ...prev,
                    headcount: e.target.value,
                  }))
                }
                placeholder="e.g. 8"
              />
            </div>
            <div className="form-field">
              <label htmlFor="drv-vehicle">Vehicle category</label>
              <select
                id="drv-vehicle"
                value={selector.vehicleCategory}
                onChange={(e) =>
                  setSelector((prev) => ({
                    ...prev,
                    vehicleCategory: e.target.value,
                  }))
                }
              >
                <option value="">Select vehicle category</option>
                {driverVehicleOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="drv-license">License requirement</label>
              <select
                id="drv-license"
                value={selector.licenseRequirement}
                onChange={(e) =>
                  setSelector((prev) => ({
                    ...prev,
                    licenseRequirement: e.target.value,
                  }))
                }
              >
                <option value="">Select license</option>
                {driverLicenseOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="drv-shift">Shift / working conditions</label>
              <input
                id="drv-shift"
                value={selector.shiftSchedule}
                onChange={(e) =>
                  setSelector((prev) => ({
                    ...prev,
                    shiftSchedule: e.target.value,
                  }))
                }
                placeholder="e.g. Day routes / night dispatch"
              />
            </div>
            <div className="form-field">
              <label htmlFor="drv-joining">Expected joining date</label>
              <input
                id="drv-joining"
                type="date"
                value={selector.joiningDate}
                onChange={(e) =>
                  setSelector((prev) => ({
                    ...prev,
                    joiningDate: e.target.value,
                  }))
                }
              />
            </div>
            <div className="form-field form-field-full">
              <label htmlFor="drv-eligibility">
                Experience or other eligibility
              </label>
              <textarea
                id="drv-eligibility"
                value={selector.eligibility}
                onChange={(e) =>
                  setSelector((prev) => ({
                    ...prev,
                    eligibility: e.target.value,
                  }))
                }
                placeholder="Route experience, documents, safety requirements"
              />
            </div>
          </div>
          <button
            type="button"
            className="button button-primary"
            onClick={applySelector}
          >
            Continue to enquiry form
            <ArrowRight size={16} aria-hidden />
          </button>
        </div>
      </section>

      <section className="container section dph-block" id="how-it-works">
        <p className="eyebrow">How GigKaro works</p>
        <h2>From Fleet Requirement to Joining Coordination</h2>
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
              "share_driver_hiring_requirement",
              "#final-cta",
            )
          }
        >
          Share Your Driver Hiring Requirement
          <ArrowRight size={16} aria-hidden />
        </a>
      </section>

      <section className="container section dph-block">
        <p className="eyebrow">Why GigKaro</p>
        <h2>A Local Recruitment Approach for Fleet Operations.</h2>
        <ul className="dph-point-list">
          <li>
            Fleet hiring requirements are often tied to specific depots, routes
            and vehicle categories.
          </li>
          <li>
            GigKaro&apos;s hyperlocal recruitment positioning allows employers
            to describe these requirements more precisely.
          </li>
          <li>
            The objective is to support suitable candidate sourcing discussions
            for frontline transport roles.
          </li>
        </ul>
      </section>

      <section className="container section dph-block faq-section">
        <h2>Frequently asked questions</h2>
        <div className="dph-faq">
          {driverRecruitmentFaqs.map((item) => (
            <details key={item.question} name="drv-faq">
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
            <h2>Your Fleet Plan Needs Qualified People Behind the Wheel.</h2>
            <p>
              Tell GigKaro the vehicle category, operating location and number of
              drivers required.
            </p>
            <p>
              GigKaro is a pincode-level gig and frontline hiring network built
              by EarlyJobs. Employers remain responsible for licensing and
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
            id="driver-recruitment-form"
            sourcePage={SOURCE}
            roleOptions={driverRoleOptions}
            submitLabel="Start Driver Recruitment"
            draft={draft}
            extraFields={[
              "vehicleCategory",
              "licenseRequirement",
              "shiftSchedule",
              "eligibility",
            ]}
            vehicleOptions={driverVehicleOptions}
            licenseOptions={driverLicenseOptions}
          />
        </div>
      </section>

      <div className="dph-sticky-cta">
        <div>
          <strong>Need fleet drivers?</strong>
          <small>Share vehicle category and location</small>
        </div>
        <a
          className="button button-primary"
          href="#final-cta"
          onClick={() =>
            trackEmployerCta(SOURCE, "sticky_driver_cta", "#final-cta")
          }
        >
          Hire Drivers
        </a>
      </div>
    </article>
  );
}
