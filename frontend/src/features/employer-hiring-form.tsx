"use client";

import { useEffect, useId, useRef, useState, type FormEvent } from "react";
import { ArrowRight, CheckCircle2 } from "lucide-react";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogTitle,
} from "@/components/ui/dialog";
import { api, ApiError } from "@/lib/api";
import { trackEvent } from "@/lib/first-party-analytics";

export type EmployerRequirementDraft = {
  city?: string;
  areaPincode?: string;
  role?: string;
  headcount?: string;
  shiftSchedule?: string;
  joiningDate?: string;
  eligibility?: string;
  vehicleCategory?: string;
  licenseRequirement?: string;
  additionalRequirements?: string;
};

type ExtraField =
  | "shiftSchedule"
  | "eligibility"
  | "vehicleCategory"
  | "licenseRequirement";

type Props = {
  id?: string;
  sourcePage: string;
  roleOptions: readonly string[];
  submitLabel: string;
  draft?: EmployerRequirementDraft | null;
  extraFields?: ExtraField[];
  vehicleOptions?: readonly string[];
  licenseOptions?: readonly string[];
  className?: string;
};

function isQualifiedEnquiry(payload: {
  companyName: string;
  city: string;
  roleCategory: string;
  hiringVolume: string;
  contact: string;
}) {
  const volume = Number(payload.hiringVolume);
  return (
    payload.companyName.length >= 2 &&
    payload.city.length >= 2 &&
    payload.roleCategory.length > 0 &&
    Number.isFinite(volume) &&
    volume > 0 &&
    payload.contact.length >= 7
  );
}

export function trackEmployerCta(
  sourcePage: string,
  cta: string,
  destination?: string,
) {
  trackEvent("employer_cta_click", {
    source_landing_page: sourcePage,
    cta,
    destination: destination || "",
  });
}

export function EmployerHiringForm({
  id = "employer-hiring-form",
  sourcePage,
  roleOptions,
  submitLabel,
  draft,
  extraFields = [],
  vehicleOptions = [],
  licenseOptions = [],
  className = "",
}: Props) {
  const formId = useId();
  const startedRef = useRef(false);
  const [sending, setSending] = useState(false);
  const [error, setError] = useState("");
  const [sent, setSent] = useState(false);
  const [city, setCity] = useState(draft?.city || "");
  const [areaPincode, setAreaPincode] = useState(draft?.areaPincode || "");
  const [roleCategory, setRoleCategory] = useState(draft?.role || "");
  const [hiringVolume, setHiringVolume] = useState(draft?.headcount || "");
  const [shiftSchedule, setShiftSchedule] = useState(draft?.shiftSchedule || "");
  const [joiningDate, setJoiningDate] = useState(draft?.joiningDate || "");
  const [eligibility, setEligibility] = useState(draft?.eligibility || "");
  const [vehicleCategory, setVehicleCategory] = useState(
    draft?.vehicleCategory || "",
  );
  const [licenseRequirement, setLicenseRequirement] = useState(
    draft?.licenseRequirement || "",
  );
  const [additionalRequirements, setAdditionalRequirements] = useState(
    draft?.additionalRequirements || "",
  );

  useEffect(() => {
    if (!draft) return;
    if (draft.city) setCity(draft.city);
    if (draft.areaPincode) setAreaPincode(draft.areaPincode);
    if (draft.role) setRoleCategory(draft.role);
    if (draft.headcount) setHiringVolume(draft.headcount);
    if (draft.shiftSchedule) setShiftSchedule(draft.shiftSchedule);
    if (draft.joiningDate) setJoiningDate(draft.joiningDate);
    if (draft.eligibility) setEligibility(draft.eligibility);
    if (draft.vehicleCategory) setVehicleCategory(draft.vehicleCategory);
    if (draft.licenseRequirement) setLicenseRequirement(draft.licenseRequirement);
    if (draft.additionalRequirements) {
      setAdditionalRequirements(draft.additionalRequirements);
    }
  }, [draft]);

  function markFormStart(field?: string) {
    if (startedRef.current) return;
    startedRef.current = true;
    trackEvent("employer_form_start", {
      source_landing_page: sourcePage,
      field: field || "unknown",
    });
  }

  async function onSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = event.currentTarget;
    const data = new FormData(form);
    const companyName = String(data.get("companyName") || "").trim();
    const contactName = String(data.get("contactName") || "").trim();
    const email = String(data.get("email") || "").trim();
    const phoneDigits = String(data.get("phone") || "")
      .replace(/\D/g, "")
      .slice(0, 10);
    const phone = phoneDigits ? `+91${phoneDigits}` : "";
    const notesFromForm = String(
      data.get("additionalRequirements") || "",
    ).trim();
    const contact = email || phone;

    if (!email && !phoneDigits) {
      setError("Add a business email or phone number so we can reach you.");
      return;
    }

    if (phoneDigits && phoneDigits.length !== 10) {
      setError("Enter a valid 10-digit mobile number.");
      return;
    }

    const notes = [
      notesFromForm || "Employer hiring enquiry.",
      shiftSchedule ? `Shift schedule: ${shiftSchedule}` : null,
      vehicleCategory ? `Vehicle category: ${vehicleCategory}` : null,
      licenseRequirement ? `License requirement: ${licenseRequirement}` : null,
      eligibility ? `Eligibility: ${eligibility}` : null,
    ]
      .filter(Boolean)
      .join("\n");

    const qualified = isQualifiedEnquiry({
      companyName,
      city,
      roleCategory,
      hiringVolume,
      contact,
    });

    setSending(true);
    setError("");
    try {
      await api("/contact", {
        method: "POST",
        auth: false,
        body: JSON.stringify({
          name: contactName,
          email: email || undefined,
          phone: phone || undefined,
          message: notes,
          enquiryType: "employer_hiring",
          companyName,
          city,
          pincode: areaPincode,
          roleCategory,
          hiringVolume,
          joiningDate,
          sourcePage,
        }),
      });

      trackEvent("employer_form_submit", {
        source_landing_page: sourcePage,
        workforce_category: roleCategory,
        hiring_location: city,
        pincode: areaPincode,
        hiring_volume: hiringVolume,
        qualified_employer_enquiry: qualified,
      });

      setSent(true);
      form.reset();
      setCity(draft?.city || "");
      setAreaPincode(draft?.areaPincode || "");
      setRoleCategory(draft?.role || "");
      setHiringVolume(draft?.headcount || "");
      setShiftSchedule(draft?.shiftSchedule || "");
      setJoiningDate(draft?.joiningDate || "");
      setEligibility(draft?.eligibility || "");
      setVehicleCategory(draft?.vehicleCategory || "");
      setLicenseRequirement(draft?.licenseRequirement || "");
      setAdditionalRequirements(draft?.additionalRequirements || "");
      startedRef.current = false;
    } catch (err) {
      setError(
        err instanceof ApiError
          ? err.message
          : "Could not send your hiring requirement. Try again.",
      );
    } finally {
      setSending(false);
    }
  }

  const showShift = extraFields.includes("shiftSchedule");
  const showEligibility = extraFields.includes("eligibility");
  const showVehicle = extraFields.includes("vehicleCategory");
  const showLicense = extraFields.includes("licenseRequirement");

  return (
    <>
      <form
        id={id}
        className={`dph-form panel stack${className ? ` ${className}` : ""}`}
        onSubmit={onSubmit}
        onFocusCapture={() => markFormStart("focus")}
      >
        <div className="dph-form-grid">
          <div className="form-field">
            <label htmlFor={`${formId}-company`}>Company name</label>
            <input
              id={`${formId}-company`}
              name="companyName"
              required
              minLength={2}
              maxLength={120}
              autoComplete="organization"
              placeholder="Your company"
            />
          </div>
          <div className="form-field">
            <label htmlFor={`${formId}-contact`}>Contact name</label>
            <input
              id={`${formId}-contact`}
              name="contactName"
              required
              minLength={2}
              maxLength={80}
              autoComplete="name"
              placeholder="Hiring contact"
            />
          </div>
          <div className="form-field">
            <label htmlFor={`${formId}-email`}>Business email</label>
            <input
              id={`${formId}-email`}
              name="email"
              type="email"
              maxLength={120}
              autoComplete="email"
              placeholder="you@company.com"
            />
          </div>
          <div className="form-field">
            <label htmlFor={`${formId}-phone`}>Phone</label>
            <div className="phone-field">
              <span>+91</span>
              <input
                id={`${formId}-phone`}
                name="phone"
                type="tel"
                inputMode="numeric"
                pattern="[0-9]{10}"
                maxLength={10}
                autoComplete="tel-national"
                placeholder="10-digit mobile"
                onInput={(e) => {
                  e.currentTarget.value = e.currentTarget.value
                    .replace(/\D/g, "")
                    .slice(0, 10);
                }}
              />
            </div>
          </div>
          <div className="form-field">
            <label htmlFor={`${formId}-city`}>City</label>
            <input
              id={`${formId}-city`}
              name="city"
              required
              minLength={2}
              maxLength={80}
              value={city}
              onChange={(e) => {
                markFormStart("city");
                setCity(e.target.value);
              }}
              placeholder="Hiring city"
            />
          </div>
          <div className="form-field">
            <label htmlFor={`${formId}-pincode`}>Pincode / area</label>
            <input
              id={`${formId}-pincode`}
              name="pincode"
              required
              minLength={2}
              maxLength={80}
              value={areaPincode}
              onChange={(e) => {
                markFormStart("pincode");
                setAreaPincode(e.target.value);
              }}
              placeholder="Store area or pincode"
            />
          </div>
          <div className="form-field">
            <label htmlFor={`${formId}-role`}>Role category</label>
            <select
              id={`${formId}-role`}
              name="roleCategory"
              required
              value={roleCategory}
              onChange={(e) => {
                markFormStart("role");
                setRoleCategory(e.target.value);
                trackEvent("workforce_category_selected", {
                  source_landing_page: sourcePage,
                  workforce_category: e.target.value,
                });
              }}
            >
              <option value="">Select a role</option>
              {roleOptions.map((role) => (
                <option key={role} value={role}>
                  {role}
                </option>
              ))}
            </select>
          </div>
          <div className="form-field">
            <label htmlFor={`${formId}-volume`}>Hiring volume</label>
            <input
              id={`${formId}-volume`}
              name="hiringVolume"
              type="number"
              inputMode="numeric"
              min={1}
              max={10000}
              required
              value={hiringVolume}
              onChange={(e) => {
                markFormStart("volume");
                setHiringVolume(e.target.value);
              }}
              placeholder="Number of openings"
            />
          </div>
          {showVehicle ? (
            <div className="form-field">
              <label htmlFor={`${formId}-vehicle`}>Vehicle category</label>
              <select
                id={`${formId}-vehicle`}
                name="vehicleCategory"
                value={vehicleCategory}
                onChange={(e) => {
                  markFormStart("vehicle");
                  setVehicleCategory(e.target.value);
                }}
              >
                <option value="">Select vehicle category</option>
                {vehicleOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
          ) : null}
          {showLicense ? (
            <div className="form-field">
              <label htmlFor={`${formId}-license`}>License requirement</label>
              <select
                id={`${formId}-license`}
                name="licenseRequirement"
                value={licenseRequirement}
                onChange={(e) => {
                  markFormStart("license");
                  setLicenseRequirement(e.target.value);
                }}
              >
                <option value="">Select license</option>
                {licenseOptions.map((option) => (
                  <option key={option} value={option}>
                    {option}
                  </option>
                ))}
              </select>
            </div>
          ) : null}
          {showShift ? (
            <div className="form-field form-field-full">
              <label htmlFor={`${formId}-shift`}>Shift schedule</label>
              <input
                id={`${formId}-shift`}
                name="shiftSchedule"
                maxLength={120}
                value={shiftSchedule}
                onChange={(e) => {
                  markFormStart("shift");
                  setShiftSchedule(e.target.value);
                }}
                placeholder="e.g. Morning / evening / night shifts"
              />
            </div>
          ) : null}
          <div className="form-field form-field-full">
            <label htmlFor={`${formId}-joining`}>Expected joining date</label>
            <input
              id={`${formId}-joining`}
              name="joiningDate"
              type="date"
              value={joiningDate}
              onChange={(e) => {
                markFormStart("joining");
                setJoiningDate(e.target.value);
              }}
            />
          </div>
          {showEligibility ? (
            <div className="form-field form-field-full">
              <label htmlFor={`${formId}-eligibility`}>
                Relevant eligibility requirements
              </label>
              <textarea
                id={`${formId}-eligibility`}
                name="eligibility"
                maxLength={2000}
                value={eligibility}
                onChange={(e) => {
                  markFormStart("eligibility");
                  setEligibility(e.target.value);
                }}
                placeholder="Age range, documents, experience, language, or other conditions"
              />
            </div>
          ) : null}
          <div className="form-field form-field-full">
            <label htmlFor={`${formId}-notes`}>Additional requirements</label>
            <textarea
              id={`${formId}-notes`}
              name="additionalRequirements"
              maxLength={4000}
              value={additionalRequirements}
              onChange={(e) => {
                markFormStart("notes");
                setAdditionalRequirements(e.target.value);
              }}
              placeholder="Operating hours, store address, role mix, or other hiring notes"
            />
          </div>
        </div>
        <p className="dph-form-note">
          Share a business email or phone. GigKaro will use these details only to
          discuss your hiring requirement.
        </p>
        <button className="button button-primary" type="submit" disabled={sending}>
          {sending ? "Sending…" : submitLabel}
          <ArrowRight size={16} aria-hidden />
        </button>
        {error ? (
          <p className="field-error" role="alert">
            {error}
          </p>
        ) : null}
      </form>

      <Dialog open={sent} onOpenChange={(open) => !open && setSent(false)}>
        <DialogContent className="contact-sent-dialog" showCloseButton={false}>
          <CheckCircle2 size={36} aria-hidden />
          <DialogTitle>Requirement received</DialogTitle>
          <DialogDescription>
            Thanks for sharing your hiring requirement. Our team will review the
            details and follow up.
          </DialogDescription>
          <button
            type="button"
            className="button button-primary"
            onClick={() => setSent(false)}
          >
            Done
          </button>
        </DialogContent>
      </Dialog>
    </>
  );
}
