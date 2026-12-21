"use client";

import {
  useEffect,
  useId,
  useRef,
  useState,
  type FormEvent,
} from "react";
import { CheckCircle2, ChevronDown, Search } from "lucide-react";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogTitle,
} from "@/components/ui/dialog";

const STORAGE_KEY = "gigkaro:blog-lead-popup";
const SCROLL_THRESHOLD = 0.3;
const COUNTRIES_URL =
  "https://portal-bd-prod.earlyjobs.ai/api/global/countries";
const INDIA_DEFAULT: CountryOption = {
  name: "India",
  alpha2Code: "IN",
  callingCode: "91",
  phoneCode: "+91",
  flag: "🇮🇳",
};

const INTENTS = [
  { value: "job", label: "Looking for a job" },
  { value: "hiring", label: "Looking for hiring" },
  { value: "others", label: "Others" },
] as const;

type IntentValue = (typeof INTENTS)[number]["value"];

type CountryOption = {
  name: string;
  alpha2Code: string;
  callingCode: string;
  phoneCode: string;
  flag: string;
};

function alreadyHandled() {
  try {
    const value = window.sessionStorage.getItem(STORAGE_KEY);
    return value === "dismissed" || value === "submitted";
  } catch {
    return false;
  }
}

function markHandled(state: "dismissed" | "submitted") {
  try {
    window.sessionStorage.setItem(STORAGE_KEY, state);
  } catch {
    // ignore storage failures
  }
}

function scrollProgress() {
  const el = document.documentElement;
  const max = el.scrollHeight - el.clientHeight;
  if (max <= 0) return 1;
  return el.scrollTop / max;
}

function countryLabel(country: CountryOption) {
  return `${country.flag} ${country.alpha2Code} ${country.phoneCode}`;
}

type EarlyJobsCountry = {
  name?: string;
  alpha2Code?: string;
  callingCodes?: string[];
  flag?: string;
};

function toCountryOption(country: EarlyJobsCountry): CountryOption | null {
  const callingCode = String(country.callingCodes?.[0] || "").replace(/\D/g, "");
  const alpha2Code = String(country.alpha2Code || "").trim().toUpperCase();
  const name = String(country.name || "").trim();
  if (!callingCode || !alpha2Code || !name) return null;
  return {
    name,
    alpha2Code,
    callingCode,
    phoneCode: `+${callingCode}`,
    flag: String(country.flag || "").trim() || alpha2Code,
  };
}

async function fetchCountries(search: string, limit = 10) {
  const params = new URLSearchParams({ limit: String(limit) });
  if (search.trim()) params.set("search", search.trim());
  const res = await fetch(`${COUNTRIES_URL}?${params.toString()}`, {
    headers: { accept: "application/json" },
  });
  if (!res.ok) throw new Error("Could not load countries.");
  const payload = (await res.json()) as {
    status?: boolean;
    data?: EarlyJobsCountry[];
  };
  if (!Array.isArray(payload.data)) return [];
  return payload.data
    .map(toCountryOption)
    .filter((country): country is CountryOption => Boolean(country));
}

function DialCodePicker({
  value,
  onChange,
}: {
  value: CountryOption;
  onChange: (country: CountryOption) => void;
}) {
  const rootRef = useRef<HTMLDivElement>(null);
  const inputRef = useRef<HTMLInputElement>(null);
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState("");
  const [options, setOptions] = useState<CountryOption[]>([INDIA_DEFAULT]);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    if (!open) return;
    const onDoc = (event: MouseEvent) => {
      if (!rootRef.current?.contains(event.target as Node)) setOpen(false);
    };
    document.addEventListener("mousedown", onDoc);
    return () => document.removeEventListener("mousedown", onDoc);
  }, [open]);

  useEffect(() => {
    if (!open) return;
    let cancelled = false;
    const handle = window.setTimeout(() => {
      setLoading(true);
      fetchCountries(query, 10)
        .then((countries) => {
          if (cancelled) return;
          const next = countries.length
            ? countries
            : query.trim()
              ? []
              : [INDIA_DEFAULT];
          if (
            !query.trim() &&
            !next.some((item) => item.phoneCode === INDIA_DEFAULT.phoneCode)
          ) {
            next.unshift(INDIA_DEFAULT);
          }
          setOptions(next);
        })
        .catch(() => {
          if (!cancelled) setOptions(query.trim() ? [] : [INDIA_DEFAULT]);
        })
        .finally(() => {
          if (!cancelled) setLoading(false);
        });
    }, 220);

    return () => {
      cancelled = true;
      window.clearTimeout(handle);
    };
  }, [open, query]);

  useEffect(() => {
    if (!open) return;
    const id = window.requestAnimationFrame(() => {
      inputRef.current?.focus({ preventScroll: true });
    });
    return () => window.cancelAnimationFrame(id);
  }, [open]);

  return (
    <div
      className={`blog-lead-dial${open ? " is-open" : ""}`}
      ref={rootRef}
    >
      <button
        type="button"
        className="blog-lead-dial-trigger"
        aria-label="Country dial code"
        aria-expanded={open}
        aria-haspopup="listbox"
        onClick={() => {
          setOpen((prev) => !prev);
          setQuery("");
        }}
      >
        <span>
          {value.flag} {value.phoneCode}
        </span>
        <ChevronDown size={14} aria-hidden />
      </button>
      {open ? (
        <div
          className="blog-lead-dial-menu"
          role="listbox"
          onPointerDown={(event) => event.stopPropagation()}
          onMouseDown={(event) => event.stopPropagation()}
        >
          <div className="blog-lead-dial-search">
            <Search size={14} aria-hidden />
            <input
              ref={inputRef}
              type="text"
              value={query}
              autoComplete="off"
              autoCorrect="off"
              spellCheck={false}
              placeholder="Search country"
              aria-label="Search country"
              onChange={(event) => setQuery(event.target.value)}
              onPointerDown={(event) => event.stopPropagation()}
              onMouseDown={(event) => {
                event.stopPropagation();
                event.currentTarget.focus();
              }}
              onKeyDown={(event) => {
                event.stopPropagation();
                if (event.key === "Escape") {
                  event.preventDefault();
                  setOpen(false);
                }
              }}
            />
          </div>
          <ul className="blog-lead-dial-list">
            {loading && options.length === 0 ? (
              <li className="blog-lead-dial-empty">Loading…</li>
            ) : null}
            {!loading && options.length === 0 ? (
              <li className="blog-lead-dial-empty">No matches</li>
            ) : null}
            {options.map((country) => {
              const selected =
                country.phoneCode === value.phoneCode &&
                country.alpha2Code === value.alpha2Code;
              return (
                <li key={`${country.alpha2Code}-${country.phoneCode}`}>
                  <button
                    type="button"
                    role="option"
                    aria-selected={selected}
                    className={
                      selected
                        ? "blog-lead-dial-option selected"
                        : "blog-lead-dial-option"
                    }
                    onClick={() => {
                      onChange(country);
                      setOpen(false);
                      setQuery("");
                    }}
                  >
                    <span>{countryLabel(country)}</span>
                    <span className="blog-lead-dial-name">{country.name}</span>
                  </button>
                </li>
              );
            })}
          </ul>
        </div>
      ) : null}
    </div>
  );
}

export function BlogLeadPopup({ slug }: { slug: string }) {
  const formId = useId();
  const [open, setOpen] = useState(false);
  const [intent, setIntent] = useState<IntentValue | "">("");
  const [country, setCountry] = useState<CountryOption>(INDIA_DEFAULT);
  const [sending, setSending] = useState(false);
  const [error, setError] = useState("");
  const [sentName, setSentName] = useState<string | null>(null);

  const phoneCode = country.phoneCode;
  const isIndia = phoneCode === "+91";

  useEffect(() => {
    if (!slug || alreadyHandled()) return;

    let triggered = false;
    const onScroll = () => {
      if (triggered || alreadyHandled()) return;
      if (scrollProgress() < SCROLL_THRESHOLD) return;
      triggered = true;
      setOpen(true);
      window.removeEventListener("scroll", onScroll);
    };

    window.addEventListener("scroll", onScroll, { passive: true });
    onScroll();
    return () => window.removeEventListener("scroll", onScroll);
  }, [slug]);

  function closeWithoutSubmit() {
    markHandled("dismissed");
    setOpen(false);
    setError("");
  }

  async function onSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!intent) {
      setError("Choose what you are looking for.");
      return;
    }

    const form = event.currentTarget;
    const data = new FormData(form);
    const name = String(data.get("name") || "").trim();
    const phone = String(data.get("phone") || "")
      .replace(/\D/g, "")
      .slice(0, 15);
    const email = String(data.get("email") || "").trim();

    setSending(true);
    setError("");

    try {
      const res = await fetch("/api/blog-leads/", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          name,
          phoneCode,
          phone,
          email,
          slug,
          intent,
        }),
      });

      if (!res.ok) {
        let message = "Could not submit. Try again.";
        try {
          const payload = (await res.json()) as { error?: string };
          if (payload.error) message = payload.error;
        } catch {
          // keep default message
        }
        throw new Error(message);
      }

      markHandled("submitted");
      setSentName(name);
      form.reset();
      setIntent("");
      setCountry(INDIA_DEFAULT);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Could not submit. Try again.");
    } finally {
      setSending(false);
    }
  }

  return (
    <Dialog
      open={open}
      onOpenChange={(next) => {
        if (!next) {
          if (sentName) {
            setOpen(false);
            setSentName(null);
            return;
          }
          closeWithoutSubmit();
        }
      }}
    >
      <DialogContent className="blog-lead-dialog" showCloseButton={!sentName}>
        {sentName ? (
          <div className="blog-lead-success">
            <CheckCircle2 size={36} aria-hidden />
            <DialogTitle>Thanks{sentName ? `, ${sentName}` : ""}</DialogTitle>
            <DialogDescription>
              We received your details and will get back to you soon.
            </DialogDescription>
            <button
              type="button"
              className="button button-primary"
              onClick={() => {
                setOpen(false);
                setSentName(null);
              }}
            >
              Done
            </button>
          </div>
        ) : (
          <>
            <DialogTitle>How can we help?</DialogTitle>
            <DialogDescription>
              Tell us what you are looking for and leave your details.
            </DialogDescription>
            <form className="blog-lead-form" onSubmit={onSubmit}>
              <fieldset className="question-field">
                <legend>I am</legend>
                <div
                  className="blog-lead-intent-row"
                  role="group"
                  aria-label="Intent"
                >
                  {INTENTS.map((option) => {
                    const selected = intent === option.value;
                    return (
                      <button
                        key={option.value}
                        type="button"
                        className={`blog-lead-intent${selected ? " selected" : ""}`}
                        aria-pressed={selected}
                        onClick={() => setIntent(option.value)}
                      >
                        {option.label}
                      </button>
                    );
                  })}
                </div>
              </fieldset>

              <div className="form-field">
                <label htmlFor={`${formId}-name`}>Name</label>
                <input
                  id={`${formId}-name`}
                  name="name"
                  required
                  minLength={2}
                  autoComplete="name"
                  placeholder="Your name"
                />
              </div>

              <div className="form-field">
                <label htmlFor={`${formId}-phone`}>Mobile</label>
                <div className="phone-field">
                  <DialCodePicker value={country} onChange={setCountry} />
                  <input
                    id={`${formId}-phone`}
                    name="phone"
                    type="tel"
                    inputMode="numeric"
                    required
                    autoComplete="tel-national"
                    placeholder={isIndia ? "10-digit mobile" : "Mobile number"}
                    minLength={isIndia ? 10 : 7}
                    maxLength={isIndia ? 10 : 15}
                    onInput={(e) => {
                      const max = isIndia ? 10 : 15;
                      e.currentTarget.value = e.currentTarget.value
                        .replace(/\D/g, "")
                        .slice(0, max);
                    }}
                  />
                </div>
              </div>

              <div className="form-field">
                <label htmlFor={`${formId}-email`}>Email</label>
                <input
                  id={`${formId}-email`}
                  name="email"
                  type="email"
                  required
                  autoComplete="email"
                  placeholder="you@example.com"
                />
              </div>

              {error ? (
                <p className="field-error" role="alert">
                  {error}
                </p>
              ) : null}

              <button
                type="submit"
                className="button button-primary"
                disabled={sending}
              >
                {sending ? "Submitting…" : "Submit"}
              </button>
            </form>
          </>
        )}
      </DialogContent>
    </Dialog>
  );
}
