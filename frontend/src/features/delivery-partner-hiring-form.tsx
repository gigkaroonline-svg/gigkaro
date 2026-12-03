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

export const DELIVERY_ROLE_OPTIONS = [
  "Bike Delivery Partners",
  "Last-Mile Delivery Executives",
  "Hyperlocal Delivery Personnel",
  "Grocery Delivery Associates",
  "Parcel Delivery Personnel",
  "Fleet Support Associates",
] as const;

export type RequirementDraft = {
  city: string;
  areaPincode: string;
  role: string;
  headcount: string;
};

const SOURCE_PAGE = "/delivery-partner-hiring";

type Props = {
  id?: string;
  draft?: RequirementDraft | null;
  compact?: boolean;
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

export function DeliveryPartnerHiringForm({
  id = "delivery-hiring-form",
  draft,
  compact = false,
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

  useEffect(() => {
    if (!draft) return;
    if (draft.city) setCity(draft.city);
    if (draft.areaPincode) setAreaPincode(draft.areaPincode);
    if (draft.role) setRoleCategory(draft.role);
    if (draft.headcount) setHiringVolume(draft.headcount);
  }, [draft]);

  function markFormStart(field?: string) {
    if (startedRef.current) return;
    startedRef.current = true;
    trackEvent("employer_form_start", {
      source_landing_page: SOURCE_PAGE,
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
    const joiningDate = String(data.get("joiningDate") || "").trim();
    const additionalRequirements = String(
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
          message: additionalRequirements || "Delivery workforce hiring enquiry.",
          enquiryType: "employer_hiring",
          companyName,
          city,
          pincode: areaPincode,
          roleCategory,
          hiringVolume,
          joiningDate,
          sourcePage: SOURCE_PAGE,
        }),
      });

      trackEvent("employer_form_submit", {
        source_landing_page: SOURCE_PAGE,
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

  return (
    <>
      <form
        id={id}
        className={`dph-form panel stack${compact ? " dph-form-compact" : ""}`}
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
              placeholder="Pincode or area"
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
                  source_landing_page: SOURCE_PAGE,
                  workforce_category: e.target.value,
                });
              }}
            >
              <option value="">Select a delivery role</option>
              {DELIVERY_ROLE_OPTIONS.map((role) => (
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
          <div className="form-field form-field-full">
            <label htmlFor={`${formId}-joining`}>Expected joining date</label>
            <input
              id={`${formId}-joining`}
              name="joiningDate"
              type="date"
            />
          </div>
          <div className="form-field form-field-full">
            <label htmlFor={`${formId}-notes`}>Additional requirements</label>
            <textarea
              id={`${formId}-notes`}
              name="additionalRequirements"
              minLength={0}
              maxLength={4000}
              placeholder="Vehicle type, licences, shift timing, hub address, or other role conditions"
            />
          </div>
        </div>
        <p className="dph-form-note">
          Share a business email or phone. GigKaro will use these details only to
          discuss your hiring requirement.
        </p>
        <button className="button button-primary" type="submit" disabled={sending}>
          {sending ? "Sending…" : "Start Delivery Workforce Hiring"}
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
            Thanks for sharing your delivery hiring requirement. Our team will
            review the details and follow up.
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

export function trackDeliveryCta(cta: string, destination?: string) {
  trackEvent("employer_cta_click", {
    source_landing_page: SOURCE_PAGE,
    cta,
    destination: destination || "",
  });
}
