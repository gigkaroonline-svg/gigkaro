"use client";

import {
  useCallback,
  useEffect,
  useRef,
  useState,
  type FormEvent,
} from "react";
import { Download, Upload } from "lucide-react";
import AsyncSelect from "react-select/async";
import { api, ApiError, getToken, publicApiBase } from "@/lib/api";
import { roleLabel } from "@/lib/roles";

type LeadAssignee = {
  id: string;
  name: string;
  email: string;
  role: string;
};

type IntakeResult = {
  imported: number;
  assignments: Array<LeadAssignee & { count: number }>;
};

const emptyForm = {
  name: "",
  phone: "",
  city: "",
  source: "",
  company: "",
  locality: "",
  assigneeId: "",
};

type AssigneeOption = {
  value: string;
  label: string;
  name: string;
};

function assigneeName(person: LeadAssignee) {
  return person.name || person.email || "Unnamed";
}

function assigneeLabel(person: LeadAssignee) {
  return `${assigneeName(person)} · ${roleLabel(person.role)}`;
}

function toAssigneeOption(person: LeadAssignee): AssigneeOption {
  return {
    value: person.id,
    label: assigneeLabel(person),
    name: assigneeName(person),
  };
}

async function fetchAssigneeOptions(search: string) {
  const query = search.trim();
  const path = query
    ? `/admin/leads/assignees?q=${encodeURIComponent(query)}`
    : "/admin/leads/assignees";
  const data = await api<{ users: LeadAssignee[] }>(path);
  return (data.users || []).map(toAssigneeOption);
}

export function AdminLeads() {
  const [mode, setMode] = useState<"single" | "bulk">("single");
  const [assignees, setAssignees] = useState<LeadAssignee[]>([]);
  const [form, setForm] = useState(emptyForm);
  const [assigneeOption, setAssigneeOption] = useState<AssigneeOption | null>(null);
  const [bulkAssignees, setBulkAssignees] = useState<AssigneeOption[]>([]);
  const [file, setFile] = useState<File | null>(null);
  const fileInputRef = useRef<HTMLInputElement>(null);
  const searchTimer = useRef<number>(0);
  const pendingSearch = useRef<((options: AssigneeOption[]) => void) | null>(null);
  const [selectPortal, setSelectPortal] = useState<HTMLElement | null>(null);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const [result, setResult] = useState<IntakeResult | null>(null);

  useEffect(() => {
    setSelectPortal(document.body);
    return () => {
      window.clearTimeout(searchTimer.current);
      pendingSearch.current?.([]);
    };
  }, []);

  const loadAssigneeOptions = useCallback((input: string) => {
    return new Promise<AssigneeOption[]>((resolve) => {
      window.clearTimeout(searchTimer.current);
      pendingSearch.current?.([]);
      pendingSearch.current = resolve;
      const wait = input.trim() ? 350 : 0;
      searchTimer.current = window.setTimeout(() => {
        pendingSearch.current = null;
        void fetchAssigneeOptions(input)
          .then(resolve)
          .catch(() => resolve([]));
      }, wait);
    });
  }, []);

  useEffect(() => {
    let cancelled = false;
    api<{ users: LeadAssignee[] }>("/admin/leads/assignees")
      .then((data) => {
        if (cancelled) return;
        setAssignees(data.users || []);
        setError("");
      })
      .catch((err) => {
        if (!cancelled) {
          setError(err instanceof ApiError ? err.message : "Could not load team members.");
        }
      })
      .finally(() => {
        if (!cancelled) setLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, []);

  async function downloadTemplate() {
    setError("");
    try {
      const token = getToken();
      const res = await fetch(`${publicApiBase()}/admin/leads/template`, {
        headers: token ? { Authorization: `Bearer ${token}` } : {},
      });
      if (!res.ok) {
        const data = (await res.json().catch(() => ({}))) as { error?: string };
        throw new Error(data.error || "Could not download the template.");
      }
      const blob = await res.blob();
      const url = URL.createObjectURL(blob);
      const link = document.createElement("a");
      link.href = url;
      link.download = "gigkaro-leads-template.csv";
      link.click();
      URL.revokeObjectURL(url);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Could not download the template.");
    }
  }

  async function submitSingle(event: FormEvent) {
    event.preventDefault();
    setError("");
    setResult(null);
    if (!form.name.trim()) {
      setError("Enter a name.");
      return;
    }
    if (!form.phone.trim()) {
      setError("Enter a number.");
      return;
    }
    if (!form.city.trim()) {
      setError("Enter a location.");
      return;
    }
    if (!form.source.trim()) {
      setError("Enter a source.");
      return;
    }
    if (!form.assigneeId) {
      setError("Select a team member.");
      return;
    }
    setSaving(true);
    try {
      const data = await api<IntakeResult>("/admin/leads", {
        method: "POST",
        body: JSON.stringify(form),
      });
      setResult(data);
      setForm({
        ...emptyForm,
        assigneeId: form.assigneeId,
      });
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not add that lead.");
    } finally {
      setSaving(false);
    }
  }

  async function submitBulk(event: FormEvent) {
    event.preventDefault();
    if (!file) {
      setError("Upload a CSV file.");
      return;
    }
    if (!bulkAssignees.length) {
      setError("Choose at least one team member.");
      return;
    }
    setSaving(true);
    setError("");
    setResult(null);
    try {
      const body = new FormData();
      body.set("file", file);
      body.set("assigneeIds", bulkAssignees.map((person) => person.value).join(","));
      const data = await api<IntakeResult>("/admin/leads/bulk", {
        method: "POST",
        body,
      });
      setResult(data);
      setFile(null);
      if (fileInputRef.current) fileInputRef.current.value = "";
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not import those leads.");
    } finally {
      setSaving(false);
    }
  }

  return (
    <section className="panel stack lead-intake">
      <div className="lead-intake-tabs" role="tablist" aria-label="Lead submission">
        <button
          type="button"
          role="tab"
          aria-selected={mode === "single"}
          className={mode === "single" ? "active" : ""}
          onClick={() => {
            setMode("single");
            setError("");
            setResult(null);
          }}
        >
          Single
        </button>
        <button
          type="button"
          role="tab"
          aria-selected={mode === "bulk"}
          className={mode === "bulk" ? "active" : ""}
          onClick={() => {
            setMode("bulk");
            setError("");
            setResult(null);
          }}
        >
          Bulk
        </button>
      </div>

      {error && (
        <p className="field-error" role="alert">
          {error}
        </p>
      )}
      {result && (
        <div className="lead-intake-result" role="status">
          <strong>
            {result.imported} lead{result.imported === 1 ? "" : "s"} added
          </strong>
          <ul>
            {result.assignments.map((person) => (
              <li key={person.id}>
                {person.name || person.email}: {person.count}
              </li>
            ))}
          </ul>
        </div>
      )}

      {mode === "single" ? (
        <form className="lead-intake-form" onSubmit={(event) => void submitSingle(event)}>
          <div className="form-field">
            <label htmlFor="lead-name">Name</label>
            <input
              id="lead-name"
              value={form.name}
              onChange={(e) => setForm((current) => ({ ...current, name: e.target.value }))}
              autoComplete="name"
              required
            />
          </div>
          <div className="form-field">
            <label htmlFor="lead-phone">Number</label>
            <input
              id="lead-phone"
              value={form.phone}
              onChange={(e) => setForm((current) => ({ ...current, phone: e.target.value }))}
              inputMode="tel"
              required
            />
          </div>
          <div className="form-field">
            <label htmlFor="lead-city">Location</label>
            <input
              id="lead-city"
              value={form.city}
              onChange={(e) => setForm((current) => ({ ...current, city: e.target.value }))}
              required
            />
          </div>
          <div className="form-field">
            <label htmlFor="lead-source">Source</label>
            <input
              id="lead-source"
              value={form.source}
              onChange={(e) => setForm((current) => ({ ...current, source: e.target.value }))}
              required
            />
          </div>
          <div className="form-field">
            <label htmlFor="lead-company">Company (optional)</label>
            <input
              id="lead-company"
              value={form.company}
              onChange={(e) => setForm((current) => ({ ...current, company: e.target.value }))}
            />
          </div>
          <div className="form-field">
            <label htmlFor="lead-locality">Locality (optional)</label>
            <input
              id="lead-locality"
              value={form.locality}
              onChange={(e) => setForm((current) => ({ ...current, locality: e.target.value }))}
            />
          </div>
          <div className="form-field lead-intake-span">
            <label htmlFor="lead-assignee">Assign to</label>
            <AsyncSelect<AssigneeOption, false>
              inputId="lead-assignee"
              instanceId="lead-assignee"
              className="staff-select"
              classNamePrefix="staff-select"
              cacheOptions
              defaultOptions
              loadOptions={loadAssigneeOptions}
              value={assigneeOption}
              onChange={(option) => {
                setAssigneeOption(option);
                setForm((current) => ({
                  ...current,
                  assigneeId: option?.value || "",
                }));
              }}
              placeholder={
                loading
                  ? "Loading team members"
                  : assignees.length
                    ? "Search a team member"
                    : "No team members available"
              }
              noOptionsMessage={({ inputValue }) =>
                inputValue.trim()
                  ? "No matching team members"
                  : "No team members available"
              }
              loadingMessage={() => "Searching team members"}
              filterOption={() => true}
              isClearable
              isSearchable
              isDisabled={loading || !assignees.length}
              required
              menuPortalTarget={selectPortal}
              menuPosition="fixed"
              styles={{
                menuPortal: (base) => ({ ...base, zIndex: 120 }),
              }}
            />
          </div>
          <div className="lead-intake-actions">
            <button
              type="submit"
              className="button button-primary"
              disabled={saving || loading || !assignees.length}
            >
              {saving ? "Adding lead" : "Add lead"}
            </button>
          </div>
        </form>
      ) : (
        <form className="lead-intake-form" onSubmit={(event) => void submitBulk(event)}>
          <div className="lead-intake-span lead-intake-bulk-head">
            <p className="muted">
              Upload a CSV with Name, Number, location, Source, Company, Locality. Up to 300 leads.
            </p>
            <button
              type="button"
              className="button button-outline"
              onClick={() => void downloadTemplate()}
            >
              <Download size={16} />
              Download template
            </button>
          </div>
          <div className="form-field lead-intake-span">
            <label htmlFor="lead-csv">CSV file</label>
            <input
              id="lead-csv"
              ref={fileInputRef}
              type="file"
              accept=".csv,text/csv"
              onChange={(e) => setFile(e.target.files?.[0] || null)}
              required
            />
          </div>
          <div className="form-field lead-intake-span">
            <label htmlFor="lead-bulk-assignees">Assign to</label>
            <AsyncSelect<AssigneeOption, true>
              inputId="lead-bulk-assignees"
              instanceId="lead-bulk-assignees"
              className="staff-select lead-assignee-multi"
              classNamePrefix="staff-select"
              isMulti
              closeMenuOnSelect={false}
              hideSelectedOptions
              cacheOptions
              defaultOptions
              loadOptions={loadAssigneeOptions}
              value={bulkAssignees}
              onChange={(options) => setBulkAssignees([...(options || [])])}
              formatOptionLabel={(option, { context }) =>
                context === "value" ? option.name : option.label
              }
              placeholder={
                loading
                  ? "Loading team members"
                  : assignees.length
                    ? "Search team members"
                    : "No team members available"
              }
              noOptionsMessage={({ inputValue }) =>
                inputValue.trim()
                  ? "No matching team members"
                  : bulkAssignees.length
                    ? "All team members selected"
                    : "No team members available"
              }
              loadingMessage={() => "Searching team members"}
              filterOption={() => true}
              isClearable
              isSearchable
              isDisabled={loading || !assignees.length}
              menuPortalTarget={selectPortal}
              menuPosition="fixed"
              styles={{
                menuPortal: (base) => ({ ...base, zIndex: 120 }),
              }}
            />
            {bulkAssignees.length > 0 && (
              <p className="muted">
                {`Leads split evenly across ${bulkAssignees.length} team member${bulkAssignees.length === 1 ? "" : "s"}.`}
              </p>
            )}
          </div>
          <div className="lead-intake-actions">
            <button
              type="submit"
              className="button button-primary"
              disabled={saving || loading || !assignees.length}
            >
              <Upload size={16} />
              {saving ? "Uploading" : "Upload leads"}
            </button>
          </div>
        </form>
      )}
    </section>
  );
}
