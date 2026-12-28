"use client";

import Link from "next/link";
import {
  useEffect,
  useRef,
  useState,
  type Dispatch,
  type FormEvent,
  type SetStateAction,
} from "react";
import {
  LayoutDashboard,
  BriefcaseBusiness,
  CalendarClock,
  Users,
  UsersRound,
  FileCheck2,
  Building2,
  MapPin,
  Layers,
  Newspaper,
  FileSpreadsheet,
  Inbox,
  Table2,
  ListChecks,
  ShieldCheck,
  LogOut,
  CheckCircle2,
  ChevronDown,
  Eye,
  EyeOff,
  Activity,
  BarChart3,
  KeyRound,
  Pencil,
  RefreshCw,
  Trash2,
  Upload,
  Calendar,
  Search,
} from "lucide-react";
import type { ReactNode } from "react";
import { LogoCropDialog } from "@/components/logo-crop-dialog";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogTitle,
} from "@/components/ui/dialog";
import Select from "react-select";
import { SearchableSelect } from "@/components/searchable-select";
import { useAuth } from "@/hooks/use-auth";
import { useDemoStore } from "@/hooks/use-demo-store";
import { api, ApiError, apiAssetUrl } from "@/lib/api";
import type { Job } from "@/types";
import { applicationStatuses } from "@/lib/services/candidates";
import {
  DashboardStatCard,
  Badge,
  EmptyState,
  SectionHeading,
} from "@/components/primitives";
import { jobHref } from "@/lib/services/demo-jobs";
import { isManagerRole, isStaffRole, roleLabel } from "@/lib/roles";
import { AdminBlogs } from "@/features/admin-blogs";
import { AdminLeads } from "@/features/admin-leads";

const adminNav = [
  ["overview", "Dashboard", LayoutDashboard],
  ["my-team", "My team", UsersRound],
  ["leads", "Leads", Upload],
  ["traffic", "Traffic", BarChart3],
  ["jobs", "Jobs", BriefcaseBusiness],
  ["scheduler", "Scheduler", CalendarClock],
  ["applications", "Applications", FileCheck2],
  ["all-applications", "All applications", Inbox],
  ["vahan-sheets", "Vahan sheets", FileSpreadsheet],
  ["sheets", "Sheets", Table2],
  ["client-api", "Client API", KeyRound],
  ["check-companies", "Check companies", ListChecks],
  ["candidates", "Candidates", Users],
  ["companies", "Companies", Building2],
  ["categories", "Categories", Layers],
  ["blogs", "Blog", Newspaper],
  ["users", "Users", ShieldCheck],
] as const;

const jobStatuses = [
  "Pending approval",
  "Active",
  "Paused",
  "Rejected",
  "Expired",
] as const;

type Summary = {
  jobsByStatus: Record<string, number>;
  applicationsByStatus: Record<string, number>;
  usersByRole: Record<string, number>;
  pendingJobs: number;
  activeJobs: number;
  totalApplications: number;
  activePincodes: number;
  funnel: Record<string, number>;
  cities: { city: string; count: number }[];
};

type TrafficSummary = {
  rangeDays: number;
  from: string;
  to: string;
  pageviews: number;
  visitors: number;
  sessions: number;
  events: number;
  topPages: { path: string; count: number }[];
  topSources: { source: string; medium: string; count: number }[];
  topEvents: { name: string; count: number }[];
};

function isoDay(date = new Date()) {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, "0");
  const d = String(date.getDate()).padStart(2, "0");
  return `${y}-${m}-${d}`;
}

function daysAgoIso(days: number) {
  const d = new Date();
  d.setDate(d.getDate() - days);
  return isoDay(d);
}

type ApplicationAttribution = {
  source?: string;
  medium?: string;
  campaign?: string;
  referrer?: string;
  utmSource?: string;
  utmMedium?: string;
  utmCampaign?: string;
  utmContent?: string;
  utmTerm?: string;
};

type AdminApplication = {
  id: string;
  source?: "gigkaro" | "sheet";
  sheetName?: string;
  recruiterName?: string;
  name: string;
  mobile: string;
  gender?: string;
  pincode: string;
  location?: string;
  bike?: string;
  licence?: string;
  pan?: string;
  status: string;
  createdAt: string;
  joining?: string;
  attribution?: ApplicationAttribution | null;
  job?: Job | null;
  candidate?: {
    id: string;
    name: string;
    mobile: string;
    email?: string;
  } | null;
  assignedTo?: { id: string; name: string; email: string } | null;
  partnerCheck?: {
    status: string;
    clientName: string;
    detail: string;
  } | null;
  partnerChecks?: {
    company: string;
    priority: number;
    status: string;
    submitStatus?: string;
    detail: string;
  }[];
};

function attributionLabel(attr?: ApplicationAttribution | null) {
  if (!attr) return "";
  const source = (attr.utmSource || attr.source || "").trim();
  const medium = (attr.utmMedium || attr.medium || "").trim();
  const campaign = (attr.utmCampaign || attr.campaign || "").trim();
  if (!source && !medium && !campaign) return "";
  if (source && medium && campaign) return `${source} / ${medium} · ${campaign}`;
  if (source && medium) return `${source} / ${medium}`;
  if (source) return source;
  if (medium) return medium;
  return campaign;
}

function attributionTitle(attr?: ApplicationAttribution | null) {
  if (!attr) return "";
  const parts = [
    attr.utmSource || attr.source
      ? `utm_source=${attr.utmSource || attr.source}`
      : "",
    attr.utmMedium || attr.medium
      ? `utm_medium=${attr.utmMedium || attr.medium}`
      : "",
    attr.utmCampaign || attr.campaign
      ? `utm_campaign=${attr.utmCampaign || attr.campaign}`
      : "",
    attr.utmContent ? `utm_content=${attr.utmContent}` : "",
    attr.utmTerm ? `utm_term=${attr.utmTerm}` : "",
    attr.referrer ? `referrer=${attr.referrer}` : "",
  ].filter(Boolean);
  return parts.join(" · ");
}

type ManagerHistoryEntry = {
  managerId: string | null;
  name: string;
  email: string;
  startedAt: string;
  endedAt: string | null;
};

type StaffAccount = {
  id: string;
  role: string;
  name: string;
  email: string;
  companyKeys?: string[];
  managerId?: string | null;
  managerName?: string | null;
  managerHistory?: ManagerHistoryEntry[];
};

const recruiterStatusOptions = ["Applied", "Contacted", "Interview"] as const;

const staffRoleOptions = [
  { value: "recruiter", label: "Recruiter" },
  { value: "hiring_manager", label: "Hiring manager" },
  { value: "partner", label: "Partner" },
] as const;

function navForRole(role?: string | null) {
  if (role === "recruiter") {
    return adminNav.filter(([key]) => key === "all-applications");
  }
  if (isManagerRole(role)) {
    return adminNav.filter(
      ([key]) => key === "my-team" || key === "leads" || key === "all-applications",
    );
  }
  return adminNav;
}

function AdminShell({
  view,
  children,
}: {
  view: string;
  children: ReactNode;
}) {
  const { logout, user } = useAuth();
  const nav = navForRole(user?.role);
  return (
    <div className="dashboard-background">
      <div
        className="container dashboard-layout dashboard-layout-wide"
      >
        <aside className="dashboard-sidebar">
          <div className="workspace-brand">
            <span className="company-avatar slate">
              <ShieldCheck />
            </span>
            <div>
              <strong>
                {user?.role === "admin" ? "GigKaro Admin" : roleLabel(user?.role)}
              </strong>
              <small>{user?.name || user?.email || "Platform workspace"}</small>
            </div>
          </div>
          <nav>
            {nav.map(([key, label, Icon]) => (
              <Link
                key={key}
                className={key === view ? "active" : ""}
                href={key === "overview" ? "/admin" : `/admin/${key}`}
              >
                <Icon size={17} />
                {label}
              </Link>
            ))}
          </nav>
        </aside>
        <section className="dashboard-main">
          {children}
          <div className="dashboard-main-footer">
            <span className="badge badge-blue">{roleLabel(user?.role)}</span>
            <p>
              {user?.role === "recruiter" || isManagerRole(user?.role)
                ? "Leads whose manager email matches your account show under All applications."
                : "Hiring pipeline stored in MongoDB."}
            </p>
            <button
              type="button"
              className="text-link"
              onClick={() => logout()}
            >
              <LogOut size={14} /> Sign out
            </button>
          </div>
        </section>
      </div>
    </div>
  );
}

function AdminPageShimmer() {
  return (
    <div className="dashboard-background" aria-busy="true" aria-live="polite">
      <div className="container dashboard-layout dashboard-layout-wide admin-shimmer-layout">
        <aside className="dashboard-sidebar admin-shimmer-sidebar">
          <div className="workspace-brand">
            <span className="shimmer shimmer-avatar" />
            <div className="admin-shimmer-brand-text">
              <span className="shimmer shimmer-line" style={{ width: "72%" }} />
              <span className="shimmer shimmer-line sm" style={{ width: "48%" }} />
            </div>
          </div>
          <nav className="admin-shimmer-nav" aria-hidden="true">
            {Array.from({ length: 8 }, (_, index) => (
              <span key={index} className="shimmer admin-shimmer-nav-item" />
            ))}
          </nav>
        </aside>
        <section className="dashboard-main">
          <AdminMainShimmer />
          <div className="dashboard-main-footer admin-shimmer-bottom">
            <span className="shimmer shimmer-pill" style={{ width: 72 }} />
            <span className="shimmer shimmer-line sm" style={{ width: "90%" }} />
            <span className="shimmer shimmer-line sm" style={{ width: 88 }} />
          </div>
        </section>
      </div>
      <span className="sr-only">Loading admin dashboard</span>
    </div>
  );
}

function AdminMainShimmer() {
  return (
    <div className="admin-shimmer-main" aria-hidden="true">
      <div className="stat-grid">
        {Array.from({ length: 4 }, (_, index) => (
          <div key={index} className="panel admin-shimmer-stat">
            <span className="shimmer shimmer-line sm" style={{ width: "42%" }} />
            <span className="shimmer shimmer-line" style={{ width: "28%", height: 28 }} />
          </div>
        ))}
      </div>
      <div className="dashboard-split">
        <section className="panel admin-shimmer-panel">
          <span className="shimmer shimmer-line" style={{ width: "36%" }} />
          <span className="shimmer shimmer-line sm" style={{ width: "58%" }} />
          <div className="admin-shimmer-funnel">
            {Array.from({ length: 5 }, (_, index) => (
              <span key={index} className="shimmer admin-shimmer-bar" />
            ))}
          </div>
        </section>
        <section className="panel admin-shimmer-panel">
          <span className="shimmer shimmer-line" style={{ width: "40%" }} />
          <div className="admin-shimmer-list">
            {Array.from({ length: 6 }, (_, index) => (
              <div key={index} className="admin-shimmer-list-row">
                <span className="shimmer shimmer-line sm" style={{ width: "48%" }} />
                <span className="shimmer shimmer-line sm" style={{ width: 28 }} />
              </div>
            ))}
          </div>
        </section>
      </div>
      <AdminTableShimmer />
    </div>
  );
}

function AdminTableShimmer({ rows = 6 }: { rows?: number }) {
  return (
    <section className="panel admin-shimmer-panel" aria-busy="true">
      <div className="admin-shimmer-table-head">
        <span className="shimmer shimmer-line" style={{ width: 160 }} />
        <span className="shimmer shimmer-pill" style={{ width: 120 }} />
      </div>
      <div className="admin-shimmer-table" aria-hidden="true">
        {Array.from({ length: rows }, (_, index) => (
          <div key={index} className="admin-shimmer-table-row">
            <span className="shimmer shimmer-line sm" />
            <span className="shimmer shimmer-line sm" />
            <span className="shimmer shimmer-line sm" />
            <span className="shimmer shimmer-line sm" />
            <span className="shimmer shimmer-line sm" />
          </div>
        ))}
      </div>
      <span className="sr-only">Loading</span>
    </section>
  );
}

function HiringFunnel({ funnel }: { funnel: Record<string, number> }) {
  const max = Math.max(1, ...applicationStatuses.map((s) => funnel[s] || 0));
  return (
    <section className="panel">
      <h2>Hiring funnel</h2>
      <p>Application stages across the platform.</p>
      <div className="admin-funnel">
        {applicationStatuses.map((s) => (
          <div className="admin-funnel-row" key={s}>
            <div className="row spread">
              <strong>{s}</strong>
              <span>{funnel[s] || 0}</span>
            </div>
            <div className="admin-meter">
              <span
                style={{ width: `${((funnel[s] || 0) / max) * 100}%` }}
              />
            </div>
          </div>
        ))}
      </div>
    </section>
  );
}

const EVERYWHERE_VALUE = "__everywhere__";

type AdminCompany = {
  id: string;
  key: string;
  name: string;
  initials: string;
  color: string;
  logo?: string;
  active: boolean;
  jobs: number;
  activeJobs: number;
};

const emptyPostForm = {
  title: "",
  companyId: "",
  category: "delivery",
  pincode: EVERYWHERE_VALUE,
  salaryMin: 15000 as number | "",
  salaryMax: 25000 as number | "",
  openings: 5 as number | "",
  incentiveMax: "" as number | "",
  immediateJoining: true,
  vehicle: "Bike required",
  employmentType: "Full-time",
  shift: "Flexible",
  description:
    "Join this role and start earning. Apply with your nearby pincode.",
  requirements: "Bike, Aadhaar, smartphone",
  showEverywhere: true,
  status: "Active",
};

function AdminPostJob({ onCreated }: { onCreated: () => void }) {
  const [form, setForm] = useState(emptyPostForm);
  const [posted, setPosted] = useState<{
    title: string;
    everywhere: boolean;
  } | null>(null);
  const [locations, setLocations] = useState<
    { pincode: string; locality: string; city: string }[]
  >([]);
  const [categories, setCategories] = useState<
    { id: string; title: string }[]
  >([]);
  const [companies, setCompanies] = useState<AdminCompany[]>([]);
  const [error, setError] = useState("");
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    let cancelled = false;
    Promise.all([
      api<{ locations: typeof locations }>("/admin/taxonomy/locations"),
      api<{ categories: { id: string; title: string }[] }>(
        "/admin/taxonomy/categories?active=1",
      ),
      api<{ companies: AdminCompany[] }>("/admin/companies?active=1"),
    ])
      .then(([loc, cat, cos]) => {
        if (cancelled) return;
        setLocations(loc.locations);
        setCategories(cat.categories);
        setCompanies(cos.companies);
        if (cos.companies[0] && !form.companyId) {
          setForm((f) => ({ ...f, companyId: cos.companies[0].id }));
        }
      })
      .catch(() => {});
    return () => {
      cancelled = true;
    };
  }, []);

  function setField<K extends keyof typeof emptyPostForm>(
    key: K,
    value: (typeof emptyPostForm)[K],
  ) {
    setForm((f) => ({ ...f, [key]: value }));
  }

  function setNumberField(
    key: "salaryMin" | "salaryMax" | "openings" | "incentiveMax",
    value: string,
  ) {
    setField(key, value === "" ? "" : Number(value));
  }

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setSaving(true);
    setError("");
    try {
      if (!form.companyId) {
        setError("Select a company.");
        setSaving(false);
        return;
      }
      const everywhere =
        form.pincode === EVERYWHERE_VALUE || form.showEverywhere;
      const pincode = everywhere
        ? locations[0]?.pincode || "560034"
        : form.pincode;
      const requirements = form.requirements
        .split(",")
        .map((s) => s.trim())
        .filter(Boolean);
      await api("/admin/jobs", {
        method: "POST",
        body: JSON.stringify({
          title: form.title,
          companyId: form.companyId,
          category: form.category,
          pincode,
          salaryMin: Number(form.salaryMin),
          salaryMax: Number(form.salaryMax),
          openings: Number(form.openings),
          incentiveMax: Number(form.incentiveMax),
          immediateJoining: form.immediateJoining,
          vehicle: form.vehicle,
          employmentType: form.employmentType,
          shift: form.shift,
          description: form.description,
          requirements,
          status: form.status,
          showEverywhere: everywhere,
        }),
      });
      setPosted({ title: form.title.trim(), everywhere });
      setForm({
        ...emptyPostForm,
        companyId: form.companyId,
        pincode: form.pincode,
        category: form.category,
        showEverywhere: everywhere,
      });
      onCreated();
    } catch (err) {
      setError(
        err instanceof ApiError ? err.message : "Could not post job.",
      );
    } finally {
      setSaving(false);
    }
  }

  return (
    <section className="panel post-form stack">
      <div>
        <h2>Post a job</h2>
        <p className="post-hint">
          Goes live on the public board. Choose “Every location / every pincode”
          so the same job appears wherever users search.
        </p>
      </div>

      <form className="stack" onSubmit={submit}>
        <div>
          <h3>Basics</h3>
          <div className="form-grid">
            <div className="form-field">
              <label htmlFor="admin-job-title">Title</label>
              <input
                id="admin-job-title"
                required
                value={form.title}
                onChange={(e) => setField("title", e.target.value)}
                placeholder="Delivery Partner"
              />
            </div>
            <div className="form-field">
              <label htmlFor="admin-job-company">Company</label>
              <SearchableSelect
                id="admin-job-company"
                required
                value={form.companyId}
                placeholder="Select company"
                searchPlaceholder="Search companies…"
                options={companies.map((c) => ({
                  value: c.id,
                  label: c.name,
                  logo: c.logo,
                  initials: c.initials,
                  color: c.color,
                }))}
                onChange={(companyId) => setField("companyId", companyId)}
              />
            </div>
            <div className="form-field">
              <label htmlFor="admin-job-category">Category</label>
              <select
                id="admin-job-category"
                value={form.category}
                onChange={(e) => setField("category", e.target.value)}
              >
                {(categories.length
                  ? categories
                  : [{ id: "delivery", title: "Delivery" }]
                ).map((c) => (
                  <option key={c.id} value={c.id}>
                    {c.title}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="admin-job-location">Location</label>
              <select
                id="admin-job-location"
                value={
                  form.showEverywhere || form.pincode === EVERYWHERE_VALUE
                    ? EVERYWHERE_VALUE
                    : form.pincode
                }
                onChange={(e) => {
                  const value = e.target.value;
                  if (value === EVERYWHERE_VALUE) {
                    setForm((f) => ({
                      ...f,
                      pincode: EVERYWHERE_VALUE,
                      showEverywhere: true,
                    }));
                  } else {
                    setForm((f) => ({
                      ...f,
                      pincode: value,
                      showEverywhere: false,
                    }));
                  }
                }}
              >
                <option value={EVERYWHERE_VALUE}>
                  Every location / every pincode
                </option>
                {locations.map((l) => (
                  <option key={l.pincode} value={l.pincode}>
                    {l.locality}, {l.city} ({l.pincode})
                  </option>
                ))}
              </select>
            </div>
          </div>
        </div>

        <div>
          <h3>Pay & openings</h3>
          <div className="form-grid">
            <div className="form-field">
              <label htmlFor="admin-job-salary-min">Min salary (₹)</label>
              <input
                id="admin-job-salary-min"
                type="number"
                required
                min={0}
                value={form.salaryMin}
                onChange={(e) => setNumberField("salaryMin", e.target.value)}
              />
            </div>
            <div className="form-field">
              <label htmlFor="admin-job-salary-max">Max salary (₹)</label>
              <input
                id="admin-job-salary-max"
                type="number"
                required
                min={0}
                value={form.salaryMax}
                onChange={(e) => setNumberField("salaryMax", e.target.value)}
              />
            </div>
            <div className="form-field">
              <label htmlFor="admin-job-openings">Openings</label>
              <input
                id="admin-job-openings"
                type="number"
                required
                min={1}
                value={form.openings}
                onChange={(e) => setNumberField("openings", e.target.value)}
              />
            </div>
            <div className="form-field">
              <label htmlFor="admin-job-incentive">Incentive max (₹)</label>
              <input
                id="admin-job-incentive"
                type="number"
                min={0}
                value={form.incentiveMax}
                onChange={(e) => setNumberField("incentiveMax", e.target.value)}
              />
            </div>
          </div>
        </div>

        <div>
          <h3>Role details</h3>
          <div className="form-grid">
            <div className="form-field">
              <label htmlFor="admin-job-type">Job type</label>
              <select
                id="admin-job-type"
                value={form.employmentType}
                onChange={(e) => setField("employmentType", e.target.value)}
              >
                {["Full-time", "Part-time", "Flexible"].map((s) => (
                  <option key={s}>{s}</option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="admin-job-shift">Shift</label>
              <select
                id="admin-job-shift"
                value={form.shift}
                onChange={(e) => setField("shift", e.target.value)}
              >
                {["Morning", "Evening", "Night", "Flexible"].map((s) => (
                  <option key={s}>{s}</option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="admin-job-vehicle">Vehicle</label>
              <select
                id="admin-job-vehicle"
                value={form.vehicle}
                onChange={(e) => setField("vehicle", e.target.value)}
              >
                {[
                  "Bike required",
                  "EV accepted",
                  "No vehicle required",
                ].map((s) => (
                  <option key={s}>{s}</option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="admin-job-status">Status</label>
              <select
                id="admin-job-status"
                value={form.status}
                onChange={(e) => setField("status", e.target.value)}
              >
                {jobStatuses.map((s) => (
                  <option key={s}>{s}</option>
                ))}
              </select>
            </div>
          </div>
        </div>

        <div>
          <h3>Description</h3>
          <div className="form-grid">
            <div className="form-field form-field-full">
              <label htmlFor="admin-job-description">About the role</label>
              <textarea
                id="admin-job-description"
                required
                rows={4}
                value={form.description}
                onChange={(e) => setField("description", e.target.value)}
              />
            </div>
            <div className="form-field form-field-full">
              <label htmlFor="admin-job-requirements">
                Requirements
              </label>
              <input
                id="admin-job-requirements"
                value={form.requirements}
                onChange={(e) => setField("requirements", e.target.value)}
                placeholder="Bike, Aadhaar, smartphone"
              />
              <small>Comma-separated list.</small>
            </div>
          </div>
        </div>

        <div className="post-form-actions">
          <label className="check-label">
            <input
              type="checkbox"
              checked={form.immediateJoining}
              onChange={(e) =>
                setField("immediateJoining", e.target.checked)
              }
            />
            Immediate joining
          </label>
          <button
            className="button button-primary"
            type="submit"
            disabled={saving}
          >
            {saving ? "Posting…" : "Post job"}
          </button>
        </div>

        {error && (
          <p className="field-error" role="alert">
            {error}
          </p>
        )}
      </form>
      <Dialog
        open={Boolean(posted)}
        onOpenChange={(open) => !open && setPosted(null)}
      >
        <DialogContent className="contact-sent-dialog" showCloseButton={false}>
          <CheckCircle2 size={36} aria-hidden />
          <DialogTitle>Job posted</DialogTitle>
          <DialogDescription>
            {posted?.title
              ? `${posted.title} is live on the board.`
              : "This job is live on the board."}
            {posted?.everywhere
              ? " It will show for every location and pincode search."
              : ""}
          </DialogDescription>
          <button
            type="button"
            className="button button-primary"
            onClick={() => setPosted(null)}
          >
            Done
          </button>
        </DialogContent>
      </Dialog>
    </section>
  );
}

function AdminModeration() {
  const PAGE_SIZE = 50;
  const [jobs, setJobs] = useState<Job[]>([]);
  const [page, setPage] = useState(1);
  const [total, setTotal] = useState(0);
  const [q, setQ] = useState("");
  const [status, setStatus] = useState("");
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const [schedule, setSchedule] = useState<{
    totalScheduled: number;
    expiringActive: number;
    nextActivateAt: string | null;
    lastActivateAt: string | null;
    days: { day: string; count: number }[];
  } | null>(null);

  function formatIst(iso: string | null | undefined, dateOnly = false) {
    if (!iso) return "—";
    const d = new Date(iso);
    if (Number.isNaN(d.getTime())) return "—";
    return d.toLocaleString("en-IN", {
      timeZone: "Asia/Kolkata",
      day: "2-digit",
      month: "short",
      year: "numeric",
      ...(dateOnly ? {} : { hour: "2-digit", minute: "2-digit" }),
    });
  }

  async function loadSchedule() {
    try {
      const data = await api<{
        totalScheduled: number;
        expiringActive: number;
        nextActivateAt: string | null;
        lastActivateAt: string | null;
        days: { day: string; count: number }[];
      }>("/admin/jobs/schedule");
      setSchedule(data);
    } catch {
      /* optional summary */
    }
  }

  async function load(nextStatus?: string, nextPage?: number) {
    const activeStatus = nextStatus !== undefined ? nextStatus : status;
    const activePage = nextPage !== undefined ? nextPage : page;
    try {
      const params = new URLSearchParams();
      params.set("page", String(activePage));
      params.set("limit", String(PAGE_SIZE));
      if (q) params.set("q", q);
      if (activeStatus === "__scheduled__") {
        params.set("scheduled", "1");
      } else if (activeStatus) {
        params.set("status", activeStatus);
      }
      const data = await api<{ jobs: Job[]; total?: number; page?: number }>(
        `/admin/jobs?${params.toString()}`,
      );
      setJobs(data.jobs);
      setTotal(data.total ?? data.jobs.length);
      setPage(data.page ?? activePage);
      setError("");
    } catch (err) {
      setError(
        err instanceof ApiError ? err.message : "Could not load jobs.",
      );
    }
  }

  useEffect(() => {
    load();
    loadSchedule();
  }, []);

  async function moderate(id: string, value: string) {
    try {
      await api(`/admin/jobs/${id}`, {
        method: "PATCH",
        body: JSON.stringify({ status: value }),
      });
      setMessage(`Updated job status to ${value}.`);
      await Promise.all([load(), loadSchedule()]);
    } catch (err) {
      setError(
        err instanceof ApiError ? err.message : "Could not update job.",
      );
    }
  }

  return (
    <div className="stack">
      <AdminPostJob onCreated={() => { void load(); void loadSchedule(); }} />
    <section className="panel stack">
      <div className="row spread wrap">
        <h2>Job moderation</h2>
        <div className="row wrap">
          <input
            placeholder="Search title, company, pincode"
            value={q}
            onChange={(e) => setQ(e.target.value)}
          />
          <select value={status} onChange={(e) => setStatus(e.target.value)}>
            <option value="">All statuses</option>
            <option value="__scheduled__">Scheduled (go-live soonest)</option>
            {jobStatuses.map((s) => (
              <option key={s} value={s}>
                {s}
              </option>
            ))}
          </select>
          <button className="button button-outline" type="button" onClick={() => load(undefined, 1)}>
            Filter
          </button>
        </div>
      </div>
      {error && (
        <p className="field-error" role="alert">
          {error}
        </p>
      )}
      {message && <p className="notice">{message}</p>}
      <div className="table-wrap">
        <table className="data-table">
          <thead>
            <tr>
              <th>Job</th>
              <th>Company</th>
              <th>Location</th>
              <th>Reach</th>
              <th>Schedule (IST)</th>
              <th>Status</th>
              <th>Moderate</th>
            </tr>
          </thead>
          <tbody>
            {jobs.map((j) => {
              const st = j.status || "Active";
              return (
                <tr key={j.id}>
                  <td data-label="Job">
                    <Link href={jobHref(j)}>{j.title}</Link>
                    <div className="muted">{j.category}</div>
                  </td>
                  <td data-label="Company">{j.company}</td>
                  <td data-label="Location">
                    {j.locality}, {j.pincode}
                  </td>
                  <td data-label="Reach">
                    <Badge tone={j.showEverywhere ? "green" : "blue"}>
                      {j.showEverywhere ? "Everywhere" : "Local"}
                    </Badge>
                  </td>
                  <td data-label="Schedule">
                    {j.scheduledActivateAt ? (
                      <div>Go-live: {formatIst(j.scheduledActivateAt)}</div>
                    ) : null}
                    {j.scheduledExpireAt ? (
                      <div className="muted">
                        Expires: {formatIst(j.scheduledExpireAt, true)}
                      </div>
                    ) : null}
                    {!j.scheduledActivateAt && !j.scheduledExpireAt ? "—" : null}
                  </td>
                  <td data-label="Status">
                    <Badge
                      tone={
                        st === "Active"
                          ? "green"
                          : st === "Pending approval"
                            ? "amber"
                            : "blue"
                      }
                    >
                      {st}
                    </Badge>
                  </td>
                  <td data-label="Moderate">
                    <select
                      aria-label={`Moderate ${j.title}`}
                      value={st}
                      onChange={(e) => moderate(j.id, e.target.value)}
                    >
                      {jobStatuses.map((s) => (
                        <option key={s} value={s}>
                          {s}
                        </option>
                      ))}
                    </select>
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>
      {!jobs.length && !error && (
        <EmptyState
          title="No jobs match"
          description="Post a job above or clear filters."
        />
      )}
      {total > PAGE_SIZE && (
        <div className="row spread wrap">
          <span className="muted">
            Showing {(page - 1) * PAGE_SIZE + 1}–{Math.min(page * PAGE_SIZE, total)} of {total} (Page {page} of {Math.ceil(total / PAGE_SIZE)})
          </span>
          <div className="row" style={{ gap: "0.5rem" }}>
            <button
              className="button button-outline"
              type="button"
              disabled={page <= 1}
              onClick={() => void load(undefined, Math.max(1, page - 1))}
            >
              Previous
            </button>
            <button
              className="button button-outline"
              type="button"
              disabled={page >= Math.ceil(total / PAGE_SIZE)}
              onClick={() => void load(undefined, page + 1)}
            >
              Next
            </button>
          </div>
        </div>
      )}
    </section>
    </div>
  );
}

function AdminScheduler() {
  const PAGE_SIZE = 50;
  const [jobs, setJobs] = useState<Job[]>([]);
  const [page, setPage] = useState(1);
  const [total, setTotal] = useState(0);
  const [q, setQ] = useState("");
  const [status, setStatus] = useState("Pending approval");
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const [schedule, setSchedule] = useState<{
    totalScheduled: number;
    expiringActive: number;
    nextActivateAt: string | null;
    lastActivateAt: string | null;
    days: { day: string; count: number }[];
    indexing?: { day: string; used: number; limit: number; deferred: number };
    rebuild?: {
      enabled: boolean;
      waiting: number;
      lastTriggeredAt: string | null;
      lastError: string;
    };
  } | null>(null);

  function formatIst(iso: string | null | undefined, dateOnly = false) {
    if (!iso) return "—";
    const d = new Date(iso);
    if (Number.isNaN(d.getTime())) return "—";
    return d.toLocaleString("en-IN", {
      timeZone: "Asia/Kolkata",
      day: "2-digit",
      month: "short",
      year: "numeric",
      ...(dateOnly ? {} : { hour: "2-digit", minute: "2-digit" }),
    });
  }

  async function loadSchedule() {
    try {
      const data = await api<{
        totalScheduled: number;
        expiringActive: number;
        nextActivateAt: string | null;
        lastActivateAt: string | null;
        days: { day: string; count: number }[];
        indexing?: { day: string; used: number; limit: number; deferred: number };
        rebuild?: {
          enabled: boolean;
          waiting: number;
          lastTriggeredAt: string | null;
          lastError: string;
        };
      }>("/admin/jobs/schedule");
      setSchedule(data);
    } catch {
      /* optional summary */
    }
  }

  async function load(nextPage?: number, nextStatus?: string) {
    const activePage = nextPage !== undefined ? nextPage : page;
    const activeStatus = nextStatus !== undefined ? nextStatus : status;
    try {
      const params = new URLSearchParams();
      params.set("scheduled", "1");
      params.set("page", String(activePage));
      params.set("limit", String(PAGE_SIZE));
      if (activeStatus) params.set("status", activeStatus);
      if (q) params.set("q", q);
      const data = await api<{ jobs: Job[]; total?: number; page?: number }>(
        `/admin/jobs?${params.toString()}`,
      );
      setJobs(data.jobs);
      setTotal(data.total ?? data.jobs.length);
      setPage(data.page ?? activePage);
      setError("");
    } catch (err) {
      setError(
        err instanceof ApiError ? err.message : "Could not load scheduled jobs.",
      );
    }
  }

  useEffect(() => {
    void load(1);
    void loadSchedule();
  }, []);

  async function moderate(id: string, value: string) {
    try {
      await api(`/admin/jobs/${id}`, {
        method: "PATCH",
        body: JSON.stringify({ status: value }),
      });
      setMessage(`Updated job status to ${value}.`);
      await Promise.all([load(), loadSchedule()]);
    } catch (err) {
      setError(
        err instanceof ApiError ? err.message : "Could not update job.",
      );
    }
  }

  return (
    <div className="stack">
      <section className="panel stack">
        <div className="row spread wrap">
          <div>
            <h2>Job scheduler</h2>
            <p className="muted">
              Publishes pending jobs at their scheduled time (9 AM – 8 PM IST) and expires jobs after 90 days.
            </p>
          </div>
          <button
            className="button button-outline"
            type="button"
            onClick={() => {
              void load(1);
              void loadSchedule();
            }}
          >
            Refresh
          </button>
        </div>
        {schedule && (
          <>
            <div className="row wrap" style={{ gap: "1.25rem" }}>
              <div>
                <div className="muted">Scheduled pending</div>
                <strong>{schedule.totalScheduled}</strong>
              </div>
              <div>
                <div className="muted">Next go-live (IST)</div>
                <strong>{formatIst(schedule.nextActivateAt)}</strong>
              </div>
              <div>
                <div className="muted">Last go-live (IST)</div>
                <strong>{formatIst(schedule.lastActivateAt)}</strong>
              </div>
              <div>
                <div className="muted">Active with 90-day expiry</div>
                <strong>{schedule.expiringActive}</strong>
              </div>
              {schedule.indexing && (
                <div>
                  <div className="muted">Google quota today</div>
                  <strong>
                    {schedule.indexing.used} / {schedule.indexing.limit}
                  </strong>
                  {schedule.indexing.deferred > 0 && (
                    <div className="muted">
                      {schedule.indexing.deferred} deferred, retrying after reset
                    </div>
                  )}
                </div>
              )}
              {schedule.rebuild && (
                <div>
                  <div className="muted">Site rebuild</div>
                  {schedule.rebuild.enabled ? (
                    <>
                      <strong>{formatIst(schedule.rebuild.lastTriggeredAt)}</strong>
                      <div className="muted">
                        {schedule.rebuild.waiting} live jobs waiting for rebuild
                      </div>
                      {schedule.rebuild.lastError && (
                        <div className="field-error">{schedule.rebuild.lastError}</div>
                      )}
                    </>
                  ) : (
                    <strong>Off (VERCEL_DEPLOY_HOOK_URL not set)</strong>
                  )}
                </div>
              )}
            </div>
            {schedule.days.length > 0 && (
              <div className="row wrap" style={{ gap: "0.5rem" }}>
                {schedule.days.map((d) => (
                  <Badge key={d.day} tone="blue">
                    {d.day}: {d.count}
                  </Badge>
                ))}
              </div>
            )}
          </>
        )}
      </section>

      <section className="panel stack">
        <div className="row spread wrap">
          <h2>Scheduled jobs</h2>
          <div className="row wrap">
            <input
              placeholder="Search title, company, pincode"
              value={q}
              onChange={(e) => setQ(e.target.value)}
            />
            <select
              value={status}
              onChange={(e) => {
                setStatus(e.target.value);
                void load(1, e.target.value);
              }}
            >
              <option value="">All statuses</option>
              {jobStatuses.map((s) => (
                <option key={s} value={s}>
                  {s}
                </option>
              ))}
            </select>
            <button
              className="button button-outline"
              type="button"
              onClick={() => void load(1)}
            >
              Filter
            </button>
          </div>
        </div>
        {error && (
          <p className="field-error" role="alert">
            {error}
          </p>
        )}
        {message && <p className="notice">{message}</p>}
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>Job</th>
                <th>Company</th>
                <th>Location</th>
                <th>Schedule (IST)</th>
                <th>Google Indexing</th>
                <th>Status</th>
                <th>Moderate</th>
              </tr>
            </thead>
            <tbody>
              {jobs.map((j) => {
                const st = j.status || "Pending approval";
                const idx = j.lastIndexStatus;
                return (
                  <tr key={j.id}>
                    <td data-label="Job">
                      <Link href={jobHref(j)}>{j.title}</Link>
                      <div className="muted">{j.category}</div>
                    </td>
                    <td data-label="Company">{j.company}</td>
                    <td data-label="Location">
                      {j.locality}, {j.pincode}
                    </td>
                    <td data-label="Schedule">
                      {j.scheduledActivateAt || j.publishedAt ? (
                        <div>
                          Go-live: {formatIst(j.scheduledActivateAt || j.publishedAt)}
                        </div>
                      ) : null}
                      {j.scheduledExpireAt ? (
                        <div className="muted">
                          Expires: {formatIst(j.scheduledExpireAt, true)}
                        </div>
                      ) : null}
                      {!j.scheduledActivateAt && !j.publishedAt && !j.scheduledExpireAt ? "—" : null}
                    </td>
                    <td data-label="Google Indexing">
                      <Badge
                        tone={
                          idx === "ok"
                            ? "green"
                            : idx === "failed" || idx === "deferred"
                              ? "amber"
                              : "blue"
                        }
                      >
                        {idx === "ok"
                          ? "Indexed"
                          : idx === "failed"
                            ? "Failed"
                            : idx === "deferred"
                              ? "Deferred"
                              : idx === "waiting-build"
                                ? "Waiting for rebuild"
                                : idx === "skipped"
                                ? "Skipped"
                                : "Pending"}
                      </Badge>
                      {j.lastIndexedAt ? (
                        <div className="muted">{formatIst(j.lastIndexedAt)}</div>
                      ) : null}
                      {j.lastIndexError ? (
                        <div className="muted">{j.lastIndexError}</div>
                      ) : null}
                    </td>
                    <td data-label="Status">
                      <Badge
                        tone={
                          st === "Active"
                            ? "green"
                            : st === "Pending approval"
                              ? "amber"
                              : "blue"
                        }
                      >
                        {st}
                      </Badge>
                    </td>
                    <td data-label="Moderate">
                      <select
                        aria-label={`Moderate ${j.title}`}
                        value={st}
                        onChange={(e) => moderate(j.id, e.target.value)}
                      >
                        {jobStatuses.map((s) => (
                          <option key={s} value={s}>
                            {s}
                          </option>
                        ))}
                      </select>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
        {!jobs.length && !error && (
          <EmptyState
            title="No scheduled jobs"
            description="Scheduled jobs will appear here. Pending jobs sort by soonest go-live; Active jobs sort by latest publish time."
          />
        )}
        {total > PAGE_SIZE && (
          <div className="row spread wrap">
            <span className="muted">
              Showing {(page - 1) * PAGE_SIZE + 1}–{Math.min(page * PAGE_SIZE, total)} of {total} (Page {page} of {Math.ceil(total / PAGE_SIZE)})
            </span>
            <div className="row" style={{ gap: "0.5rem" }}>
              <button
                className="button button-outline"
                type="button"
                disabled={page <= 1}
                onClick={() => void load(Math.max(1, page - 1))}
              >
                Previous
              </button>
              <button
                className="button button-outline"
                type="button"
                disabled={page >= Math.ceil(total / PAGE_SIZE)}
                onClick={() => void load(page + 1)}
              >
                Next
              </button>
            </div>
          </div>
        )}
      </section>
    </div>
  );
}

function CheckCompanies() {
  const [options, setOptions] = useState<string[]>([]);
  const [selected, setSelected] = useState<string[]>([]);
  const [error, setError] = useState("");
  const [saved, setSaved] = useState("");
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    let cancelled = false;
    api<{ companies: string[]; options: string[] }>("/admin/check-companies")
      .then((data) => {
        if (cancelled) return;
        setOptions(data.options);
        setSelected(data.companies);
      })
      .catch((err) => {
        if (!cancelled) {
          setError(err instanceof ApiError ? err.message : "Could not load companies.");
        }
      });
    return () => {
      cancelled = true;
    };
  }, []);

  function toggle(name: string) {
    setSaved("");
    setSelected((current) => {
      if (current.includes(name)) return current.filter((item) => item !== name);
      if (current.length >= 5) return current;
      return [...current, name];
    });
  }

  function move(index: number, direction: -1 | 1) {
    setSaved("");
    setSelected((current) => {
      const next = index + direction;
      if (next < 0 || next >= current.length) return current;
      const copy = [...current];
      const [item] = copy.splice(index, 1);
      copy.splice(next, 0, item);
      return copy;
    });
  }

  async function save(event: React.FormEvent) {
    event.preventDefault();
    setSaving(true);
    setError("");
    setSaved("");
    try {
      const data = await api<{ companies: string[] }>("/admin/check-companies", {
        method: "PUT",
        body: JSON.stringify({ companies: selected }),
      });
      setSelected(data.companies);
      setSaved("Saved. Priority 1 is checked first.");
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not save companies.");
    } finally {
      setSaving(false);
    }
  }

  return (
    <section className="panel stack">
      <h2>Partner companies to check</h2>
      <p className="muted">
        Each GigKaro application and each sheet row is checked with these five companies, in this
        order. Priority 1 is checked first. The referral uses the first locality that company
        returns for the city.
      </p>
      <form onSubmit={save} className="stack">
        <p className="muted">{selected.length} of 5 selected</p>
        <div className="check-company-picks">
          {options.map((name) => (
            <label key={name} className="company-pick">
              <input
                type="checkbox"
                checked={selected.includes(name)}
                disabled={!selected.includes(name) && selected.length >= 5}
                onChange={() => toggle(name)}
              />
              {name}
            </label>
          ))}
        </div>
        {selected.length > 0 && (
          <div className="stack">
            <p className="muted">Priority</p>
            {selected.map((name, index) => (
              <div key={name} className="row spread">
                <strong>
                  {index + 1}. {name}
                </strong>
                <div className="row">
                  <button
                    type="button"
                    className="button"
                    disabled={index === 0}
                    onClick={() => move(index, -1)}
                  >
                    Move up
                  </button>
                  <button
                    type="button"
                    className="button"
                    disabled={index === selected.length - 1}
                    onClick={() => move(index, 1)}
                  >
                    Move down
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
        {error && (
          <p className="field-error" role="alert">
            {error}
          </p>
        )}
        {saved && <p className="muted">{saved}</p>}
        <button className="button button-primary" disabled={saving || selected.length !== 5}>
          {saving ? "Saving…" : "Save companies"}
        </button>
      </form>
    </section>
  );
}

function partnerTone(status?: string) {
  if (status === "unique") return "partner-unique";
  if (status === "not_unique") return "partner-referred";
  if (status === "queued" || status === "waiting") return "partner-checking";
  if (status === "needs_locality") return "partner-locality";
  if (status === "failed") return "partner-failed";
  return "";
}

function partnerLabel(status?: string) {
  if (status === "queued" || status === "waiting") return "Pending";
  if (status === "unique") return "Unique";
  if (status === "not_unique") return "Already referred";
  if (status === "needs_locality") return "Needs locality";
  if (status === "failed") return "Check failed";
  return "—";
}

function partnerSubmitLabel(status?: string, pollStatus?: string) {
  if (status === "unique") return "Unique";
  if (status === "not_unique") return "Already referred";
  // Older leads settled before submitStatus was stored — fall back to poll.
  if (!status && (pollStatus === "unique" || pollStatus === "not_unique")) {
    return partnerLabel(pollStatus);
  }
  if (pollStatus === "queued" || pollStatus === "waiting") return "Pending";
  return "—";
}

function PartnerDualStatus({
  status,
  submitStatus,
}: {
  status?: string;
  submitStatus?: string;
}) {
  const submitDisplay =
    submitStatus ||
    (status === "unique" || status === "not_unique" ? status : "");
  return (
    <div className="partner-dual-status">
      <div className="partner-status-row">
        <span className="partner-status-key">Submit</span>
        <span
          className={`partner-status-value ${partnerTone(submitDisplay || (status === "queued" || status === "waiting" ? "waiting" : ""))}`}
        >
          {partnerSubmitLabel(submitStatus, status)}
        </span>
      </div>
      <div className="partner-status-row">
        <span className="partner-status-key">Poll</span>
        <span className={`partner-status-value ${partnerTone(status)}`}>
          {partnerLabel(status)}
        </span>
      </div>
    </div>
  );
}

function PartnerCheckLine({
  index,
  company,
  status,
  submitStatus,
}: {
  index?: number;
  company?: string;
  status?: string;
  submitStatus?: string;
}) {
  const prefix =
    typeof index === "number" && company
      ? `${index + 1}. ${company}`
      : company || "";
  return (
    <div className="partner-check-line">
      {prefix ? <div className="partner-check-company">{prefix}</div> : null}
      <PartnerDualStatus status={status} submitStatus={submitStatus} />
    </div>
  );
}

function PartnerChecksSummary({
  id,
  name,
  city,
  status,
  detail,
  checks,
  canReassign,
  vahanOptions,
  vahanCities,
  onLoadVahanLists,
  onReassign,
}: {
  id: string;
  name: string;
  city?: string;
  status?: string;
  detail?: string;
  checks?: {
    company: string;
    priority: number;
    status: string;
    submitStatus?: string;
    detail: string;
  }[];
  canReassign?: boolean;
  vahanOptions?: string[];
  vahanCities?: string[];
  onLoadVahanLists?: () => Promise<void>;
  onReassign?: (clientName: string, city: string) => Promise<void>;
}) {
  const [open, setOpen] = useState(false);
  const [reassignOpen, setReassignOpen] = useState(false);
  const [clientName, setClientName] = useState("");
  const [reassignCity, setReassignCity] = useState("");
  const [reassigning, setReassigning] = useState(false);
  const [loadingLists, setLoadingLists] = useState(false);
  const list = checks || [];
  const options = vahanOptions || [];
  const cities = vahanCities || [];
  const summaryStatus = list[0]?.status || status || "";
  const summaryDetail = list[0]?.detail || detail || "";
  const defaultCity = city || cities[0] || "";
  const allowReassign = Boolean(canReassign && onReassign && onLoadVahanLists);

  async function openReassign() {
    setClientName(list[0]?.company || options[0] || "");
    setReassignCity(cities.includes(defaultCity) ? defaultCity : cities[0] || "");
    setReassignOpen(true);
    setLoadingLists(true);
    try {
      await onLoadVahanLists?.();
    } catch {
      // Parent surfaces the error.
    } finally {
      setLoadingLists(false);
    }
  }

  useEffect(() => {
    if (!reassignOpen) return;
    if (!reassignCity && cities.length) {
      setReassignCity(cities.includes(defaultCity) ? defaultCity : cities[0]);
    }
    if (!clientName && options.length) {
      setClientName(list[0]?.company || options[0] || "");
    }
  }, [reassignOpen, reassignCity, clientName, cities, options, defaultCity, list]);

  if (!list.length && !summaryStatus && !summaryDetail && !allowReassign) {
    return <>—</>;
  }
  const primary = list[0];
  const rest = list.slice(1);
  return (
    <div className="partner-cell">
      <div className="partner-cell-summary">
        <div className="partner-cell-main">
          {primary ? (
            <PartnerCheckLine
              index={0}
              company={primary.company}
              status={primary.status}
              submitStatus={primary.submitStatus}
            />
          ) : (
            <PartnerCheckLine status={summaryStatus} />
          )}
        </div>
        {allowReassign && (
          <div className="partner-cell-actions">
            <button
              type="button"
              className="partner-reassign-trigger"
              onClick={() => void openReassign()}
            >
              Reassign
            </button>
          </div>
        )}
      </div>
      {rest.length > 0 && (
        <button
          type="button"
          className={`partner-checks-toggle${open ? " is-open" : ""}`}
          aria-expanded={open}
          onClick={() => setOpen((value) => !value)}
        >
          {open ? "Hide companies" : `Show all ${list.length} companies`}
          <ChevronDown size={14} aria-hidden />
        </button>
      )}
      {open && rest.length > 0 ? (
        <ul className="partner-checks">
          {rest.map((item, index) => (
            <li key={`${item.priority}-${item.company}`}>
              <PartnerCheckLine
                index={index + 1}
                company={item.company}
                status={item.status}
                submitStatus={item.submitStatus}
              />
            </li>
          ))}
        </ul>
      ) : null}
      {allowReassign && (
        <Dialog
          open={reassignOpen}
          onOpenChange={(next) => {
            if (!reassigning) setReassignOpen(next);
          }}
        >
          <DialogContent
            className="staff-user-dialog partner-reassign-dialog"
            onPointerDownOutside={(event) => {
              if (
                (event.target as HTMLElement | null)?.closest?.(
                  "[data-searchable-select-menu]",
                )
              ) {
                event.preventDefault();
              }
            }}
            onInteractOutside={(event) => {
              if (
                (event.target as HTMLElement | null)?.closest?.(
                  "[data-searchable-select-menu]",
                )
              ) {
                event.preventDefault();
              }
            }}
            onFocusOutside={(event) => {
              if (
                (event.target as HTMLElement | null)?.closest?.(
                  "[data-searchable-select-menu]",
                )
              ) {
                event.preventDefault();
              }
            }}
          >
            <DialogTitle>Reassign partner</DialogTitle>
            <DialogDescription>
              Choose a Vahan company and location to check {name} against.
            </DialogDescription>
            <form
              className="stack"
              onSubmit={async (event) => {
                event.preventDefault();
                if (!clientName || !reassignCity || !onReassign) return;
                setReassigning(true);
                try {
                  await onReassign(clientName, reassignCity);
                  setReassignOpen(false);
                } finally {
                  setReassigning(false);
                }
              }}
            >
              <div className="stack">
                <span>Vahan company</span>
                <SearchableSelect
                  id={`all-reassign-${id}`}
                  required
                  portal={false}
                  value={clientName}
                  placeholder="Select Vahan company"
                  searchPlaceholder="Search Vahan companies…"
                  options={options.map((item) => ({
                    value: item,
                    label: item,
                  }))}
                  onChange={setClientName}
                />
              </div>
              <div className="stack">
                <span>Location</span>
                <SearchableSelect
                  id={`all-reassign-city-${id}`}
                  required
                  portal={false}
                  disabled={loadingLists && !cities.length}
                  value={reassignCity}
                  placeholder={
                    loadingLists && !cities.length
                      ? "Loading Vahan cities…"
                      : "Select Vahan city"
                  }
                  searchPlaceholder="Search locations…"
                  options={cities.map((item) => ({
                    value: item,
                    label: item,
                  }))}
                  onChange={setReassignCity}
                />
                {!loadingLists && !cities.length && (
                  <p className="field-error" role="alert">
                    Could not load Vahan cities. Close and try again.
                  </p>
                )}
              </div>
              <div className="row">
                <button
                  type="button"
                  className="button button-outline"
                  onClick={() => setReassignOpen(false)}
                  disabled={reassigning}
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="button button-primary"
                  disabled={reassigning || !clientName || !reassignCity}
                >
                  {reassigning ? "Reassigning…" : "Reassign"}
                </button>
              </div>
            </form>
          </DialogContent>
        </Dialog>
      )}
    </div>
  );
}

function yesNoTone(value?: string) {
  const key = String(value || "")
    .trim()
    .toLowerCase();
  if (key === "yes" || key === "y" || key === "true") return "is-yes";
  if (key === "no" || key === "n" || key === "false") return "is-no";
  return "";
}

type CombinedApplication = {
  id: string;
  source: "gigkaro" | "sheet";
  sheetName?: string;
  name: string;
  mobile: string;
  company: string;
  priority?: number;
  city: string;
  locality: string;
  jobTitle: string;
  recruiterName?: string;
  managerEmail?: string;
  followUpStatus?: string;
  followUpComment?: string;
  partnerStatus: string;
  detail: string;
  checks?: {
    company: string;
    priority: number;
    status: string;
    submitStatus?: string;
    detail: string;
  }[];
  createdAt: string;
};

const sheetFollowUpStatuses = [
  "Applied",
  "Contacted",
  "Selected",
  "Rejected",
  "RNR",
  "No Bike",
  "No Pancard",
  "Interested",
  "Callback",
  "Switch off",
  "Out of Service",
  "Busy",
  "Location Issue",
  "Other",
] as const;

function AllApplications() {
  const { user } = useAuth();
  const isAdmin = user?.role === "admin";
  const [rows, setRows] = useState<CombinedApplication[]>([]);
  const [source, setSource] = useState(isAdmin ? "" : "sheet");
  const [q, setQ] = useState("");
  const [debouncedQ, setDebouncedQ] = useState("");
  const [page, setPage] = useState(1);
  const [pages, setPages] = useState(1);
  const [total, setTotal] = useState(0);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [vahanOptions, setVahanOptions] = useState<string[]>([]);
  const [vahanCities, setVahanCities] = useState<string[]>([]);
  const [statusRow, setStatusRow] = useState<CombinedApplication | null>(null);
  const [statusValue, setStatusValue] = useState<string>("Applied");
  const [statusComment, setStatusComment] = useState("");
  const [statusSaving, setStatusSaving] = useState(false);
  const [statusError, setStatusError] = useState("");
  const canReassignPartner = isAdmin;
  const pageSize = 10;

  useEffect(() => {
    const timer = window.setTimeout(() => {
      setDebouncedQ(q.trim());
      setPage(1);
    }, 300);
    return () => window.clearTimeout(timer);
  }, [q]);

  async function loadVahanLists() {
    const data = await api<{ options: string[]; cities?: string[] }>(
      "/admin/check-companies",
      { cache: "no-store" },
    );
    setVahanOptions(data.options || []);
    setVahanCities(Array.isArray(data.cities) ? data.cities.map(String) : []);
  }

  async function loadRows(nextPage = page) {
    const params = new URLSearchParams({ page: String(nextPage), limit: String(pageSize) });
    if (source) params.set("source", source);
    if (debouncedQ) params.set("q", debouncedQ);
    const data = await api<{
      rows: CombinedApplication[];
      page: number;
      pages: number;
      total: number;
    }>(`/admin/all-applications?${params.toString()}`);
    setRows(data.rows);
    setPages(data.pages);
    setTotal(data.total);
    if (data.page !== nextPage) setPage(data.page);
    return data.rows;
  }

  useEffect(() => {
    if (!canReassignPartner) return;
    void loadVahanLists().catch(() => {
      setVahanOptions([]);
      setVahanCities([]);
    });
  }, [canReassignPartner]);

  useEffect(() => {
    let cancelled = false;
    let timer = 0;
    async function load() {
      try {
        const nextRows = await loadRows(page);
        if (cancelled) return;
        setError("");
        const pending = nextRows.some(
          (row) =>
            row.partnerStatus === "queued" ||
            row.partnerStatus === "waiting" ||
            row.checks?.some((check) => check.status === "queued" || check.status === "waiting"),
        );
        if (pending) timer = window.setTimeout(() => void load(), 5000);
      } catch (err) {
        if (!cancelled) {
          setError(err instanceof ApiError ? err.message : "Could not load applications.");
        }
      } finally {
        if (!cancelled) setLoading(false);
      }
    }
    setLoading(true);
    setRows([]);
    void load();
    return () => {
      cancelled = true;
      window.clearTimeout(timer);
    };
  }, [page, source, debouncedQ]);

  async function reassignPartner(
    source: "gigkaro" | "sheet",
    rowId: string,
    clientName: string,
    city: string,
  ) {
    try {
      await api("/admin/partner/reassign", {
        method: "POST",
        body: JSON.stringify({
          source,
          id: rowId.replace(/^(gigkaro|sheet):/, ""),
          clientName,
          city,
        }),
      });
      await loadRows(page);
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not reassign the partner.");
      throw err;
    }
  }

  function openStatusEditor(row: CombinedApplication) {
    if (row.source !== "sheet") return;
    setStatusRow(row);
    setStatusValue(row.followUpStatus || "Applied");
    setStatusComment(row.followUpComment || "");
    setStatusError("");
  }

  async function saveFollowUp(event: React.FormEvent) {
    event.preventDefault();
    if (!statusRow) return;
    if (statusValue === "Other" && !statusComment.trim()) {
      setStatusError("Comment is required when status is Other.");
      return;
    }
    setStatusSaving(true);
    setStatusError("");
    try {
      await api("/admin/all-applications/follow-up", {
        method: "PATCH",
        body: JSON.stringify({
          id: statusRow.id,
          status: statusValue,
          comment: statusComment.trim(),
        }),
      });
      setRows((current) =>
        current.map((row) =>
          row.id === statusRow.id
            ? {
                ...row,
                followUpStatus: statusValue,
                followUpComment: statusComment.trim(),
              }
            : row,
        ),
      );
      setStatusRow(null);
    } catch (err) {
      setStatusError(
        err instanceof ApiError ? err.message : "Could not update status.",
      );
    } finally {
      setStatusSaving(false);
    }
  }

  const rangeStart = total === 0 ? 0 : (page - 1) * pageSize + 1;
  const rangeEnd = Math.min(page * pageSize, total);

  if (loading && !rows.length) {
    return <AdminTableShimmer rows={8} />;
  }

  return (
    <section className="panel stack">
      <div className="admin-panel-toolbar">
        <h2>All applications</h2>
        <div className="admin-panel-toolbar-actions">
          <label className="admin-search">
            <Search size={16} aria-hidden />
            <input
              type="search"
              placeholder="Search..."
              value={q}
              onChange={(event) => setQ(event.target.value)}
              aria-label="Search by name or mobile"
            />
          </label>
          {isAdmin ? (
            <select
              className="admin-toolbar-select"
              value={source}
              onChange={(event) => {
                setSource(event.target.value);
                setPage(1);
              }}
              aria-label="Source"
            >
              <option value="">GigKaro and sheets</option>
              <option value="gigkaro">GigKaro</option>
              <option value="sheet">Sheets</option>
            </select>
          ) : (
            <span className="muted">Leads where the manager email matches your account</span>
          )}
        </div>
      </div>
      {error && (
        <p className="field-error" role="alert">
          {error}
        </p>
      )}
      <div className="table-wrap">
        <table className={`data-table all-apps-table${isAdmin ? "" : " all-apps-manager-view"}`}>
          <thead>
            <tr>
              {isAdmin ? <th>Source</th> : null}
              <th>Candidate</th>
              <th>Mobile</th>
              {isAdmin ? <th>Company</th> : null}
              <th>Place</th>
              {isAdmin ? <th>Recruiter</th> : null}
              {isAdmin ? <th>Manager</th> : null}
              <th>Status</th>
              <th>Partner</th>
              <th>Added</th>
              <th>Comment</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((row) => (
              <tr key={row.id}>
                {isAdmin ? (
                  <td data-label="Source">
                    <div>
                      {row.source === "sheet" ? "Sheet" : "GigKaro"}
                      {row.sheetName && <div className="muted">{row.sheetName}</div>}
                    </div>
                  </td>
                ) : null}
                <td data-label="Candidate" className="all-apps-candidate">
                  <div>
                    <strong>{row.name || "—"}</strong>
                    {row.jobTitle && <div className="muted">{row.jobTitle}</div>}
                    {row.mobile ? (
                      <a className="all-apps-mobile-link" href={`tel:${row.mobile}`}>
                        {row.mobile}
                      </a>
                    ) : null}
                    <div className="muted all-apps-place-line">
                      {[row.locality, row.city].filter(Boolean).join(", ") || "—"}
                    </div>
                    {row.createdAt ? (
                      <div className="muted all-apps-added-line">
                        {new Date(row.createdAt).toLocaleString("en-IN", {
                          day: "numeric",
                          month: "short",
                          year: "numeric",
                          hour: "2-digit",
                          minute: "2-digit",
                        })}
                      </div>
                    ) : null}
                  </div>
                </td>
                <td data-label="Mobile" className="all-apps-desktop-only">
                  {row.mobile ? (
                    <a href={`tel:${row.mobile}`}>{row.mobile}</a>
                  ) : (
                    "—"
                  )}
                </td>
                {isAdmin ? (
                  <td data-label="Company">
                    <div>{row.company || "—"}</div>
                  </td>
                ) : null}
                <td data-label="Place" className="all-apps-desktop-only">
                  {[row.locality, row.city].filter(Boolean).join(", ") || "—"}
                </td>
                {isAdmin ? (
                  <td data-label="Recruiter">
                    <div>{row.source === "sheet" ? row.recruiterName || "—" : "—"}</div>
                  </td>
                ) : null}
                {isAdmin ? (
                  <td data-label="Manager">
                    <div className="all-apps-manager">
                      {row.source === "sheet" ? row.managerEmail || "—" : "—"}
                    </div>
                  </td>
                ) : null}
                <td data-label="Status" className="all-apps-status">
                  {row.source === "sheet" ? (
                    <button
                      type="button"
                      className="button button-outline"
                      onClick={() => openStatusEditor(row)}
                    >
                      {row.followUpStatus || "Applied"}
                    </button>
                  ) : (
                    "—"
                  )}
                </td>
                <td data-label="Partner">
                  <PartnerChecksSummary
                    id={row.id}
                    name={row.name || "candidate"}
                    city={row.city}
                    status={row.partnerStatus}
                    detail={row.detail}
                    checks={row.checks}
                    canReassign={canReassignPartner}
                    vahanOptions={vahanOptions}
                    vahanCities={vahanCities}
                    onLoadVahanLists={loadVahanLists}
                    onReassign={(clientName, city) =>
                      reassignPartner(row.source, row.id, clientName, city)
                    }
                  />
                </td>
                <td data-label="Added" className="all-apps-desktop-only">
                  <div>
                    {row.createdAt
                      ? new Date(row.createdAt).toLocaleString("en-IN", {
                          day: "numeric",
                          month: "short",
                          year: "numeric",
                          hour: "2-digit",
                          minute: "2-digit",
                        })
                      : "—"}
                  </div>
                </td>
                <td
                  data-label="Comment"
                  className={`all-apps-comment${
                    row.source === "sheet" && !row.followUpComment
                      ? " all-apps-comment-empty"
                      : ""
                  }`}
                >
                  {row.source === "sheet" && row.followUpComment ? (
                    <div className="stack" style={{ gap: "0.35rem" }}>
                      <span>{row.followUpComment}</span>
                      <button
                        type="button"
                        className="text-link"
                        onClick={() => openStatusEditor(row)}
                      >
                        Edit comment
                      </button>
                    </div>
                  ) : row.source === "sheet" ? null : (
                    "—"
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <Dialog
        open={!!statusRow}
        onOpenChange={(open) => {
          if (open || statusSaving) return;
          setStatusRow(null);
          setStatusError("");
        }}
      >
        <DialogContent className="staff-user-dialog">
          <DialogTitle>Update status</DialogTitle>
          <DialogDescription>
            Set the outreach status for {statusRow?.name || "this candidate"}. Comment is
            required when status is Other.
          </DialogDescription>
          <form onSubmit={saveFollowUp} className="stack">
            <div className="form-field">
              <label htmlFor="follow-up-status">Status</label>
              <select
                id="follow-up-status"
                value={statusValue}
                onChange={(event) => setStatusValue(event.target.value)}
                required
              >
                {sheetFollowUpStatuses.map((status) => (
                  <option key={status} value={status}>
                    {status}
                  </option>
                ))}
              </select>
            </div>
            <div className="form-field">
              <label htmlFor="follow-up-comment">
                Comment{statusValue === "Other" ? " (required)" : ""}
              </label>
              <textarea
                id="follow-up-comment"
                value={statusComment}
                onChange={(event) => setStatusComment(event.target.value)}
                rows={4}
                placeholder="Add a note about this candidate"
                required={statusValue === "Other"}
              />
            </div>
            {statusError && (
              <p className="field-error" role="alert">
                {statusError}
              </p>
            )}
            <div className="row">
              <button
                type="button"
                className="button"
                disabled={statusSaving}
                onClick={() => {
                  setStatusRow(null);
                  setStatusError("");
                }}
              >
                Cancel
              </button>
              <button className="button button-primary" disabled={statusSaving}>
                {statusSaving ? "Saving…" : "Save status"}
              </button>
            </div>
          </form>
        </DialogContent>
      </Dialog>
      {!loading && !rows.length && !error && (
        <EmptyState
          title="No applications yet"
          description={
            isAdmin
              ? "GigKaro partner leads and rows from connected sheets show up here."
              : "Leads appear here when the manager email matches your account email."
          }
        />
      )}
      {total > pageSize && (
        <nav className="table-pager" aria-label="Application pages">
          <button
            type="button"
            className="button button-outline"
            disabled={page <= 1}
            onClick={() => setPage((current) => Math.max(1, current - 1))}
          >
            Previous
          </button>
          <span>
            {rangeStart}–{rangeEnd} of {total}
          </span>
          <button
            type="button"
            className="button button-outline"
            disabled={page >= pages}
            onClick={() => setPage((current) => current + 1)}
          >
            Next
          </button>
        </nav>
      )}
    </section>
  );
}

function statusChoices(role: string | undefined, current: string) {
  if (role !== "recruiter") return [...applicationStatuses];
  if (current === "Selected" || current === "Joined") return [current];
  if (current === "Applied") return [...recruiterStatusOptions];
  return ["Contacted", "Interview"];
}

function AdminApplications({ mode }: { mode: "applications" | "candidates" }) {
  const { user } = useAuth();
  const [rows, setRows] = useState<AdminApplication[]>([]);
  const [recruiters, setRecruiters] = useState<StaffAccount[]>([]);
  const [status, setStatus] = useState("");
  const [q, setQ] = useState("");
  const [debouncedQ, setDebouncedQ] = useState("");
  const [page, setPage] = useState(1);
  const [pages, setPages] = useState(1);
  const [total, setTotal] = useState(0);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [detail, setDetail] = useState<AdminApplication | null>(null);
  const [vahanOptions, setVahanOptions] = useState<string[]>([]);
  const [vahanCities, setVahanCities] = useState<string[]>([]);
  const canAssign = user?.role === "admin" || isManagerRole(user?.role);
  const canReassignPartner = user?.role === "admin";
  const pageSize = 20;

  useEffect(() => {
    const timer = window.setTimeout(() => {
      setDebouncedQ(q.trim());
      setPage(1);
    }, 300);
    return () => window.clearTimeout(timer);
  }, [q]);

  async function load(nextPage = page) {
    try {
      const params = new URLSearchParams({
        page: String(nextPage),
        limit: String(pageSize),
      });
      if (status) params.set("status", status);
      if (debouncedQ) params.set("q", debouncedQ);
      const data = await api<{
        applications: AdminApplication[];
        page: number;
        pages: number;
        total: number;
      }>(`/admin/applications?${params.toString()}`);
      setRows(data.applications);
      setPages(data.pages);
      setTotal(data.total);
      if (data.page !== nextPage) setPage(data.page);
      setError("");
    } catch (err) {
      setError(
        err instanceof ApiError
          ? err.message
          : "Could not load applications.",
      );
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    setLoading(true);
    void load(page);
  }, [status, page, debouncedQ]);

  const rowsRef = useRef(rows);
  rowsRef.current = rows;
  useEffect(() => {
    const timer = window.setInterval(() => {
      const pending = rowsRef.current.some(
        (row) =>
          row.partnerCheck?.status === "queued" ||
          row.partnerCheck?.status === "waiting" ||
          row.partnerChecks?.some(
            (item) => item.status === "queued" || item.status === "waiting",
          ),
      );
      if (pending) void load(page);
    }, 30000);
    return () => window.clearInterval(timer);
  }, [status, page, debouncedQ]);

  useEffect(() => {
    if (!canAssign) return;
    api<{ users: StaffAccount[] }>("/admin/staff?role=recruiter")
      .then((data) => setRecruiters(data.users))
      .catch(() => setRecruiters([]));
  }, [canAssign]);

  async function loadVahanLists() {
    const data = await api<{ options: string[]; cities?: string[] }>(
      "/admin/check-companies",
      { cache: "no-store" },
    );
    setVahanOptions(data.options || []);
    setVahanCities(Array.isArray(data.cities) ? data.cities.map(String) : []);
  }

  useEffect(() => {
    if (!canReassignPartner) return;
    void loadVahanLists().catch(() => {
      setVahanOptions([]);
      setVahanCities([]);
    });
  }, [canReassignPartner]);

  async function reassignPartner(id: string, clientName: string, city: string) {
    try {
      await api(`/admin/applications/${id}/partner/reassign`, {
        method: "POST",
        body: JSON.stringify({ clientName, city }),
      });
      await load(page);
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not reassign the partner.");
      throw err;
    }
  }
  async function updateApplication(
    id: string,
    body: { status?: string; assignedTo?: string | null },
  ) {
    try {
      await api(`/admin/applications/${id}`, {
        method: "PATCH",
        body: JSON.stringify(body),
      });
      await load(page);
    } catch (err) {
      setError(
        err instanceof ApiError
          ? err.message
          : "Could not update application.",
      );
    }
  }

  const rangeStart = total === 0 ? 0 : (page - 1) * pageSize + 1;
  const rangeEnd = Math.min(page * pageSize, total);

  if (loading && !rows.length) {
    return <AdminTableShimmer rows={8} />;
  }

  return (
    <section className="panel stack">
      <div className="admin-panel-toolbar">
        <h2>{mode === "candidates" ? "Candidates" : "Applications"}</h2>
        <div className="admin-panel-toolbar-actions">
          <label className="admin-search">
            <Search size={16} aria-hidden />
            <input
              type="search"
              placeholder="Search..."
              value={q}
              onChange={(e) => setQ(e.target.value)}
              aria-label="Search by name or mobile"
            />
          </label>
          <select
            className="admin-toolbar-select"
            value={status}
            onChange={(e) => {
              setStatus(e.target.value);
              setPage(1);
            }}
          >
            <option value="">All stages</option>
            {applicationStatuses.map((s) => (
              <option key={s} value={s}>
                {s}
              </option>
            ))}
          </select>
        </div>
      </div>
      {error && (
        <p className="field-error" role="alert">
          {error}
        </p>
      )}
      <div className="table-wrap">
        <table className="data-table">
          <thead>
            <tr>
              <th>Candidate</th>
              <th>Mobile</th>
              <th>Job</th>
              <th>{mode === "candidates" ? "Joining" : "Applied"}</th>
              {canAssign && <th>Recruiter</th>}
              <th>Partner</th>
              <th>Status</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((a) => {
              const fromSheet = a.source === "sheet" || a.id.startsWith("sheet:");
              const choices = statusChoices(user?.role, a.status);
              const locked =
                fromSheet ||
                (choices.length === 1 && choices[0] === a.status && user?.role === "recruiter");
              const companyRecruiters = recruiters.filter((recruiter) =>
                a.job?.companyId
                  ? (recruiter.companyKeys || []).includes(a.job.companyId)
                  : true,
              );
              const assigneeOptions =
                a.assignedTo &&
                !companyRecruiters.some((recruiter) => recruiter.id === a.assignedTo?.id)
                  ? [
                      ...companyRecruiters,
                      {
                        id: a.assignedTo.id,
                        name: a.assignedTo.name,
                        email: a.assignedTo.email,
                        role: "recruiter",
                      },
                    ]
                  : companyRecruiters;
              return (
                <tr key={a.id}>
                  <td data-label="Candidate">
                    <button
                      type="button"
                      className="candidate-name-button"
                      onClick={() => setDetail(a)}
                    >
                      <strong>{a.name}</strong>
                    </button>
                    <div className="muted">
                      {a.location
                        ? a.pincode
                          ? `${a.location} (${a.pincode})`
                          : a.location
                        : a.pincode}
                    </div>
                    {(fromSheet || attributionLabel(a.attribution)) && (
                      <div
                        className="muted application-source"
                        title={
                          fromSheet
                            ? a.sheetName || "Google Sheet"
                            : attributionTitle(a.attribution)
                        }
                      >
                        Source:{" "}
                        {fromSheet
                          ? a.sheetName
                            ? `Sheet · ${a.sheetName}`
                            : "Sheet"
                          : attributionLabel(a.attribution)}
                      </div>
                    )}
                  </td>
                  <td data-label="Mobile">{a.mobile || "—"}</td>
                  <td data-label="Job">
                    {a.job ? (
                      <Link href={jobHref(a.job)}>{a.job.title}</Link>
                    ) : fromSheet ? (
                      <span className="muted">{a.sheetName || "Sheet"}</span>
                    ) : (
                      "—"
                    )}
                  </td>
                  <td data-label={mode === "candidates" ? "Joining" : "Applied"}>
                    {mode === "candidates"
                      ? a.joining || "—"
                      : new Date(a.createdAt).toLocaleString("en-IN", {
                          day: "numeric",
                          month: "numeric",
                          year: "numeric",
                          hour: "2-digit",
                          minute: "2-digit",
                        })}
                  </td>
                  {canAssign && (
                    <td data-label="Recruiter">
                      {fromSheet ? (
                        <span>{a.assignedTo?.name || a.recruiterName || "—"}</span>
                      ) : (
                        <>
                          <select
                            value={a.assignedTo?.id || ""}
                            onChange={(e) =>
                              updateApplication(a.id, {
                                assignedTo: e.target.value || null,
                              })
                            }
                          >
                            <option value="">Unassigned</option>
                            {assigneeOptions.map((recruiter) => (
                              <option key={recruiter.id} value={recruiter.id}>
                                {recruiter.name || recruiter.email}
                              </option>
                            ))}
                          </select>
                          {!assigneeOptions.length && (
                            <div className="muted">
                              {isManagerRole(user?.role)
                                ? "No recruiter on your team covers this company yet."
                                : "No recruiter covers this company yet."}
                            </div>
                          )}
                        </>
                      )}
                    </td>
                  )}
                  <td data-label="Partner">
                    <PartnerCell
                      application={a}
                      canFix={canReassignPartner && !fromSheet}
                      vahanOptions={vahanOptions}
                      vahanCities={vahanCities}
                      onLoadVahanLists={loadVahanLists}
                      onReassign={reassignPartner}
                    />
                  </td>
                  <td data-label="Status">
                    {locked ? (
                      <span>{fromSheet ? "Sheet lead" : a.status}</span>
                    ) : (
                      <select
                        value={a.status}
                        onChange={(e) =>
                          updateApplication(a.id, { status: e.target.value })
                        }
                      >
                        {choices.map((s) => (
                          <option key={s} value={s}>
                            {s}
                          </option>
                        ))}
                      </select>
                    )}
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>
      {!rows.length && !error && (
        <EmptyState
          title="No applications yet"
          description={
            user?.role === "recruiter"
              ? "You see unassigned applications for your manager's companies, applications assigned to you, and sheet rows with your name."
              : isManagerRole(user?.role)
                ? "You see applications for your companies, every application your recruiters can work, and sheet rows named to your recruiters."
                : "When candidates apply, their pipeline appears here."
          }
        />
      )}
      {total > pageSize && (
        <nav className="table-pager" aria-label="Application pages">
          <button
            type="button"
            className="button button-outline"
            disabled={page <= 1}
            onClick={() => setPage((current) => Math.max(1, current - 1))}
          >
            Previous
          </button>
          <span>
            {rangeStart}–{rangeEnd} of {total}
          </span>
          <button
            type="button"
            className="button button-outline"
            disabled={page >= pages}
            onClick={() => setPage((current) => current + 1)}
          >
            Next
          </button>
        </nav>
      )}
      <Dialog open={Boolean(detail)} onOpenChange={(open) => !open && setDetail(null)}>
        <DialogContent className="staff-user-dialog application-detail-dialog">
          <DialogTitle>{detail?.name || "Candidate"}</DialogTitle>
          <DialogDescription>
            Full application details for this candidate.
          </DialogDescription>
          {detail && (
            <div className="application-detail-grid">
              {[
                ["Name", detail.name],
                ["Mobile", detail.mobile || "—"],
                ["Gender", detail.gender || "—"],
                [
                  "Location",
                  detail.location
                    ? `${detail.location} (${detail.pincode})`
                    : detail.pincode || "—",
                ],
              ].map(([label, value]) => (
                <div key={label}>
                  <span>{label}</span>
                  <strong>{value}</strong>
                </div>
              ))}
              <div className="application-detail-pair application-detail-triple">
                {[
                  ["Bike", detail.bike || "—"],
                  ["Licence", detail.licence || "—"],
                  ["PAN card", detail.pan || "—"],
                ].map(([label, value]) => {
                  const tone = yesNoTone(value);
                  return (
                    <div key={label}>
                      <span>{label}</span>
                      <strong className={tone ? `yes-no-pill ${tone}` : undefined}>
                        {value}
                      </strong>
                    </div>
                  );
                })}
              </div>
              {[
                ["Joining", detail.joining || "—"],
                ["Status", detail.status],
                [
                  "Applied",
                  new Date(detail.createdAt).toLocaleString("en-IN", {
                    day: "numeric",
                    month: "short",
                    year: "numeric",
                    hour: "2-digit",
                    minute: "2-digit",
                  }),
                ],
                [
                  "Source",
                  attributionLabel(detail.attribution) || "Direct / unknown",
                ],
                [
                  "Campaign",
                  detail.attribution?.utmCampaign ||
                    detail.attribution?.campaign ||
                    "—",
                ],
                ["Job", detail.job?.title || "—"],
                ["Company", detail.job?.company || "—"],
                [
                  "Recruiter",
                  detail.assignedTo
                    ? detail.assignedTo.name || detail.assignedTo.email
                    : "Unassigned",
                ],
              ].map(([label, value]) => (
                <div key={label}>
                  <span>{label}</span>
                  <strong title={label === "Source" ? attributionTitle(detail.attribution) : undefined}>
                    {value}
                  </strong>
                </div>
              ))}
              <div className="application-detail-partners">
                <span>Partner checks</span>
                {detail.partnerChecks?.length ? (
                  <ul className="partner-checks">
                    {detail.partnerChecks.map((item, index) => (
                      <li key={`${item.priority}-${item.company}`}>
                        <PartnerCheckLine
                          index={index}
                          company={item.company}
                          status={item.status}
                          submitStatus={item.submitStatus}
                        />
                      </li>
                    ))}
                  </ul>
                ) : detail.partnerCheck ? (
                  <PartnerCheckLine
                    company={detail.partnerCheck.clientName}
                    status={detail.partnerCheck.status}
                  />
                ) : (
                  <strong>—</strong>
                )}
              </div>
              {detail.job ? (
                <div className="application-detail-actions">
                  <Link className="button button-outline" href={jobHref(detail.job)}>
                    Open job
                  </Link>
                </div>
              ) : null}
            </div>
          )}
        </DialogContent>
      </Dialog>
    </section>
  );
}

function PartnerCell({
  application,
  canFix,
  vahanOptions,
  vahanCities,
  onLoadVahanLists,
  onReassign,
}: {
  application: AdminApplication;
  canFix: boolean;
  vahanOptions: string[];
  vahanCities: string[];
  onLoadVahanLists: () => Promise<void>;
  onReassign: (id: string, clientName: string, city: string) => Promise<void>;
}) {
  const [open, setOpen] = useState(false);
  const [reassignOpen, setReassignOpen] = useState(false);
  const [clientName, setClientName] = useState("");
  const [reassignCity, setReassignCity] = useState("");
  const [reassigning, setReassigning] = useState(false);
  const [loadingLists, setLoadingLists] = useState(false);
  const checks = application.partnerChecks || [];
  const check = application.partnerCheck;
  const defaultReassignCity =
    application.job?.city || application.location || vahanCities[0] || "";

  useEffect(() => {
    setOpen(false);
  }, [application.id]);

  async function openReassign() {
    setClientName(
      check?.clientName || checks[0]?.company || vahanOptions[0] || "",
    );
    setReassignCity(
      vahanCities.includes(defaultReassignCity)
        ? defaultReassignCity
        : vahanCities[0] || "",
    );
    setReassignOpen(true);
    setLoadingLists(true);
    try {
      await onLoadVahanLists();
    } catch {
      // Parent surfaces the error toast/state.
    } finally {
      setLoadingLists(false);
    }
  }

  useEffect(() => {
    if (!reassignOpen) return;
    if (!reassignCity && vahanCities.length) {
      setReassignCity(
        vahanCities.includes(defaultReassignCity)
          ? defaultReassignCity
          : vahanCities[0],
      );
    }
    if (!clientName && vahanOptions.length) {
      setClientName(
        check?.clientName || checks[0]?.company || vahanOptions[0] || "",
      );
    }
  }, [
    reassignOpen,
    reassignCity,
    clientName,
    vahanCities,
    vahanOptions,
    defaultReassignCity,
    check?.clientName,
    checks,
  ]);

  const summaryStatus = checks[0]?.status || check?.status || "";
  const hasPartner = Boolean(check || checks.length);
  if (!hasPartner && !canFix) return <>—</>;
  return (
    <div className="partner-cell">
      {hasPartner ? (
        <div className="partner-cell-summary">
          <div className="partner-cell-main">
            <PartnerCheckLine
              index={0}
              company={checks[0]?.company || check?.clientName}
              status={summaryStatus}
              submitStatus={checks[0]?.submitStatus}
            />
          </div>
          <div className="partner-cell-actions">
            {canFix && (
              <button
                type="button"
                className="partner-reassign-trigger"
                onClick={() => void openReassign()}
              >
                Reassign
              </button>
            )}
          </div>
        </div>
      ) : (
        <div className="partner-cell-summary">
          <span className="muted">No partner check</span>
          {canFix && (
            <div className="partner-cell-actions">
              <button
                type="button"
                className="partner-reassign-trigger"
                onClick={() => void openReassign()}
              >
                Reassign
              </button>
            </div>
          )}
        </div>
      )}
      {checks.length > 1 && (
        <button
          type="button"
          className={`partner-checks-toggle${open ? " is-open" : ""}`}
          aria-expanded={open}
          onClick={() => setOpen((value) => !value)}
        >
          {open ? "Hide companies" : `Show all ${checks.length} companies`}
          <ChevronDown size={14} aria-hidden />
        </button>
      )}
      {open && checks.length > 1 ? (
        <ul className="partner-checks">
          {checks.slice(1).map((item, index) => (
            <li key={`${item.priority}-${item.company}`}>
              <PartnerCheckLine
                index={index + 1}
                company={item.company}
                status={item.status}
                submitStatus={item.submitStatus}
              />
            </li>
          ))}
        </ul>
      ) : null}
      {canFix && (
        <Dialog
          open={reassignOpen}
          onOpenChange={(next) => {
            if (!reassigning) setReassignOpen(next);
          }}
        >
          <DialogContent
            className="staff-user-dialog partner-reassign-dialog"
            onPointerDownOutside={(event) => {
              if (
                (event.target as HTMLElement | null)?.closest?.(
                  "[data-searchable-select-menu]",
                )
              ) {
                event.preventDefault();
              }
            }}
            onInteractOutside={(event) => {
              if (
                (event.target as HTMLElement | null)?.closest?.(
                  "[data-searchable-select-menu]",
                )
              ) {
                event.preventDefault();
              }
            }}
            onFocusOutside={(event) => {
              if (
                (event.target as HTMLElement | null)?.closest?.(
                  "[data-searchable-select-menu]",
                )
              ) {
                event.preventDefault();
              }
            }}
          >
            <DialogTitle>Reassign partner</DialogTitle>
            <DialogDescription>
              Choose a Vahan company and location to check {application.name} against.
            </DialogDescription>
            <form
              className="stack"
              onSubmit={async (event) => {
                event.preventDefault();
                if (!clientName || !reassignCity) return;
                setReassigning(true);
                try {
                  await onReassign(application.id, clientName, reassignCity);
                  setReassignOpen(false);
                } finally {
                  setReassigning(false);
                }
              }}
            >
              <div className="stack">
                <span>Vahan company</span>
                <SearchableSelect
                  id={`reassign-${application.id}`}
                  required
                  portal={false}
                  value={clientName}
                  placeholder="Select Vahan company"
                  searchPlaceholder="Search Vahan companies…"
                  options={vahanOptions.map((name) => ({
                    value: name,
                    label: name,
                  }))}
                  onChange={setClientName}
                />
              </div>
              <div className="stack">
                <span>Location</span>
                <SearchableSelect
                  id={`reassign-city-${application.id}`}
                  required
                  portal={false}
                  disabled={loadingLists && !vahanCities.length}
                  value={reassignCity}
                  placeholder={
                    loadingLists && !vahanCities.length
                      ? "Loading Vahan cities…"
                      : "Select Vahan city"
                  }
                  searchPlaceholder="Search locations…"
                  options={vahanCities.map((name) => ({
                    value: name,
                    label: name,
                  }))}
                  onChange={setReassignCity}
                />
                {!loadingLists && !vahanCities.length && (
                  <p className="field-error" role="alert">
                    Could not load Vahan cities. Close and try again.
                  </p>
                )}
              </div>
              <div className="row">
                <button
                  type="button"
                  className="button button-outline"
                  onClick={() => setReassignOpen(false)}
                  disabled={reassigning}
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="button button-primary"
                  disabled={reassigning || !clientName || !reassignCity}
                >
                  {reassigning ? "Reassigning…" : "Reassign"}
                </button>
              </div>
            </form>
          </DialogContent>
        </Dialog>
      )}
    </div>
  );
}

type PartnerSheet = {
  id: string;
  name: string;
  spreadsheetId: string;
  tab: string;
  columns: {
    name: string;
    phone: string;
    city: string;
    company: string;
    locality: string;
    recruiter: string;
    manager: string;
  };
  matchColumn: string;
  matchValues: string[];
  skipExistingRows: boolean;
  active: boolean;
  lastError: string;
  lastSyncedAt: string | null;
  rowsSeen: number;
  sheetsConfigured: boolean;
};

const sheetFields = [
  ["name", "Candidate name"],
  ["phone", "Mobile"],
  ["city", "City"],
  ["company", "Partner company"],
  ["locality", "Locality"],
  ["recruiter", "Recruiter name"],
  ["manager", "Manager email"],
] as const;

function sheetProblem(
  message: string,
  access: "viewer" | "editor" = "viewer",
): { text: string; href?: string } {
  const link = message.match(/https:\/\/console\.(?:developers|cloud)\.google\.com\/\S+/)?.[0];
  if (/has not been used|it is disabled|turned off for this Google project/i.test(message)) {
    return {
      text: "Google Sheets is turned off for this Google project. Enable it, wait a minute, then sync again.",
      href: link || "https://console.cloud.google.com/apis/library/sheets.googleapis.com",
    };
  }
  if (/cannot open that sheet|permission|forbidden|editor for output/i.test(message)) {
    if (/editor for output|as an editor/i.test(message) || access === "editor") {
      return {
        text: "This account cannot write that sheet. Share it with the storage service account as an editor.",
      };
    }
    return {
      text: "This account cannot open that sheet. Share it with the storage service account as a viewer.",
    };
  }
  return { text: message.length > 180 ? `${message.slice(0, 177)}…` : message };
}

const defaultSheetColumns = {
  name: "Name",
  phone: "Phone",
  city: "City",
  company: "Company",
  locality: "Locality",
  recruiter: "Recruiter",
  manager: "Manager email",
};

function parseMatchValues(text: string) {
  return [...new Set(text.split(/[\n,]+/).map((value) => value.trim()).filter(Boolean))];
}

type LeadSheet = {
  id: string;
  name: string;
  spreadsheetId: string;
  tab: string;
  columns: {
    name: string;
    phone: string;
    city: string;
    source: string;
    manager: string;
  };
  lastError: string;
  lastSyncedAt: string | null;
  rowsSeen: number;
  rowsImported: number;
};

const defaultLeadSheetColumns = {
  name: "Name",
  phone: "Number",
  city: "location",
  source: "Source",
  manager: "Manager email",
};

const leadSheetFields = [
  ["name", "Candidate name"],
  ["phone", "Mobile"],
  ["city", "City"],
  ["source", "Source"],
  ["manager", "Manager email"],
] as const;

function LeadSheets() {
  const [sheets, setSheets] = useState<LeadSheet[]>([]);
  const [configured, setConfigured] = useState(true);
  const [name, setName] = useState("");
  const [spreadsheetId, setSpreadsheetId] = useState("");
  const [tab, setTab] = useState("Sheet1");
  const [columns, setColumns] = useState(defaultLeadSheetColumns);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [addOpen, setAddOpen] = useState(false);
  const [pendingRemove, setPendingRemove] = useState<LeadSheet | null>(null);
  const [removing, setRemoving] = useState(false);
  const [syncingId, setSyncingId] = useState("");
  const [error, setError] = useState("");
  const [saving, setSaving] = useState(false);

  async function load() {
    try {
      const data = await api<{
        sheetsConfigured: boolean;
        sheets: LeadSheet[];
      }>("/admin/lead-sheets");
      setSheets(data.sheets);
      setConfigured(data.sheetsConfigured);
      setError("");
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not load sheets.");
    }
  }

  useEffect(() => {
    void load();
  }, []);

  function resetSheetForm() {
    setName("");
    setSpreadsheetId("");
    setTab("Sheet1");
    setColumns(defaultLeadSheetColumns);
    setEditingId(null);
  }

  function openAddSheet() {
    resetSheetForm();
    setError("");
    setAddOpen(true);
  }

  function openEditSheet(sheet: LeadSheet) {
    setEditingId(sheet.id);
    setName(sheet.name);
    setSpreadsheetId(sheet.spreadsheetId);
    setTab(sheet.tab);
    setColumns({ ...defaultLeadSheetColumns, ...sheet.columns });
    setError("");
    setAddOpen(true);
  }

  async function saveSheet(event: React.FormEvent) {
    event.preventDefault();
    setSaving(true);
    setError("");
    try {
      await api(editingId ? `/admin/lead-sheets/${editingId}` : "/admin/lead-sheets", {
        method: editingId ? "PATCH" : "POST",
        body: JSON.stringify({ name, spreadsheetId, tab, columns }),
      });
      resetSheetForm();
      setAddOpen(false);
      await load();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not save that sheet.");
    } finally {
      setSaving(false);
    }
  }

  async function syncSheet(id: string) {
    setError("");
    setSyncingId(id);
    try {
      await api(`/admin/lead-sheets/${id}/sync`, { method: "POST" });
      await load();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not sync that sheet.");
      await load();
    } finally {
      setSyncingId("");
    }
  }

  async function removeSheet() {
    if (!pendingRemove) return;
    setRemoving(true);
    setError("");
    try {
      await api(`/admin/lead-sheets/${pendingRemove.id}`, { method: "DELETE" });
      setPendingRemove(null);
      await load();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not remove that sheet.");
    } finally {
      setRemoving(false);
    }
  }

  return (
    <section className="panel stack">
      <div className="row spread">
        <h2>Sheets</h2>
        <button type="button" className="button button-primary" onClick={openAddSheet}>
          Add sheet
        </button>
      </div>
      <p className="muted">
        Each sheet row is stored once. 10 rows become 10 records.
      </p>
      {!configured && (
        <p className="field-error" role="alert">
          Google Sheets is not configured on the API yet.
        </p>
      )}
      {error && !addOpen && !pendingRemove && (
        <p className="field-error" role="alert">
          {error}
        </p>
      )}
      {sheets.map((sheet) => {
        const problem = sheet.lastError ? sheetProblem(sheet.lastError) : null;
        return (
          <div key={sheet.id} className="sheet-source">
            <div className="sheet-source-copy">
              <strong>{sheet.name}</strong>
              <div className="muted">
                {sheet.tab}
                {` · ${sheet.rowsImported} imported`}
                {sheet.rowsSeen ? ` · ${sheet.rowsSeen} rows` : ""}
              </div>
              <div className="muted">
                {leadSheetFields
                  .map(([key, label]) => `${label}: ${sheet.columns?.[key] || defaultLeadSheetColumns[key]}`)
                  .join(" · ")}
              </div>
              {problem && (
                <p className="field-error" role="alert">
                  {problem.text}{" "}
                  {problem.href && (
                    <a href={problem.href} target="_blank" rel="noreferrer">
                      Enable Google Sheets
                    </a>
                  )}
                </p>
              )}
            </div>
            <div className="sheet-source-actions">
              <button
                type="button"
                className="button button-outline"
                aria-label={`Edit ${sheet.name}`}
                title="Edit"
                onClick={() => openEditSheet(sheet)}
              >
                <Pencil size={16} />
              </button>
              <button
                type="button"
                className="button button-outline"
                aria-label={syncingId === sheet.id ? `Syncing ${sheet.name}` : `Sync ${sheet.name}`}
                title={syncingId === sheet.id ? "Syncing…" : "Sync"}
                disabled={syncingId === sheet.id}
                onClick={() => void syncSheet(sheet.id)}
              >
                <RefreshCw size={16} className={syncingId === sheet.id ? "sheet-source-spin" : undefined} />
              </button>
              <button
                type="button"
                className="button sheet-source-remove"
                aria-label={`Remove ${sheet.name}`}
                title="Remove"
                onClick={() => setPendingRemove(sheet)}
              >
                <Trash2 size={16} />
              </button>
            </div>
          </div>
        );
      })}
      {!sheets.length && !error && (
        <EmptyState
          title="No sheets yet"
          description="Add a Google Sheet to import each row as one record."
        />
      )}
      <Dialog
        open={addOpen}
        onOpenChange={(open) => {
          setAddOpen(open);
          if (!open) {
            setError("");
            setEditingId(null);
          }
        }}
      >
        <DialogContent className="staff-user-dialog">
          <DialogTitle>{editingId ? "Edit sheet" : "Add a sheet"}</DialogTitle>
          <DialogDescription>
            The first row is the header. Each later row is stored as one record.
            Put the manager&apos;s login email in the Manager email column.
          </DialogDescription>
          <form onSubmit={saveSheet} className="stack">
            <div className="form-field">
              <label htmlFor="lead-sheet-label">Sheet label</label>
              <input
                id="lead-sheet-label"
                value={name}
                onChange={(event) => setName(event.target.value)}
                required
              />
            </div>
            <div className="form-field">
              <label htmlFor="lead-sheet-id">Spreadsheet id</label>
              <input
                id="lead-sheet-id"
                value={spreadsheetId}
                onChange={(event) => setSpreadsheetId(event.target.value)}
                required
              />
            </div>
            <div className="form-field">
              <label htmlFor="lead-sheet-tab">Tab name</label>
              <input
                id="lead-sheet-tab"
                value={tab}
                onChange={(event) => setTab(event.target.value)}
                required
              />
            </div>
            {leadSheetFields.map(([key, label]) => (
              <div className="form-field" key={key}>
                <label htmlFor={`lead-sheet-col-${key}`}>{label}</label>
                <input
                  id={`lead-sheet-col-${key}`}
                  value={columns[key]}
                  onChange={(event) =>
                    setColumns((current) => ({ ...current, [key]: event.target.value }))
                  }
                  required
                />
              </div>
            ))}
            {error && addOpen && (
              <p className="field-error" role="alert">
                {error}
              </p>
            )}
            <button className="button button-primary" disabled={saving}>
              {saving ? "Saving…" : editingId ? "Save sheet" : "Add sheet"}
            </button>
          </form>
        </DialogContent>
      </Dialog>
      <Dialog
        open={!!pendingRemove}
        onOpenChange={(open) => {
          if (open || removing) return;
          setPendingRemove(null);
          setError("");
        }}
      >
        <DialogContent className="staff-user-dialog">
          <DialogTitle>Remove this sheet?</DialogTitle>
          <DialogDescription>
            {pendingRemove?.name} will stop syncing, and its imported rows will be removed.
          </DialogDescription>
          {error && pendingRemove && (
            <p className="field-error" role="alert">
              {error}
            </p>
          )}
          <div className="row">
            <button
              type="button"
              className="button"
              disabled={removing}
              onClick={() => {
                setPendingRemove(null);
                setError("");
              }}
            >
              Cancel
            </button>
            <button
              type="button"
              className="button button-primary"
              disabled={removing}
              onClick={() => void removeSheet()}
            >
              {removing ? "Removing…" : "Remove"}
            </button>
          </div>
        </DialogContent>
      </Dialog>
    </section>
  );
}

function PartnerSheets() {
  const [sheets, setSheets] = useState<PartnerSheet[]>([]);
  const [configured, setConfigured] = useState(true);
  const [name, setName] = useState("");
  const [spreadsheetId, setSpreadsheetId] = useState("");
  const [tab, setTab] = useState("Sheet1");
  const [columns, setColumns] = useState(defaultSheetColumns);
  const [matchColumn, setMatchColumn] = useState("");
  const [matchValues, setMatchValues] = useState("");
  const [editingId, setEditingId] = useState<string | null>(null);
  const [addOpen, setAddOpen] = useState(false);
  const [pendingRemove, setPendingRemove] = useState<PartnerSheet | null>(null);
  const [removing, setRemoving] = useState(false);
  const [syncingId, setSyncingId] = useState("");
  const [error, setError] = useState("");
  const [saving, setSaving] = useState(false);

  async function load() {
    try {
      const data = await api<{ sheetsConfigured: boolean; sheets: PartnerSheet[] }>(
        "/admin/partner-sheets",
      );
      setSheets(data.sheets);
      setConfigured(data.sheetsConfigured);
      setError("");
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not load sheets.");
    }
  }

  useEffect(() => {
    void load();
  }, []);

  function resetSheetForm() {
    setName("");
    setSpreadsheetId("");
    setTab("Sheet1");
    setColumns(defaultSheetColumns);
    setMatchColumn("");
    setMatchValues("");
    setEditingId(null);
  }

  function openAddSheet() {
    resetSheetForm();
    setError("");
    setAddOpen(true);
  }

  function openEditSheet(sheet: PartnerSheet) {
    setEditingId(sheet.id);
    setName(sheet.name);
    setSpreadsheetId(sheet.spreadsheetId);
    setTab(sheet.tab);
    setColumns({ ...defaultSheetColumns, ...sheet.columns });
    setMatchColumn(sheet.matchColumn || "");
    setMatchValues((sheet.matchValues || []).join("\n"));
    setError("");
    setAddOpen(true);
  }

  async function saveSheet(event: React.FormEvent) {
    event.preventDefault();
    setSaving(true);
    setError("");
    const body = {
      name,
      spreadsheetId,
      tab,
      columns,
      matchColumn: matchColumn.trim(),
      matchValues: matchColumn.trim() ? parseMatchValues(matchValues) : [],
    };
    try {
      await api(editingId ? `/admin/partner-sheets/${editingId}` : "/admin/partner-sheets", {
        method: editingId ? "PATCH" : "POST",
        body: JSON.stringify(body),
      });
      resetSheetForm();
      setAddOpen(false);
      await load();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not save that sheet.");
    } finally {
      setSaving(false);
    }
  }

  async function syncSheet(id: string) {
    setError("");
    setSyncingId(id);
    try {
      await api(`/admin/partner-sheets/${id}/sync`, { method: "POST" });
      await load();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not sync that sheet.");
      await load();
    } finally {
      setSyncingId("");
    }
  }

  async function removeSheet() {
    if (!pendingRemove) return;
    setRemoving(true);
    setError("");
    try {
      await api(`/admin/partner-sheets/${pendingRemove.id}`, { method: "DELETE" });
      setPendingRemove(null);
      await load();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not remove that sheet.");
    } finally {
      setRemoving(false);
    }
  }

  return (
    <section className="panel stack">
      <div className="row spread">
        <h2>Vahan sheets</h2>
        <button type="button" className="button button-primary" onClick={openAddSheet}>
          Add sheet
        </button>
      </div>
      <p className="muted">
        Share each sheet with the storage service account, then add it here.
      </p>
      {!configured && (
        <p className="field-error" role="alert">
          Google Sheets is not configured on the API yet.
        </p>
      )}
      {error && !addOpen && !pendingRemove && (
        <p className="field-error" role="alert">
          {error}
        </p>
      )}
      {sheets.map((sheet) => {
        const problem = sheet.lastError ? sheetProblem(sheet.lastError) : null;
        return (
          <div key={sheet.id} className="sheet-source">
            <div className="sheet-source-copy">
              <strong>{sheet.name}</strong>
              <div className="muted">
                {sheet.tab}
                {sheet.rowsSeen ? ` · ${sheet.rowsSeen} rows` : ""}
              </div>
              <div className="muted">
                {sheetFields
                  .map(([key, label]) => `${label}: ${sheet.columns?.[key] || defaultSheetColumns[key]}`)
                  .join(" · ")}
              </div>
              <div className="muted">
                {sheet.matchColumn && sheet.matchValues?.length
                  ? `Only ${sheet.matchColumn}: ${sheet.matchValues.join(", ")}`
                  : "Every row is imported"}
              </div>
              {sheet.skipExistingRows && (
                <div className="muted">Rows already in the sheet when it was added are not imported.</div>
              )}
              {problem && (
                <p className="field-error" role="alert">
                  {problem.text}{" "}
                  {problem.href && (
                    <a href={problem.href} target="_blank" rel="noreferrer">
                      Enable Google Sheets
                    </a>
                  )}
                </p>
              )}
            </div>
            <div className="sheet-source-actions">
              <button
                type="button"
                className="button button-outline"
                aria-label={`Edit ${sheet.name}`}
                title="Edit"
                onClick={() => openEditSheet(sheet)}
              >
                <Pencil size={16} />
              </button>
              <button
                type="button"
                className="button button-outline"
                aria-label={syncingId === sheet.id ? `Syncing ${sheet.name}` : `Sync ${sheet.name}`}
                title={syncingId === sheet.id ? "Syncing…" : "Sync"}
                disabled={syncingId === sheet.id}
                onClick={() => void syncSheet(sheet.id)}
              >
                <RefreshCw size={16} className={syncingId === sheet.id ? "sheet-source-spin" : undefined} />
              </button>
              <button
                type="button"
                className="button sheet-source-remove"
                aria-label={`Remove ${sheet.name}`}
                title="Remove"
                onClick={() => setPendingRemove(sheet)}
              >
                <Trash2 size={16} />
              </button>
            </div>
          </div>
        );
      })}
      {!sheets.length && !error && (
        <EmptyState
          title="No sheets yet"
          description="Add a Google Sheet to check those rows with the partner companies."
        />
      )}
      <Dialog
        open={addOpen}
        onOpenChange={(open) => {
          setAddOpen(open);
          if (!open) {
            setError("");
            setEditingId(null);
          }
        }}
      >
        <DialogContent className="staff-user-dialog">
          <DialogTitle>{editingId ? "Edit sheet" : "Add a sheet"}</DialogTitle>
          <DialogDescription>
            The first row is the header. Enter the header name from that sheet for each field.
            Put each recruiter&apos;s account name in the Recruiter column. Put the hiring
            manager&apos;s login email in the Manager email column so that row appears on their All
            applications tab (and for recruiters under that manager).
            {editingId
              ? " Set a match column and the allowed values to send only those sheet rows to All applications."
              : " Rows already in the sheet stay out. Only rows added after you connect it are imported."}
          </DialogDescription>
          <form onSubmit={saveSheet} className="stack">
            <div className="form-field">
              <label htmlFor="sheet-label">Sheet label</label>
              <input
                id="sheet-label"
                value={name}
                onChange={(event) => setName(event.target.value)}
                required
              />
            </div>
            <div className="form-field">
              <label htmlFor="sheet-id">Spreadsheet id</label>
              <input
                id="sheet-id"
                value={spreadsheetId}
                onChange={(event) => setSpreadsheetId(event.target.value)}
                required
              />
            </div>
            <div className="form-field">
              <label htmlFor="sheet-tab">Tab name</label>
              <input
                id="sheet-tab"
                value={tab}
                onChange={(event) => setTab(event.target.value)}
                required
              />
            </div>
            {sheetFields.map(([key, label]) => (
              <div className="form-field" key={key}>
                <label htmlFor={`sheet-col-${key}`}>{label}</label>
                <input
                  id={`sheet-col-${key}`}
                  value={columns[key]}
                  onChange={(event) =>
                    setColumns((current) => ({ ...current, [key]: event.target.value }))
                  }
                  required
                  placeholder={
                    key === "manager"
                      ? "Header name in the sheet, e.g. Manager email"
                      : undefined
                  }
                />
                {key === "manager" && (
                  <p className="muted">
                    Column header that holds the manager&apos;s email on each row. Must match a Users
                    account email so the row shows on that manager&apos;s All applications.
                  </p>
                )}
              </div>
            ))}
            <div className="form-field">
              <label htmlFor="sheet-match-column">Match column</label>
              <input
                id="sheet-match-column"
                value={matchColumn}
                onChange={(event) => setMatchColumn(event.target.value)}
                placeholder="Number"
              />
              <p className="muted">Header of the column the admin chooses, such as Number. Leave blank to import every row.</p>
            </div>
            <div className="form-field">
              <label htmlFor="sheet-match-values">Allowed values</label>
              <textarea
                id="sheet-match-values"
                className="sheet-match-values"
                value={matchValues}
                onChange={(event) => setMatchValues(event.target.value)}
                placeholder={"101\n102\n103"}
              />
              <p className="muted">One value per line. A sheet row is imported only when the match column equals one of these.</p>
            </div>
            {error && addOpen && (
              <p className="field-error" role="alert">
                {error}
              </p>
            )}
            <button className="button button-primary" disabled={saving}>
              {saving ? "Saving…" : editingId ? "Save sheet" : "Add sheet"}
            </button>
          </form>
        </DialogContent>
      </Dialog>
      <Dialog
        open={!!pendingRemove}
        onOpenChange={(open) => {
          if (open || removing) return;
          setPendingRemove(null);
          setError("");
        }}
      >
        <DialogContent className="staff-user-dialog">
          <DialogTitle>Remove this sheet?</DialogTitle>
          <DialogDescription>
            {pendingRemove?.name} will stop syncing. Rows already checked stay in All applications.
          </DialogDescription>
          {error && pendingRemove && (
            <p className="field-error" role="alert">
              {error}
            </p>
          )}
          <div className="row">
            <button
              type="button"
              className="button"
              disabled={removing}
              onClick={() => {
                setPendingRemove(null);
                setError("");
              }}
            >
              Cancel
            </button>
            <button
              type="button"
              className="button button-primary"
              disabled={removing}
              onClick={() => void removeSheet()}
            >
              {removing ? "Removing…" : "Remove"}
            </button>
          </div>
        </DialogContent>
      </Dialog>
    </section>
  );
}

type OutputSheet = {
  id: string;
  name: string;
  spreadsheetId: string;
  tab: string;
  filterSummary?: string;
  active: boolean;
  lastError: string;
  lastPushedAt: string | null;
  rowsPushed: number;
  exportedCount: number;
};

function OutputSheets() {
  const [sheets, setSheets] = useState<OutputSheet[]>([]);
  const [configured, setConfigured] = useState(true);
  const [name, setName] = useState("");
  const [spreadsheetId, setSpreadsheetId] = useState("");
  const [tab, setTab] = useState("Sheet1");
  const [editingId, setEditingId] = useState<string | null>(null);
  const [addOpen, setAddOpen] = useState(false);
  const [pendingRemove, setPendingRemove] = useState<OutputSheet | null>(null);
  const [removing, setRemoving] = useState(false);
  const [pushingId, setPushingId] = useState<string | null>(null);
  const [error, setError] = useState("");
  const [saving, setSaving] = useState(false);

  async function load() {
    try {
      const data = await api<{
        sheetsConfigured: boolean;
        sheets: OutputSheet[];
      }>("/admin/output-sheets");
      setSheets(data.sheets);
      setConfigured(data.sheetsConfigured);
      setError("");
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not load output sheets.");
    }
  }

  useEffect(() => {
    void load();
  }, []);

  function resetForm() {
    setName("");
    setSpreadsheetId("");
    setTab("Sheet1");
    setEditingId(null);
  }

  function openAdd() {
    resetForm();
    setError("");
    setAddOpen(true);
  }

  function openEdit(sheet: OutputSheet) {
    setEditingId(sheet.id);
    setName(sheet.name);
    setSpreadsheetId(sheet.spreadsheetId);
    setTab(sheet.tab);
    setError("");
    setAddOpen(true);
  }

  async function saveSheet(event: React.FormEvent) {
    event.preventDefault();
    setSaving(true);
    setError("");
    try {
      await api(editingId ? `/admin/output-sheets/${editingId}` : "/admin/output-sheets", {
        method: editingId ? "PATCH" : "POST",
        body: JSON.stringify({
          name,
          spreadsheetId,
          tab,
          active: editingId
            ? sheets.find((sheet) => sheet.id === editingId)?.active !== false
            : true,
        }),
      });
      resetForm();
      setAddOpen(false);
      await load();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not save that output sheet.");
    } finally {
      setSaving(false);
    }
  }

  async function pushSheet(id: string) {
    setPushingId(id);
    setError("");
    try {
      await api(`/admin/output-sheets/${id}/push`, { method: "POST" });
      await load();
    } catch (err) {
      setError(
        err instanceof ApiError ? err.message : "Could not push non-bike candidates to that sheet.",
      );
      await load();
    } finally {
      setPushingId(null);
    }
  }

  async function removeSheet() {
    if (!pendingRemove) return;
    setRemoving(true);
    setError("");
    try {
      await api(`/admin/output-sheets/${pendingRemove.id}`, { method: "DELETE" });
      setPendingRemove(null);
      await load();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not remove that output sheet.");
    } finally {
      setRemoving(false);
    }
  }

  return (
    <section className="panel stack">
      <div className="row spread">
        <h2>Output sheets</h2>
        <button type="button" className="button button-primary" onClick={openAdd}>
          Add output sheet
        </button>
      </div>
      <p className="muted">
        Pushes GigKaro bike = No and sheet No Bike rows. With multiple sheets, each candidate goes
        to one sheet only (round-robin). Share each sheet with the service account; use a blank tab.
      </p>
      {!configured && (
        <p className="field-error" role="alert">
          Google Sheets is not configured on the API yet.
        </p>
      )}
      {error && !addOpen && !pendingRemove && (
        <p className="field-error" role="alert">
          {error}
        </p>
      )}
      {sheets.map((sheet) => {
        const problem = sheet.lastError ? sheetProblem(sheet.lastError, "editor") : null;
        return (
          <div key={sheet.id} className="sheet-source">
            <div className="sheet-source-copy">
              <strong>{sheet.name}</strong>
              <div className="muted">
                {sheet.tab}
                {sheet.active === false ? " · Paused" : ""}
                {sheet.rowsPushed ? ` · ${sheet.rowsPushed} rows pushed` : ""}
                {sheet.exportedCount ? ` · ${sheet.exportedCount} applications tracked` : ""}
              </div>
              <div className="muted">
                {sheet.filterSummary ||
                  "Non-bike · round-robin across vendor sheets · GigKaro bike=No · Sheet status No Bike"}
              </div>
              {sheet.lastPushedAt && (
                <div className="muted">
                  Last push{" "}
                  {new Date(sheet.lastPushedAt).toLocaleString("en-IN", {
                    day: "numeric",
                    month: "short",
                    hour: "2-digit",
                    minute: "2-digit",
                  })}
                </div>
              )}
              {problem && (
                <p className="field-error" role="alert">
                  {problem.text}{" "}
                  {problem.href && (
                    <a href={problem.href} target="_blank" rel="noreferrer">
                      Enable Google Sheets
                    </a>
                  )}
                </p>
              )}
            </div>
            <div className="sheet-source-actions">
              <button
                type="button"
                className="button button-outline"
                aria-label={`Edit ${sheet.name}`}
                title="Edit"
                onClick={() => openEdit(sheet)}
              >
                <Pencil size={16} />
              </button>
              <button
                type="button"
                className="button button-outline"
                aria-label={pushingId === sheet.id ? `Pushing ${sheet.name}` : `Push ${sheet.name}`}
                title={pushingId === sheet.id ? "Pushing…" : "Push"}
                disabled={pushingId === sheet.id}
                onClick={() => void pushSheet(sheet.id)}
              >
                <Upload size={16} />
              </button>
              <button
                type="button"
                className="button sheet-source-remove"
                aria-label={`Remove ${sheet.name}`}
                title="Remove"
                onClick={() => setPendingRemove(sheet)}
              >
                <Trash2 size={16} />
              </button>
            </div>
          </div>
        );
      })}
      {!sheets.length && !error && (
        <EmptyState
          title="No output sheets yet"
          description="Add a Google Sheet to receive non-bike GigKaro applications and sheet candidates marked No Bike."
        />
      )}
      <Dialog
        open={addOpen}
        onOpenChange={(open) => {
          setAddOpen(open);
          if (!open) {
            setError("");
            setEditingId(null);
          }
        }}
      >
        <DialogContent className="staff-user-dialog">
          <DialogTitle>{editingId ? "Edit output sheet" : "Add output sheet"}</DialogTitle>
          <DialogDescription className="sr-only">
            Add or edit an output sheet destination.
          </DialogDescription>
          <form onSubmit={saveSheet} className="stack">
            <div className="form-field">
              <label htmlFor="output-sheet-label">Sheet label</label>
              <input
                id="output-sheet-label"
                value={name}
                onChange={(event) => setName(event.target.value)}
                required
              />
            </div>
            <div className="form-field">
              <label htmlFor="output-sheet-id">Spreadsheet id</label>
              <input
                id="output-sheet-id"
                value={spreadsheetId}
                onChange={(event) => setSpreadsheetId(event.target.value)}
                required
              />
            </div>
            <div className="form-field">
              <label htmlFor="output-sheet-tab">Tab name</label>
              <input
                id="output-sheet-tab"
                value={tab}
                onChange={(event) => setTab(event.target.value)}
                required
              />
            </div>
            {error && addOpen && (
              <p className="field-error" role="alert">
                {error}
              </p>
            )}
            <button className="button button-primary" disabled={saving}>
              {saving ? "Saving…" : editingId ? "Save output sheet" : "Add output sheet"}
            </button>
          </form>
        </DialogContent>
      </Dialog>
      <Dialog
        open={!!pendingRemove}
        onOpenChange={(open) => {
          if (open || removing) return;
          setPendingRemove(null);
          setError("");
        }}
      >
        <DialogContent className="staff-user-dialog">
          <DialogTitle>Remove this output sheet?</DialogTitle>
          <DialogDescription>
            {pendingRemove?.name} will stop receiving non-bike candidates. Rows already in Google
            Sheets stay there.
          </DialogDescription>
          {error && pendingRemove && (
            <p className="field-error" role="alert">
              {error}
            </p>
          )}
          <div className="row">
            <button
              type="button"
              className="button"
              disabled={removing}
              onClick={() => {
                setPendingRemove(null);
                setError("");
              }}
            >
              Cancel
            </button>
            <button
              type="button"
              className="button button-primary"
              disabled={removing}
              onClick={() => void removeSheet()}
            >
              {removing ? "Removing…" : "Remove"}
            </button>
          </div>
        </DialogContent>
      </Dialog>
    </section>
  );
}

const teamCallStatusLabels: Record<string, string> = {
  interested: "Interested",
  notInterested: "Not interested",
  notReachable: "Not reachable",
  ringingNotReachable: "Ringing not reachable",
  callbackRequested: "Call back",
  schedule: "Schedule",
  inProgression: "In progression",
  notRelevant: "Not relevant",
  wrongNumber: "Incorrect number",
  dnd: "DND",
  switchedOff: "Switched off",
  salaryIssue: "Salary issue",
  locationIssue: "Location issue",
  alreadyEmployed: "Already employed",
  interviewScheduled: "Interview scheduled",
  interviewCompleted: "Interview completed",
  joined: "Joined",
  notJoined: "Not joined",
};

type TeamCallPerson = {
  id: string;
  name: string;
  email: string;
  role: string;
  attempts: number;
  statuses: Record<string, number>;
};

function formatDdMmYyyy(iso: string) {
  const [year, month, day] = iso.split("-");
  if (!year || !month || !day) return "";
  return `${day}/${month}/${year}`;
}

function TeamCallDateField({
  label,
  value,
  min,
  max,
  onChange,
}: {
  label: string;
  value: string;
  min?: string;
  max?: string;
  onChange: (value: string) => void;
}) {
  const inputRef = useRef<HTMLInputElement>(null);

  return (
    <label className="team-call-date">
      <span className={value ? undefined : "is-placeholder"}>
        {value ? formatDdMmYyyy(value) : "dd/mm/yyyy"}
      </span>
      <Calendar size={14} strokeWidth={1.75} aria-hidden="true" />
      <input
        ref={inputRef}
        type="date"
        value={value}
        min={min}
        max={max}
        aria-label={label}
        onChange={(e) => onChange(e.target.value)}
        onInput={(e) => onChange(e.currentTarget.value)}
        onClick={() => {
          try {
            inputRef.current?.showPicker?.();
          } catch {
            inputRef.current?.focus();
          }
        }}
      />
    </label>
  );
}

function AdminMyTeam() {
  const today = isoDay();
  const [from, setFrom] = useState("");
  const [to, setTo] = useState("");
  const [query, setQuery] = useState("");
  const [search, setSearch] = useState("");
  const [people, setPeople] = useState<TeamCallPerson[]>([]);
  const [statuses, setStatuses] = useState<string[]>(Object.keys(teamCallStatusLabels));
  const [page, setPage] = useState(1);
  const [pages, setPages] = useState(1);
  const [total, setTotal] = useState(0);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const pageSize = 10;

  useEffect(() => {
    const next = query.trim();
    if (next === search) return;
    const timer = window.setTimeout(() => {
      setSearch(next);
      setPage(1);
    }, 350);
    return () => window.clearTimeout(timer);
  }, [query, search]);

  useEffect(() => {
    let cancelled = false;
    setLoading(true);
    const params = new URLSearchParams({
      page: String(page),
      limit: String(pageSize),
    });
    const fromDay = from || to;
    const toDay = to || from;
    if (fromDay) params.set("from", fromDay);
    if (toDay) params.set("to", toDay);
    if (search) params.set("q", search);
    api<{
      statuses: string[];
      people: TeamCallPerson[];
      page: number;
      pages: number;
      total: number;
    }>(`/admin/team/call-status?${params.toString()}`)
      .then((data) => {
        if (cancelled) return;
        setPeople(data.people);
        setTotal(data.total || 0);
        setPages(Math.max(1, data.pages || 1));
        if (data.page && data.page !== page) setPage(data.page);
        if (data.statuses?.length) setStatuses(data.statuses);
        setError("");
      })
      .catch((err) => {
        if (!cancelled) {
          setError(err instanceof ApiError ? err.message : "Could not load call statuses.");
        }
      })
      .finally(() => {
        if (!cancelled) setLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [from, to, search, page]);

  const rangeStart = total === 0 ? 0 : (page - 1) * pageSize + 1;
  const rangeEnd = Math.min(page * pageSize, total);

  if (loading && !people.length && !error) {
    return <AdminTableShimmer rows={8} />;
  }

  return (
    <section className="panel stack">
      <form
        className="table-controls team-call-controls"
        onSubmit={(e) => e.preventDefault()}
      >
        <input
          value={query}
          onChange={(e) => setQuery(e.target.value)}
          placeholder="Search this team"
          aria-label="Search this team"
        />
        <div className="team-call-dates">
          <TeamCallDateField
            label="From"
            value={from}
            max={to || today}
            onChange={(next) => {
              if (!next) return;
              setFrom(next);
              if (to && next > to) setTo(next);
              setPage(1);
            }}
          />
          <TeamCallDateField
            label="To"
            value={to}
            min={from || undefined}
            max={today}
            onChange={(next) => {
              if (!next) return;
              setTo(next);
              setPage(1);
            }}
          />
        </div>
      </form>
      {error && (
        <p className="field-error" role="alert">
          {error}
        </p>
      )}
      <div className="table-wrap team-call-wrap">
        <table className="data-table team-call-table">
          <thead>
            <tr>
              <th>Person</th>
              <th>Attempts</th>
              {statuses.map((status) => (
                <th key={status}>{teamCallStatusLabels[status] || status}</th>
              ))}
            </tr>
          </thead>
          <tbody>
            {people.map((person) => (
              <tr key={person.id}>
                <td data-label="Person">
                  <div className="team-call-person">
                    <strong>{person.name || person.email || "Unnamed"}</strong>
                  </div>
                </td>
                <td data-label="Attempts">{person.attempts}</td>
                {statuses.map((status) => (
                  <td key={status} data-label={teamCallStatusLabels[status] || status}>
                    {person.statuses[status] || 0}
                  </td>
                ))}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {!loading && !people.length && !error && (
        <EmptyState
          title="No people on this team"
          description="Managers, partners, and recruiters show here with their saved call statuses."
        />
      )}
      {total > 0 && (
        <nav className="table-pager team-call-pager" aria-label="Team pages">
          <button
            type="button"
            className="button button-outline"
            disabled={page <= 1 || loading}
            onClick={() => setPage((value) => Math.max(1, value - 1))}
          >
            Previous
          </button>
          <span>
            {rangeStart}–{rangeEnd} of {total}
          </span>
          <button
            type="button"
            className="button button-outline"
            disabled={page >= pages || loading}
            onClick={() => setPage((value) => Math.min(pages, value + 1))}
          >
            Next
          </button>
        </nav>
      )}
    </section>
  );
}

function CompanyPicks({
  companies,
  selected,
  onToggle,
}: {
  companies: AdminCompany[];
  selected: string[];
  onToggle: (key: string) => void;
}) {
  if (!companies.length) {
    return <p className="muted">Add a company before assigning one.</p>;
  }
  return (
    <div className="company-picks">
      {companies.map((company) => (
        <label key={company.id} className="company-pick">
          <input
            type="checkbox"
            checked={selected.includes(company.key)}
            onChange={() => onToggle(company.key)}
          />
          <span>{company.name}</span>
        </label>
      ))}
    </div>
  );
}

function AdminStaffUsers() {
  const [users, setUsers] = useState<
    Array<StaffAccount & { mobile?: string; createdAt?: string }>
  >([]);
  const [companies, setCompanies] = useState<AdminCompany[]>([]);
  const [name, setName] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [role, setRole] = useState<"hiring_manager" | "partner" | "recruiter">("recruiter");
  const [selectPortal, setSelectPortal] = useState<HTMLElement | null>(null);
  const [createCompanies, setCreateCompanies] = useState<string[]>([]);
  const [createManager, setCreateManager] = useState("");
  const [error, setError] = useState("");
  const [saving, setSaving] = useState(false);
  const [createOpen, setCreateOpen] = useState(false);
  const [assignUser, setAssignUser] = useState<StaffAccount | null>(null);
  const [assignCompanies, setAssignCompanies] = useState<string[]>([]);
  const [assignManager, setAssignManager] = useState("");
  const [assignError, setAssignError] = useState("");
  const [assignSaving, setAssignSaving] = useState(false);
  const [managerUser, setManagerUser] = useState<StaffAccount | null>(null);
  const [managerChoice, setManagerChoice] = useState("");
  const [managerError, setManagerError] = useState("");
  const [managerSaving, setManagerSaving] = useState(false);

  function closeCreate() {
    setCreateOpen(false);
    setError("");
    setShowPassword(false);
  }

  function companyLabel(keys: string[] | undefined) {
    const names = (keys || [])
      .map((key) => companies.find((company) => company.key === key)?.name || key)
      .filter(Boolean);
    return names.length ? names.join(", ") : "None";
  }

  function toggleKey(
    key: string,
    setKeys: Dispatch<SetStateAction<string[]>>,
  ) {
    setKeys((current) =>
      current.includes(key) ? current.filter((item) => item !== key) : [...current, key],
    );
  }

  async function load() {
    try {
      const [data, companyData] = await Promise.all([
        api<{
          users: Array<StaffAccount & { mobile?: string; createdAt?: string }>;
        }>("/admin/users?role=staff"),
        api<{ companies: AdminCompany[] }>("/admin/companies"),
      ]);
      setUsers(
        data.users.filter(
          (user) => isManagerRole(user.role) || user.role === "recruiter",
        ),
      );
      setCompanies(companyData.companies);
      setError("");
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not load users.");
    }
  }

  useEffect(() => {
    load();
  }, []);

  useEffect(() => {
    setSelectPortal(document.body);
  }, []);

  async function createUser(e: React.FormEvent) {
    e.preventDefault();
    setSaving(true);
    setError("");
    try {
      await api("/admin/users", {
        method: "POST",
        body: JSON.stringify({
          name,
          email,
          password,
          role,
          companyKeys: createCompanies,
          ...(role === "recruiter" ? { managerId: createManager } : {}),
        }),
      });
      setName("");
      setEmail("");
      setPassword("");
      setRole("recruiter");
      setCreateCompanies([]);
      setCreateManager("");
      setShowPassword(false);
      setCreateOpen(false);
      await load();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "Could not create the user.");
    } finally {
      setSaving(false);
    }
  }

  function openAssign(account: StaffAccount) {
    setAssignUser(account);
    setAssignCompanies(account.companyKeys || []);
    setAssignManager(account.managerId || "");
    setAssignError("");
  }

  function openManager(account: StaffAccount) {
    setManagerUser(account);
    setManagerChoice(account.managerId || "");
    setManagerError("");
  }

  function formatWhen(value: string | null | undefined) {
    if (!value) return "";
    return new Date(value).toLocaleString("en-IN", {
      day: "numeric",
      month: "short",
      year: "numeric",
      hour: "2-digit",
      minute: "2-digit",
    });
  }

  async function saveManager(e: React.FormEvent) {
    e.preventDefault();
    if (!managerUser) return;
    setManagerSaving(true);
    setManagerError("");
    try {
      await api(`/admin/users/${managerUser.id}`, {
        method: "PATCH",
        body: JSON.stringify({
          companyKeys: managerUser.companyKeys || [],
          managerId: managerChoice,
        }),
      });
      setManagerUser(null);
      await load();
    } catch (err) {
      setManagerError(
        err instanceof ApiError ? err.message : "Could not change the manager.",
      );
    } finally {
      setManagerSaving(false);
    }
  }

  async function saveCompanies(e: React.FormEvent) {
    e.preventDefault();
    if (!assignUser) return;
    setAssignSaving(true);
    setAssignError("");
    try {
      await api(`/admin/users/${assignUser.id}`, {
        method: "PATCH",
        body: JSON.stringify({
          companyKeys: assignCompanies,
          ...(assignUser.role === "recruiter" ? { managerId: assignManager } : {}),
        }),
      });
      setAssignUser(null);
      await load();
    } catch (err) {
      setAssignError(
        err instanceof ApiError ? err.message : "Could not assign companies.",
      );
    } finally {
      setAssignSaving(false);
    }
  }

  const staffManagers = users.filter((account) => isManagerRole(account.role));
  const staffManagerOptions = staffManagers.map((manager) => ({
    value: manager.id,
    label: `${manager.name || manager.email} (${roleLabel(manager.role)})`,
  }));

  return (
    <div className="stack">
      <section className="panel stack">
        <div className="row spread">
          <h2>Staff</h2>
          <button
            type="button"
            className="button button-primary"
            onClick={() => setCreateOpen(true)}
          >
            Add user
          </button>
        </div>
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>Name</th>
                <th>Email</th>
                <th>Role</th>
                <th>Manager</th>
                <th>Companies</th>
              </tr>
            </thead>
            <tbody>
              {users.map((account) => (
                <tr key={account.id}>
                  <td data-label="Name">{account.name || "—"}</td>
                  <td data-label="Email">{account.email || "—"}</td>
                  <td data-label="Role">{roleLabel(account.role)}</td>
                  <td data-label="Manager">
                    {account.role === "recruiter" ? (
                      <>
                        <div>{account.managerName || "Unassigned"}</div>
                        <button
                          type="button"
                          className="text-link"
                          onClick={() => openManager(account)}
                        >
                          Change
                        </button>
                        {(account.managerHistory || []).some((entry) => entry.endedAt) && (
                          <div className="muted">
                            {
                              (account.managerHistory || []).filter((entry) => entry.endedAt)
                                .length
                            }{" "}
                            earlier
                          </div>
                        )}
                      </>
                    ) : (
                      "—"
                    )}
                  </td>
                  <td data-label="Companies">
                    <div>{companyLabel(account.companyKeys)}</div>
                    <button
                      type="button"
                      className="text-link"
                      onClick={() => openAssign(account)}
                    >
                      Assign
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        {!users.length && !error && (
          <EmptyState
            title="No managers, partners, or recruiters yet"
            description="Add a hiring manager or partner, then add recruiters under them. Their applications stay visible to that manager."
          />
        )}
      </section>
      <Dialog open={createOpen} onOpenChange={(open) => !open && closeCreate()}>
        <DialogContent
          className="staff-user-dialog"
          onPointerDownOutside={(event) => {
            const target = event.target as HTMLElement | null;
            if (target?.closest(".staff-select__menu-portal")) {
              event.preventDefault();
            }
          }}
          onInteractOutside={(event) => {
            const target = event.target as HTMLElement | null;
            if (target?.closest(".staff-select__menu-portal")) {
              event.preventDefault();
            }
          }}
        >
          <DialogTitle>Add a hiring manager, partner, or recruiter</DialogTitle>
          <DialogDescription>
            They sign in with this email and password. Share the password with them directly.
          </DialogDescription>
          <form onSubmit={createUser} className="stack">
            <div className="form-field">
              <label htmlFor="staff-name">Name</label>
              <input
                id="staff-name"
                value={name}
                onChange={(e) => setName(e.target.value)}
                required
              />
            </div>
            <div className="form-field">
              <label htmlFor="staff-email">Email</label>
              <input
                id="staff-email"
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                required
              />
            </div>
            <div className="form-field">
              <label htmlFor="staff-password">Temporary password</label>
              <div className="password-field">
                <input
                  id="staff-password"
                  type={showPassword ? "text" : "password"}
                  minLength={8}
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  required
                />
                <button
                  type="button"
                  className="password-toggle"
                  aria-label={showPassword ? "Hide password" : "Show password"}
                  onClick={() => setShowPassword((visible) => !visible)}
                >
                  {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                </button>
              </div>
            </div>
            <div className="form-field">
              <label htmlFor="staff-role">Role</label>
              <Select
                inputId="staff-role"
                instanceId="staff-role"
                className="staff-select"
                classNamePrefix="staff-select"
                options={staffRoleOptions}
                value={staffRoleOptions.find((option) => option.value === role) || staffRoleOptions[0]}
                onChange={(option) => {
                  if (!option) return;
                  setRole(option.value);
                }}
                isSearchable={false}
                isClearable={false}
                menuPortalTarget={selectPortal}
                menuPosition="fixed"
                styles={{
                  menuPortal: (base) => ({ ...base, zIndex: 120 }),
                }}
              />
            </div>
            {role === "recruiter" && (
              <div className="form-field">
                <label htmlFor="staff-manager">Hiring manager or partner</label>
                <Select
                  inputId="staff-manager"
                  instanceId="staff-manager"
                  className="staff-select"
                  classNamePrefix="staff-select"
                  options={staffManagerOptions}
                  value={staffManagerOptions.find((option) => option.value === createManager) || null}
                  onChange={(option) => setCreateManager(option?.value || "")}
                  placeholder="Select a hiring manager or partner"
                  isSearchable
                  isClearable={false}
                  isDisabled={!staffManagers.length}
                  required
                  menuPortalTarget={selectPortal}
                  menuPosition="fixed"
                  styles={{
                    menuPortal: (base) => ({ ...base, zIndex: 120 }),
                  }}
                />
                {!staffManagers.length && (
                  <p className="muted">Add a hiring manager or partner before adding a recruiter.</p>
                )}
              </div>
            )}
            <div className="form-field">
              <span className="form-label">
                {role === "recruiter" ? "Extra companies" : "Companies"}
              </span>
              {role === "recruiter" && (
                <p className="muted">
                  This recruiter also sees every company assigned to their hiring manager or partner.
                </p>
              )}
              <CompanyPicks
                companies={companies}
                selected={createCompanies}
                onToggle={(key) => toggleKey(key, setCreateCompanies)}
              />
            </div>
            {error && (
              <p className="field-error" role="alert">
                {error}
              </p>
            )}
            <button className="button button-primary" disabled={saving}>
              {saving ? "Saving…" : "Create account"}
            </button>
          </form>
        </DialogContent>
      </Dialog>
      <Dialog open={!!assignUser} onOpenChange={(open) => !open && setAssignUser(null)}>
        <DialogContent className="staff-user-dialog">
          <DialogTitle>
            {assignUser?.role === "recruiter" ? "Assign manager and companies" : "Assign companies"}
          </DialogTitle>
          <DialogDescription>
            {assignUser?.role === "recruiter"
              ? `${assignUser.name || assignUser.email} reports to the hiring manager or partner you choose and sees that manager's companies.`
              : `${assignUser?.name || assignUser?.email} sees applications for the companies you select. Recruiters on their team see those applications too.`}
          </DialogDescription>
          <form onSubmit={saveCompanies} className="stack">
            {assignUser?.role === "recruiter" && (
              <div className="form-field">
                <label htmlFor="assign-manager">Hiring manager or partner</label>
                <select
                  id="assign-manager"
                  value={assignManager}
                  onChange={(e) => setAssignManager(e.target.value)}
                  required
                >
                  <option value="">Select a hiring manager or partner</option>
                  {staffManagers.map((manager) => (
                    <option key={manager.id} value={manager.id}>
                      {manager.name || manager.email} ({roleLabel(manager.role)})
                    </option>
                  ))}
                </select>
              </div>
            )}
            <CompanyPicks
              companies={companies}
              selected={assignCompanies}
              onToggle={(key) => toggleKey(key, setAssignCompanies)}
            />
            {assignError && (
              <p className="field-error" role="alert">
                {assignError}
              </p>
            )}
            <button className="button button-primary" disabled={assignSaving}>
              {assignSaving ? "Saving…" : "Save assignment"}
            </button>
          </form>
        </DialogContent>
      </Dialog>
      <Dialog open={!!managerUser} onOpenChange={(open) => !open && setManagerUser(null)}>
        <DialogContent className="staff-user-dialog">
          <DialogTitle>Change manager</DialogTitle>
          <DialogDescription>
            {managerUser?.name || managerUser?.email} keeps the earlier managers listed below.
          </DialogDescription>
          <form onSubmit={saveManager} className="stack">
            <div className="form-field">
              <label htmlFor="change-manager">Hiring manager or partner</label>
              <select
                id="change-manager"
                value={managerChoice}
                onChange={(e) => setManagerChoice(e.target.value)}
                required
              >
                <option value="">Select a hiring manager or partner</option>
                {staffManagers.map((manager) => (
                  <option key={manager.id} value={manager.id}>
                    {manager.name || manager.email} ({roleLabel(manager.role)})
                  </option>
                ))}
              </select>
              {!staffManagers.length && (
                <p className="muted">Add a hiring manager or partner before assigning one.</p>
              )}
            </div>
            <div className="stack">
              <strong>History</strong>
              {(managerUser?.managerHistory || []).length ? (
                (managerUser?.managerHistory || []).map((entry) => (
                  <div key={`${entry.managerId}-${entry.startedAt}`}>
                    <div>{entry.name || entry.email || "Manager"}</div>
                    <div className="muted">
                      {formatWhen(entry.startedAt)}
                      {entry.endedAt ? ` – ${formatWhen(entry.endedAt)}` : " – now"}
                    </div>
                  </div>
                ))
              ) : (
                <p className="muted">No manager changes yet.</p>
              )}
            </div>
            {managerError && (
              <p className="field-error" role="alert">
                {managerError}
              </p>
            )}
            <button className="button button-primary" disabled={managerSaving || !staffManagers.length}>
              {managerSaving ? "Saving…" : "Save manager"}
            </button>
          </form>
        </DialogContent>
      </Dialog>
    </div>
  );
}

function AdminCompanies() {
  const { toast } = useDemoStore();
  const [companies, setCompanies] = useState<AdminCompany[]>([]);
  const [name, setName] = useState("");
  const [logoFile, setLogoFile] = useState<File | null>(null);
  const [logoPreview, setLogoPreview] = useState("");
  const [cropSrc, setCropSrc] = useState("");
  const [cropName, setCropName] = useState("");
  const [cropOpen, setCropOpen] = useState(false);
  const [error, setError] = useState("");
  const [saving, setSaving] = useState(false);

  async function load() {
    try {
      const data = await api<{ companies: AdminCompany[] }>("/admin/companies");
      setCompanies(data.companies);
      setError("");
    } catch (err) {
      setError(
        err instanceof ApiError ? err.message : "Could not load companies.",
      );
    }
  }

  useEffect(() => {
    load();
  }, []);

  useEffect(() => {
    if (!logoFile) {
      setLogoPreview("");
      return;
    }
    const url = URL.createObjectURL(logoFile);
    setLogoPreview(url);
    return () => URL.revokeObjectURL(url);
  }, [logoFile]);

  function onPickLogo(file: File | null) {
    if (!file) {
      setLogoFile(null);
      return;
    }
    const url = URL.createObjectURL(file);
    setCropSrc(url);
    setCropName(file.name);
    setCropOpen(true);
  }

  async function create(e: React.FormEvent) {
    e.preventDefault();
    setSaving(true);
    setError("");
    try {
      const body = new FormData();
      body.append("name", name);
      if (logoFile) body.append("logo", logoFile);
      await api("/admin/companies", {
        method: "POST",
        body,
      });
      toast("Company added. You can select it when posting a job.");
      setName("");
      setLogoFile(null);
      await load();
    } catch (err) {
      setError(
        err instanceof ApiError ? err.message : "Could not create company.",
      );
    } finally {
      setSaving(false);
    }
  }

  return (
    <div className="stack">
      <section className="panel stack">
        <h2>Add company</h2>
        <p className="muted">
          Add the name and a square logo. It will show in the job posting list.
        </p>
        <form className="company-create" onSubmit={create}>
          <div className="form-field">
            <label htmlFor="admin-company-name">Company name</label>
            <input
              id="admin-company-name"
              required
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="Company name"
            />
          </div>
          <div className="form-field company-logo-field">
            <label htmlFor="admin-company-logo">Logo</label>
            <div className="company-logo-row">
              {logoPreview ? (
                <span className="company-logo-preview-wrap">
                  <img
                    className="company-logo-preview"
                    src={logoPreview}
                    alt=""
                  />
                  <button
                    type="button"
                    className="company-logo-remove"
                    aria-label="Remove logo"
                    onClick={() => setLogoFile(null)}
                  >
                    ×
                  </button>
                </span>
              ) : (
                <span className="company-logo-placeholder" aria-hidden>
                  1:1
                </span>
              )}
              <div className="company-logo-controls">
                <input
                  id="admin-company-logo"
                  type="file"
                  accept="image/*"
                  onChange={(e) => {
                    onPickLogo(e.target.files?.[0] || null);
                    e.target.value = "";
                  }}
                />
              </div>
            </div>
          </div>
          <button
            className="button button-primary"
            type="submit"
            disabled={saving}
          >
            {saving ? "Saving…" : "Add company"}
          </button>
        </form>
        {error && (
          <p className="field-error" role="alert">
            {error}
          </p>
        )}
      </section>
      <LogoCropDialog
        open={cropOpen}
        imageSrc={cropSrc}
        fileName={cropName}
        onOpenChange={(open) => {
          setCropOpen(open);
          if (!open && cropSrc.startsWith("blob:") && !logoFile) {
            URL.revokeObjectURL(cropSrc);
            setCropSrc("");
          }
        }}
        onCropped={(file) => {
          if (cropSrc.startsWith("blob:")) URL.revokeObjectURL(cropSrc);
          setCropSrc("");
          setLogoFile(file);
          toast("Photo uploaded.");
        }}
      />
      <section className="panel stack">
        <h2>Companies</h2>
        <p className="muted">
          These companies appear in the job posting company dropdown.
        </p>
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>Company</th>
                <th>Key</th>
                <th>Active jobs</th>
                <th>Total jobs</th>
              </tr>
            </thead>
            <tbody>
              {companies.map((c) => (
                <tr key={c.id}>
                  <td data-label="Company">
                    <span className="company-table-name">
                      {c.logo ? (
                        <img
                          className="company-table-logo"
                          src={apiAssetUrl(c.logo)}
                          alt=""
                        />
                      ) : (
                        <span
                          className={`company-table-avatar ${c.color}`}
                        >
                          {c.initials.slice(0, 2)}
                        </span>
                      )}
                      <span>{c.name}</span>
                    </span>
                  </td>
                  <td data-label="Key">{c.key}</td>
                  <td data-label="Active jobs">{c.activeJobs}</td>
                  <td data-label="Total jobs">{c.jobs}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        {!companies.length && !error && (
          <EmptyState
            title="No companies yet"
            description="Add a company above, then select it when posting a job."
          />
        )}
      </section>
    </div>
  );
}

function AdminCategories() {
  const { toast } = useDemoStore();
  const [categories, setCategories] = useState<
    { id: string; title: string; jobs: number; activeJobs: number }[]
  >([]);
  const [title, setTitle] = useState("");
  const [error, setError] = useState("");
  const [saving, setSaving] = useState(false);

  async function load() {
    try {
      const data = await api<{
        categories: typeof categories;
      }>("/admin/taxonomy/categories");
      setCategories(data.categories);
      setError("");
    } catch (err) {
      setError(
        err instanceof ApiError ? err.message : "Could not load categories.",
      );
    }
  }

  useEffect(() => {
    load();
  }, []);

  async function create(e: React.FormEvent) {
    e.preventDefault();
    setSaving(true);
    setError("");
    try {
      await api("/admin/taxonomy/categories", {
        method: "POST",
        body: JSON.stringify({ title }),
      });
      toast("Category added. You can select it when posting a job.");
      setTitle("");
      await load();
    } catch (err) {
      setError(
        err instanceof ApiError ? err.message : "Could not create category.",
      );
    } finally {
      setSaving(false);
    }
  }

  return (
    <div className="stack">
      <section className="panel stack">
        <h2>Add category</h2>
        <form className="form-grid" onSubmit={create}>
          <div className="form-field">
            <label htmlFor="admin-category-title">Category name</label>
            <input
              id="admin-category-title"
              required
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="Delivery Partner"
            />
          </div>
          <div className="form-field">
            <label htmlFor="admin-category-submit">&nbsp;</label>
            <button
              id="admin-category-submit"
              className="button button-primary"
              type="submit"
              disabled={saving}
            >
              {saving ? "Saving…" : "Add category"}
            </button>
          </div>
        </form>
        {error && (
          <p className="field-error" role="alert">
            {error}
          </p>
        )}
      </section>
      <section className="panel stack">
        <h2>Categories</h2>
        <p className="muted">
          These categories appear in the job posting category dropdown.
        </p>
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>Category</th>
                <th>Active jobs</th>
                <th>Total jobs</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {categories.map((c) => (
                <tr key={c.id}>
                  <td data-label="Category">{c.title}</td>
                  <td data-label="Active jobs">{c.activeJobs}</td>
                  <td data-label="Total jobs">{c.jobs}</td>
                  <td data-label="Jobs">
                    <Link className="text-link" href={`/jobs?category=${c.id}`}>
                      View jobs
                    </Link>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        {!categories.length && !error && (
          <EmptyState
            title="No categories yet"
            description="Add a category above, then select it when posting a job."
          />
        )}
      </section>
    </div>
  );
}

function AdminDirectory({
  view,
}: {
  view: "locations" | "pincodes";
}) {
  const [locations, setLocations] = useState<
    {
      pincode: string;
      locality: string;
      city: string;
      jobs: number;
      activeJobs: number;
    }[]
  >([]);
  const [error, setError] = useState("");

  useEffect(() => {
    let cancelled = false;
    (async () => {
      try {
        const data = await api<{ locations: typeof locations }>(
          "/admin/taxonomy/locations",
        );
        if (!cancelled) {
          setLocations(data.locations);
          setError("");
        }
      } catch (err) {
        if (!cancelled)
          setError(
            err instanceof ApiError ? err.message : "Could not load directory.",
          );
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [view]);

  return (
    <section className="panel stack">
      <h2>{view === "pincodes" ? "Pincodes" : "Locations"}</h2>
      <p className="muted">Read-only directory from the live catalog.</p>
      {error && (
        <p className="field-error" role="alert">
          {error}
        </p>
      )}
      <div className="table-wrap">
        <table className="data-table">
          <thead>
            <tr>
              <th>{view === "pincodes" ? "Pincode" : "Locality"}</th>
              <th>{view === "pincodes" ? "Area" : "Pincode"}</th>
              <th>Active jobs</th>
              <th />
            </tr>
          </thead>
          <tbody>
            {locations.map((l) => (
              <tr key={l.pincode}>
                <td data-label={view === "pincodes" ? "Pincode" : "Locality"}>
                  {view === "pincodes" ? l.pincode : l.locality}
                </td>
                <td data-label={view === "pincodes" ? "Area" : "Pincode"}>
                  {view === "pincodes"
                    ? `${l.locality}, ${l.city}`
                    : l.pincode}
                </td>
                <td data-label="Active jobs">{l.activeJobs}</td>
                <td data-label="Jobs">
                  <Link
                    className="text-link"
                    href={`/jobs?location=${l.pincode}`}
                  >
                    View jobs
                  </Link>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </section>
  );
}

type ClientApiKeyRow = {
  id: string;
  label: string;
  keyHint: string;
  active: boolean;
  source: "db" | "env";
  createdAt?: string;
  lastUsedAt?: string | null;
  requestCount: number;
  rangeRequests: number;
  rangeOk: number;
  rangeCandidates: number;
};

type ClientApiTracking = {
  from: string;
  to: string;
  page: number;
  pages: number;
  limit: number;
  total: number;
  deliveryPage: number;
  deliveryPages: number;
  deliveryLimit: number;
  keyId: string;
  configured: boolean;
  rateLimitPerMin: number;
  keys: ClientApiKeyRow[];
  summary: {
    requests: number;
    ok: number;
    unauthorized: number;
    rateLimited: number;
    otherErrors: number;
    candidatesReturned: number;
  };
  pool: {
    total: number;
    pending: number;
    exported: number;
  };
  candidateStatus: {
    shared: number;
    onboarded: number;
    not_onboarded: number;
  };
  deliveryTotal: number;
  deliveries: {
    id: string;
    keyId: string;
    keyLabel: string;
    exportId: string;
    name: string;
    mobile: string;
    city: string;
    locality: string;
    status: string;
    sharedAt?: string | null;
    statusUpdatedAt?: string | null;
    note: string;
  }[];
  logs: {
    id: string;
    createdAt: string;
    path: string;
    method: string;
    statusCode: number;
    keyId: string;
    keyLabel: string;
    keyHint: string;
    ip: string;
    userAgent: string;
    since: string;
    limit: number | null;
    pendingOnly: boolean;
    candidateCount: number | null;
    error: string;
    durationMs: number | null;
  }[];
};

function formatLogTime(value?: string | null) {
  if (!value) return "—";
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return value;
  return date.toLocaleString("en-IN", {
    timeZone: "Asia/Kolkata",
    day: "2-digit",
    month: "short",
    hour: "2-digit",
    minute: "2-digit",
  });
}

function ClientApiPager({
  page,
  pages,
  total,
  pageSize,
  loading,
  onPrev,
  onNext,
}: {
  page: number;
  pages: number;
  total: number;
  pageSize: number;
  loading: boolean;
  onPrev: () => void;
  onNext: () => void;
}) {
  if (total <= 0) return null;
  const fromRow = (page - 1) * pageSize + 1;
  const toRow = Math.min(page * pageSize, total);
  return (
    <div className="row" style={{ marginTop: 12, gap: 12, flexWrap: "wrap" }}>
      <button
        type="button"
        className="button button-outline button-small"
        disabled={page <= 1 || loading}
        onClick={onPrev}
      >
        Previous
      </button>
      <span className="muted">
        {fromRow}–{toRow} of {total} · Page {page} / {pages}
      </span>
      <button
        type="button"
        className="button button-outline button-small"
        disabled={page >= pages || loading}
        onClick={onNext}
      >
        Next
      </button>
    </div>
  );
}

function AdminClientApi() {
  const [from, setFrom] = useState(daysAgoIso(6));
  const [to, setTo] = useState(isoDay());
  const [logsPage, setLogsPage] = useState(1);
  const [deliveryPage, setDeliveryPage] = useState(1);
  const [keyFilter, setKeyFilter] = useState("");
  const [data, setData] = useState<ClientApiTracking | null>(null);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);
  const [label, setLabel] = useState("");
  const [creating, setCreating] = useState(false);
  const [freshKey, setFreshKey] = useState("");
  const [actionError, setActionError] = useState("");
  const [busyKeyId, setBusyKeyId] = useState("");
  const [reloadToken, setReloadToken] = useState(0);

  useEffect(() => {
    let cancelled = false;
    setLoading(true);
    const params = new URLSearchParams({
      from,
      to,
      page: String(logsPage),
      limit: "25",
      deliveryPage: String(deliveryPage),
      deliveryLimit: "25",
    });
    if (keyFilter) params.set("keyId", keyFilter);
    api<ClientApiTracking>(`/admin/client-api?${params.toString()}`)
      .then((payload) => {
        if (!cancelled) {
          setData(payload);
          setError("");
          if (payload.page !== logsPage) setLogsPage(payload.page);
          if (payload.deliveryPage !== deliveryPage) {
            setDeliveryPage(payload.deliveryPage);
          }
        }
      })
      .catch((err) => {
        if (!cancelled)
          setError(
            err instanceof ApiError
              ? err.message
              : "Could not load client API tracking.",
          );
      })
      .finally(() => {
        if (!cancelled) setLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [from, to, logsPage, deliveryPage, keyFilter, reloadToken]);

  async function createKey(e: FormEvent) {
    e.preventDefault();
    const trimmed = label.trim();
    if (trimmed.length < 2) {
      setActionError("Enter a vendor / partner label (at least 2 characters).");
      return;
    }
    setCreating(true);
    setActionError("");
    setFreshKey("");
    try {
      const result = await api<{ plaintext: string }>("/admin/client-api/keys", {
        method: "POST",
        body: JSON.stringify({ label: trimmed }),
      });
      setFreshKey(result.plaintext);
      setLabel("");
      setReloadToken((n) => n + 1);
    } catch (err) {
      setActionError(
        err instanceof ApiError ? err.message : "Could not create API key.",
      );
    } finally {
      setCreating(false);
    }
  }

  async function setKeyActive(id: string, active: boolean) {
    setBusyKeyId(id);
    setActionError("");
    try {
      await api(`/admin/client-api/keys/${id}`, {
        method: "PATCH",
        body: JSON.stringify({ active }),
      });
      setReloadToken((n) => n + 1);
    } catch (err) {
      setActionError(
        err instanceof ApiError ? err.message : "Could not update API key.",
      );
    } finally {
      setBusyKeyId("");
    }
  }

  async function removeKey(id: string, keyLabel: string) {
    if (!window.confirm(`Delete API key “${keyLabel}”? This cannot be undone.`)) {
      return;
    }
    setBusyKeyId(id);
    setActionError("");
    try {
      await api(`/admin/client-api/keys/${id}`, { method: "DELETE" });
      if (keyFilter === id) setKeyFilter("");
      setReloadToken((n) => n + 1);
    } catch (err) {
      setActionError(
        err instanceof ApiError ? err.message : "Could not delete API key.",
      );
    } finally {
      setBusyKeyId("");
    }
  }

  return (
    <section className="panel stack">
      <div className="traffic-heading">
        <div>
          <h2>Client API{loading ? "…" : ""}</h2>
          <p className="muted">
            Create vendor keys and track pulls on{" "}
            <code>GET /api/client/output-candidates</code>
            {data ? ` · ${data.rateLimitPerMin}/min per key` : ""}
          </p>
        </div>
        <div className="traffic-filters">
          <select
            value={keyFilter}
            onChange={(e) => {
              setLogsPage(1);
              setDeliveryPage(1);
              setKeyFilter(e.target.value);
            }}
            aria-label="Filter by API key"
          >
            <option value="">All keys</option>
            {(data?.keys || []).map((key) => (
              <option key={key.id} value={key.id}>
                {key.label} ({key.keyHint})
              </option>
            ))}
          </select>
          <input
            type="date"
            value={from}
            max={to}
            onChange={(e) => {
              setLogsPage(1);
              setDeliveryPage(1);
              setFrom(e.target.value);
            }}
            aria-label="From date"
          />
          <input
            type="date"
            value={to}
            min={from}
            max={isoDay()}
            onChange={(e) => {
              setLogsPage(1);
              setDeliveryPage(1);
              setTo(e.target.value);
            }}
            aria-label="To date"
          />
        </div>
      </div>
      {(error || actionError) && (
        <p className="field-error" role="alert">
          {actionError || error}
        </p>
      )}

      <section className="panel stack">
        <SectionHeading title="API keys" />
        <form className="row" style={{ gap: 12, flexWrap: "wrap" }} onSubmit={createKey}>
          <input
            value={label}
            onChange={(e) => setLabel(e.target.value)}
            placeholder="Vendor / partner label (required)"
            aria-label="API key label"
            required
            minLength={2}
            style={{ minWidth: 220, flex: 1 }}
          />
          <button
            type="submit"
            className="button button-primary"
            disabled={creating}
          >
            {creating ? "Creating…" : "Create key"}
          </button>
        </form>
        <p className="muted" style={{ margin: 0, fontSize: 13 }}>
          Type a vendor name in the label field, then create. The full key is shown only once.
        </p>
        {freshKey ? (
          <div className="panel" style={{ background: "var(--surface-2, #f6f7f9)" }}>
            <p>
              <strong>Copy this key now</strong> — it is shown only once.
            </p>
            <code style={{ wordBreak: "break-all", display: "block", marginTop: 8 }}>
              {freshKey}
            </code>
            <div className="row" style={{ marginTop: 12, gap: 8 }}>
              <button
                type="button"
                className="button button-outline"
                onClick={() => void navigator.clipboard?.writeText(freshKey)}
              >
                Copy
              </button>
              <button
                type="button"
                className="button button-outline"
                onClick={() => setFreshKey("")}
              >
                Dismiss
              </button>
            </div>
          </div>
        ) : null}
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>Label</th>
                <th>Hint</th>
                <th>Status</th>
                <th>Range req</th>
                <th>Range OK</th>
                <th>Candidates</th>
                <th>Last used</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {(data?.keys || []).map((key) => (
                <tr key={key.id}>
                  <td data-label="Label">
                    {key.label}
                    {key.source === "env" ? (
                      <div className="muted" style={{ fontSize: 12 }}>
                        from .env
                      </div>
                    ) : null}
                  </td>
                  <td data-label="Hint">{key.keyHint}</td>
                  <td data-label="Status">
                    <Badge tone={key.active ? "green" : "amber"}>
                      {key.active ? "Active" : "Disabled"}
                    </Badge>
                  </td>
                  <td data-label="Range req">{key.rangeRequests}</td>
                  <td data-label="Range OK">{key.rangeOk}</td>
                  <td data-label="Candidates">{key.rangeCandidates}</td>
                  <td data-label="Last used">{formatLogTime(key.lastUsedAt)}</td>
                  <td data-label="Actions">
                    <div className="client-api-key-actions">
                      <button
                        type="button"
                        className={`button button-small${keyFilter === key.id ? "" : " button-outline"}`}
                        disabled={busyKeyId === key.id}
                        onClick={() => {
                          setLogsPage(1);
                          setDeliveryPage(1);
                          setKeyFilter((current) =>
                            current === key.id ? "" : key.id,
                          );
                        }}
                      >
                        {keyFilter === key.id ? "Clear filter" : "View logs"}
                      </button>
                      {key.source === "db" ? (
                        <>
                          <button
                            type="button"
                            className="button button-small button-outline"
                            disabled={busyKeyId === key.id}
                            onClick={() =>
                              void setKeyActive(key.id, !key.active)
                            }
                          >
                            {key.active ? "Disable" : "Enable"}
                          </button>
                          <button
                            type="button"
                            className="text-link"
                            disabled={busyKeyId === key.id}
                            onClick={() => void removeKey(key.id, key.label)}
                          >
                            Delete
                          </button>
                        </>
                      ) : (
                        <span className="muted">Managed in .env</span>
                      )}
                    </div>
                  </td>
                </tr>
              ))}
              {!data?.keys?.length && !error && (
                <tr>
                  <td colSpan={8}>
                    <p className="muted">
                      No keys yet. Create one above, or keep using OUTPUT_CLIENT_API_KEY in .env.
                    </p>
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </section>

      <div className="stat-grid">
        <DashboardStatCard
          label="API requests"
          value={data?.summary.requests ?? "—"}
          icon={<KeyRound />}
        />
        <DashboardStatCard
          label="OK pulls"
          value={data?.summary.ok ?? "—"}
          icon={<CheckCircle2 />}
        />
        <DashboardStatCard
          label="Candidates returned"
          value={data?.summary.candidatesReturned ?? "—"}
          icon={<Users />}
        />
        <DashboardStatCard
          label="Pool pending"
          value={data?.pool.pending ?? "—"}
          icon={<Inbox />}
        />
      </div>
      <div className="dashboard-split">
        <section className="panel">
          <SectionHeading title="Auth / errors" />
          <div className="stack">
            <div className="row spread">
              <span>Unauthorized (401)</span>
              <strong>{data?.summary.unauthorized ?? "—"}</strong>
            </div>
            <div className="row spread">
              <span>Rate limited (429)</span>
              <strong>{data?.summary.rateLimited ?? "—"}</strong>
            </div>
            <div className="row spread">
              <span>Other errors</span>
              <strong>{data?.summary.otherErrors ?? "—"}</strong>
            </div>
          </div>
        </section>
        <section className="panel">
          <SectionHeading title="Candidate status (per key)" />
          <div className="stack">
            <div className="row spread">
              <span>Shared</span>
              <strong>{data?.candidateStatus?.shared ?? "—"}</strong>
            </div>
            <div className="row spread">
              <span>Onboarded</span>
              <strong>{data?.candidateStatus?.onboarded ?? "—"}</strong>
            </div>
            <div className="row spread">
              <span>Not onboarded</span>
              <strong>{data?.candidateStatus?.not_onboarded ?? "—"}</strong>
            </div>
            <p className="muted" style={{ margin: 0, fontSize: 12 }}>
              Same candidate can be shared with multiple keys; status is tracked
              separately for each vendor.
              {keyFilter
                ? " Showing the selected key."
                : " Showing all keys — filter a key for one vendor."}
            </p>
          </div>
        </section>
      </div>
      <section className="panel">
        <SectionHeading
          title={`Shared candidates${data?.deliveryTotal ? ` (${data.deliveryTotal})` : ""}`}
        />
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>Name</th>
                <th>Mobile</th>
                <th>Key</th>
                <th>Status</th>
                <th>Shared</th>
                <th>Updated</th>
              </tr>
            </thead>
            <tbody>
              {(data?.deliveries || []).map((row) => (
                <tr key={row.id}>
                  <td data-label="Name">{row.name || "—"}</td>
                  <td data-label="Mobile">{row.mobile || "—"}</td>
                  <td data-label="Key">{row.keyLabel || row.keyId || "—"}</td>
                  <td data-label="Status">
                    <Badge
                      tone={
                        row.status === "onboarded"
                          ? "green"
                          : row.status === "not_onboarded"
                            ? "rose"
                            : "amber"
                      }
                    >
                      {row.status === "not_onboarded"
                        ? "Not onboarded"
                        : row.status === "onboarded"
                          ? "Onboarded"
                          : "Shared"}
                    </Badge>
                  </td>
                  <td data-label="Shared">{formatLogTime(row.sharedAt)}</td>
                  <td data-label="Updated">
                    {formatLogTime(row.statusUpdatedAt)}
                  </td>
                </tr>
              ))}
              {!data?.deliveries?.length && !error && (
                <tr>
                  <td colSpan={6}>
                    <p className="muted">
                      No candidates shared via client API yet. Pulls mark them
                      as Shared for that key.
                    </p>
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
        <ClientApiPager
          page={data?.deliveryPage || deliveryPage}
          pages={data?.deliveryPages || 1}
          total={data?.deliveryTotal || 0}
          pageSize={data?.deliveryLimit || 25}
          loading={loading}
          onPrev={() => setDeliveryPage((p) => Math.max(1, p - 1))}
          onNext={() => setDeliveryPage((p) => p + 1)}
        />
      </section>
      <section className="panel">
        <SectionHeading
          title={`Recent requests${data?.total ? ` (${data.total})` : ""}`}
        />
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>When (IST)</th>
                <th>Status</th>
                <th>Count</th>
                <th>Query</th>
                <th>Key</th>
                <th>IP</th>
                <th>ms</th>
              </tr>
            </thead>
            <tbody>
              {(data?.logs || []).map((row) => (
                <tr key={row.id}>
                  <td data-label="When">{formatLogTime(row.createdAt)}</td>
                  <td data-label="Status">
                    <Badge
                      tone={
                        row.statusCode === 200
                          ? "green"
                          : row.statusCode === 429
                            ? "amber"
                            : "rose"
                      }
                    >
                      {row.statusCode}
                    </Badge>
                    {row.error ? (
                      <div className="muted" style={{ fontSize: 12 }}>
                        {row.error}
                      </div>
                    ) : null}
                  </td>
                  <td data-label="Count">
                    {row.candidateCount == null ? "—" : row.candidateCount}
                  </td>
                  <td data-label="Query">
                    <span className="muted" style={{ fontSize: 12 }}>
                      {[
                        row.pendingOnly ? "pendingOnly" : null,
                        row.since ? `since=${row.since}` : null,
                        row.limit != null ? `limit=${row.limit}` : null,
                      ]
                        .filter(Boolean)
                        .join(" · ") || "—"}
                    </span>
                  </td>
                  <td data-label="Key">
                    {row.keyLabel || row.keyHint || "—"}
                    {row.keyHint ? (
                      <div className="muted" style={{ fontSize: 12 }}>
                        {row.keyHint}
                      </div>
                    ) : null}
                  </td>
                  <td data-label="IP">{row.ip || "—"}</td>
                  <td data-label="ms">
                    {row.durationMs == null ? "—" : row.durationMs}
                  </td>
                </tr>
              ))}
              {!data?.logs?.length && !error && (
                <tr>
                  <td colSpan={7}>
                    <p className="muted">No client API requests in this range yet.</p>
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
        <ClientApiPager
          page={data?.page || logsPage}
          pages={data?.pages || 1}
          total={data?.total || 0}
          pageSize={data?.limit || 25}
          loading={loading}
          onPrev={() => setLogsPage((p) => Math.max(1, p - 1))}
          onNext={() => setLogsPage((p) => p + 1)}
        />
      </section>
    </section>
  );
}

function AdminTraffic() {
  const [preset, setPreset] = useState("30d");
  const [from, setFrom] = useState(daysAgoIso(29));
  const [to, setTo] = useState(isoDay());
  const [traffic, setTraffic] = useState<TrafficSummary | null>(null);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);

  function applyPreset(value: string) {
    setPreset(value);
    if (value === "custom") return;
    const today = isoDay();
    setTo(today);
    if (value === "today") setFrom(today);
    else if (value === "7d") setFrom(daysAgoIso(6));
    else if (value === "90d") setFrom(daysAgoIso(89));
    else setFrom(daysAgoIso(29));
  }

  useEffect(() => {
    let cancelled = false;
    setLoading(true);
    const params = new URLSearchParams({ from, to, preset });
    api<TrafficSummary>(`/admin/analytics/traffic?${params.toString()}`)
      .then((data) => {
        if (!cancelled) {
          setTraffic(data);
          setError("");
        }
      })
      .catch((err) => {
        if (!cancelled)
          setError(
            err instanceof ApiError
              ? err.message
              : "Could not load traffic analytics.",
          );
      })
      .finally(() => {
        if (!cancelled) setLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [from, to, preset]);

  return (
    <section className="panel stack">
      <div className="traffic-heading">
        <div>
          <h2>Traffic{loading ? "…" : ""}</h2>
        </div>
        <div className="traffic-filters">
          <select
            value={preset}
            onChange={(e) => applyPreset(e.target.value)}
            aria-label="Date range preset"
          >
            <option value="today">Today</option>
            <option value="7d">Last 7 days</option>
            <option value="30d">Last 30 days</option>
            <option value="90d">Last 90 days</option>
            <option value="custom">Custom</option>
          </select>
          <input
            type="date"
            value={from}
            max={to}
            onChange={(e) => {
              setPreset("custom");
              setFrom(e.target.value);
            }}
            aria-label="From date"
          />
          <input
            type="date"
            value={to}
            min={from}
            max={isoDay()}
            onChange={(e) => {
              setPreset("custom");
              setTo(e.target.value);
            }}
            aria-label="To date"
          />
        </div>
      </div>
      {error && (
        <p className="field-error" role="alert">
          {error}
        </p>
      )}
      <div className="stat-grid">
        <DashboardStatCard
          label="Pageviews"
          value={traffic?.pageviews ?? "—"}
          icon={<Eye />}
        />
        <DashboardStatCard
          label="Visitors"
          value={traffic?.visitors ?? "—"}
          icon={<Users />}
        />
        <DashboardStatCard
          label="Sessions"
          value={traffic?.sessions ?? "—"}
          icon={<Activity />}
        />
        <DashboardStatCard
          label="Events"
          value={traffic?.events ?? "—"}
          icon={<BarChart3 />}
        />
      </div>
      <div className="dashboard-split">
        <section className="panel">
          <SectionHeading title="Top pages" />
          <div className="stack">
            {(traffic?.topPages || []).map((p) => (
              <div className="row spread" key={p.path}>
                <span className="muted" style={{ wordBreak: "break-all" }}>
                  {p.path}
                </span>
                <strong>{p.count}</strong>
              </div>
            ))}
            {!traffic?.topPages?.length && !error && (
              <p className="muted">No pageviews yet.</p>
            )}
          </div>
        </section>
        <section className="panel">
          <SectionHeading title="Traffic sources" />
          <div className="stack">
            {(traffic?.topSources || []).map((s) => (
              <div className="row spread" key={`${s.source}-${s.medium}`}>
                <span>
                  {s.source} / {s.medium}
                </span>
                <strong>{s.count}</strong>
              </div>
            ))}
            {!traffic?.topSources?.length && !error && (
              <p className="muted">No source data yet.</p>
            )}
          </div>
        </section>
      </div>
      <section className="panel">
        <SectionHeading title="Top events" />
        <div className="stack">
          {(traffic?.topEvents || []).map((e) => (
            <div className="row spread" key={e.name}>
              <span>{e.name}</span>
              <strong>{e.count}</strong>
            </div>
          ))}
          {!traffic?.topEvents?.length && !error && (
            <p className="muted">No events yet.</p>
          )}
        </div>
      </section>
    </section>
  );
}

export function AdminPage({ view = "overview" }: { view?: string }) {
  const { user, ready } = useAuth();
  const [summary, setSummary] = useState<Summary | null>(null);
  const [error, setError] = useState("");

  useEffect(() => {
    if (!ready || user?.role !== "admin") return;
    if (view !== "overview") return;
    let cancelled = false;
    api<Summary>("/admin/analytics/summary")
      .then((data) => {
        if (!cancelled) {
          setSummary(data);
          setError("");
        }
      })
      .catch((err) => {
        if (!cancelled)
          setError(
            err instanceof ApiError
              ? err.message
              : "Could not load admin summary.",
          );
      });
    return () => {
      cancelled = true;
    };
  }, [ready, user, view]);

  if (!ready) {
    return <AdminPageShimmer />;
  }

  if (!user || !isStaffRole(user.role)) {
    return (
      <div className="container page-content">
        <EmptyState
          title="Staff sign-in required"
          description="Admins, hiring managers, partners and recruiters sign in with email and password."
        >
          <Link className="button button-primary" href="/login?role=admin">
            Staff login
          </Link>
        </EmptyState>
      </div>
    );
  }

  const visibleView =
    user.role === "admin"
      ? view
      : isManagerRole(user.role)
        ? view === "my-team" || view === "leads"
          ? view
          : "all-applications"
        : user.role === "recruiter"
          ? "all-applications"
          : "";

  if (!visibleView) {
    return (
      <AdminShell view="">
        <EmptyState
          title="No sections available"
          description="Contact a GigKaro admin if you need access."
        />
      </AdminShell>
    );
  }

  return (
    <AdminShell view={visibleView}>
      {visibleView === "overview" ? (
        !summary && !error ? (
          <AdminMainShimmer />
        ) : (
        <>
          {error && (
            <p className="field-error" role="alert">
              {error}
            </p>
          )}
          <div className="stat-grid">
            <DashboardStatCard
              label="Active jobs"
              value={summary?.activeJobs ?? "—"}
              icon={<BriefcaseBusiness />}
            />
            <DashboardStatCard
              label="Pending review"
              value={summary?.pendingJobs ?? "—"}
              icon={<FileCheck2 />}
            />
            <DashboardStatCard
              label="Applications"
              value={summary?.totalApplications ?? "—"}
              icon={<Users />}
            />
            <DashboardStatCard
              label="Active pincodes"
              value={summary?.activePincodes ?? "—"}
              icon={<MapPin />}
            />
          </div>
          <div className="dashboard-split">
            <HiringFunnel funnel={summary?.funnel || {}} />
            <section className="panel">
              <SectionHeading title="Jobs by city" />
              <div className="stack">
                {(summary?.cities || []).map((c) => (
                  <div className="row spread" key={c.city}>
                    <span>{c.city}</span>
                    <strong>{c.count}</strong>
                  </div>
                ))}
                {!summary?.cities?.length && (
                  <p className="muted">No active jobs yet.</p>
                )}
              </div>
              <div className="row" style={{ marginTop: 16, gap: 12 }}>
                <Link className="button button-outline" href="/admin/jobs">
                  Moderate jobs
                </Link>
                <Link className="text-link" href="/admin/applications">
                  View applications
                </Link>
                <Link className="text-link" href="/admin/traffic">
                  View traffic
                </Link>
              </div>
            </section>
          </div>
        </>
        )
      ) : visibleView === "traffic" ? (
        <AdminTraffic />
      ) : visibleView === "jobs" ? (
        <AdminModeration />
      ) : visibleView === "scheduler" ? (
        <AdminScheduler />
      ) : visibleView === "applications" || visibleView === "candidates" ? (
        <AdminApplications mode={visibleView} />
      ) : visibleView === "all-applications" ? (
        <AllApplications />
      ) : visibleView === "my-team" ? (
        <AdminMyTeam />
      ) : visibleView === "leads" ? (
        <AdminLeads />
      ) : visibleView === "vahan-sheets" ? (
        <>
          <PartnerSheets />
          <OutputSheets />
        </>
      ) : visibleView === "sheets" ? (
        <LeadSheets />
      ) : visibleView === "client-api" ? (
        <AdminClientApi />
      ) : visibleView === "check-companies" ? (
        <CheckCompanies />
      ) : visibleView === "companies" ? (
        <AdminCompanies />
      ) : visibleView === "categories" ? (
        <AdminCategories />
      ) : visibleView === "blogs" ? (
        <AdminBlogs />
      ) : visibleView === "users" ? (
        <AdminStaffUsers />
      ) : visibleView === "locations" || visibleView === "pincodes" ? (
        <AdminDirectory view={visibleView} />
      ) : (
        <EmptyState
          title="Page removed"
          description="Use Dashboard, Jobs or Applications."
        >
          <Link className="button button-primary" href="/admin">
            Go to dashboard
          </Link>
        </EmptyState>
      )}
    </AdminShell>
  );
}
