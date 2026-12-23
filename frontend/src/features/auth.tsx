"use client";
import { uiText } from "@/lib/i18n";

import Link from "next/link";
import { useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";
import {
  ArrowRight,
  Phone,
  Mail,
  ShieldCheck,
  MapPin,
  ArrowLeft,
} from "lucide-react";
import { useAuth } from "@/hooks/use-auth";
import { useDemoStore } from "@/hooks/use-demo-store";
import { ApiError } from "@/lib/api";
import { staffHome } from "@/lib/roles";
import { z } from "zod";
export function AuthPage({
  mode = "login",
}: {
  mode?: "login" | "register" | "otp";
}) {
  const router = useRouter();
  const params = useSearchParams();
  const roleParam = params.get("role");
  const staffLogin =
    mode === "login" && (roleParam === "admin" || roleParam === "staff");
  const role =
    staffLogin || roleParam === "admin"
      ? "admin"
      : roleParam === "employer"
        ? "employer"
        : "candidate";
  const { requestOtp, verifyOtp, loginWithPassword } = useAuth();
  const { toast } = useDemoStore();
  const [emailMode, setEmailMode] = useState(false);
  const [value, setValue] = useState("");
  const [password, setPassword] = useState("");
  const [otp, setOtp] = useState("");
  const [error, setError] = useState("");
  const [pending, setPending] = useState(false);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setError("");
    if (mode === "otp") {
      let context: { value?: string; email?: boolean; role?: string } = {};
      try {
        context = JSON.parse(sessionStorage.getItem("gigkaro-auth") || "{}");
      } catch {}
      if (!context.value) {
        setError("Start with your mobile number or email first.");
        return;
      }
      const nextRole =
        context.role === "employer"
          ? "employer"
          : context.role === "admin"
            ? "admin"
            : "candidate";
      setPending(true);
      try {
        await verifyOtp({
          otp,
          role: nextRole,
          ...(context.email
            ? { email: context.value }
            : { mobile: context.value }),
        });
        router.push(
          nextRole === "employer"
            ? "/employer"
            : nextRole === "admin"
              ? "/admin"
              : "/candidate",
        );
      } catch (err) {
        setError(
          err instanceof ApiError
            ? err.message
            : "Could not verify OTP. Try again.",
        );
      } finally {
        setPending(false);
      }
      return;
    }
    if (staffLogin) {
      if (!z.string().email().safeParse(value.trim()).success) {
        setError("Enter a valid email address.");
        return;
      }
      if (password.length < 8) {
        setError("Enter your password.");
        return;
      }
      setPending(true);
      try {
        const user = await loginWithPassword({
          email: value.trim(),
          password,
        });
        router.push(staffHome(user.role));
      } catch (err) {
        setError(
          err instanceof ApiError
            ? err.message
            : "Could not sign in. Is the API running?",
        );
      } finally {
        setPending(false);
      }
      return;
    }
    const schema = emailMode
      ? z.string().email()
      : z.string().regex(/^[6-9]\d{9}$/);
    if (!schema.safeParse(value).success) {
      setError(
        emailMode
          ? "Enter a valid email address."
          : "Enter a valid 10-digit Indian mobile number.",
      );
      return;
    }
    setPending(true);
    try {
      await requestOtp({
        role,
        ...(emailMode ? { email: value } : { mobile: value }),
      });
      sessionStorage.setItem(
        "gigkaro-auth",
        JSON.stringify({ value, email: emailMode, role }),
      );
      router.push(`/verify-otp?role=${role}`);
    } catch (err) {
      setError(
        err instanceof ApiError
          ? err.message
          : "Could not request OTP. Is the API running?",
      );
    } finally {
      setPending(false);
    }
  }
  return (
    <div className="container auth-layout">
      <div className="auth-story">
        <div className="eyebrow">{uiText("kaamKaroKamao2")}</div>
        <h1>
          {role === "employer"
            ? "Great teams start close to home."
            : role === "admin"
              ? "Keep hiring moving."
              : "Your next chapter starts nearby."}
        </h1>
        <p>
          {role === "employer"
            ? "Reach local workers, manage applications and build a team in your neighbourhood."
            : role === "admin"
              ? "Admins, hiring managers, partners and recruiters sign in here to work the application pipeline."
              : "Discover work that fits your life. Save your favourites, apply in minutes and follow your progress."}
        </p>
        <div className="auth-benefits">
          <div>
            <MapPin />
            {uiText("workInYourNeighbourhood")}
          </div>
          <div>
            <ShieldCheck />
            {uiText("clearEarningsSimpleApplications")}
          </div>
        </div>
        <div className="auth-quote">
          {uiText("lessTravel")}
          <br />
          <span>{uiText("morePossibilities")}</span>
        </div>
      </div>
      <section className="auth-card panel">
        <div className="icon-tile blue">
          {staffLogin || emailMode ? <Mail /> : <Phone />}
        </div>
        <h2>
          {mode === "otp"
            ? "Enter your code"
            : mode === "register"
              ? "Let’s get you started."
              : role === "employer"
                ? "Welcome, employer."
                : role === "admin"
                  ? "Staff sign in"
                  : "Welcome to GigKaro."}
        </h2>
        <p>
          {mode === "otp"
            ? "Enter the 6-digit code to continue."
            : role === "employer"
              ? "Hire great workers near you."
              : role === "admin"
                ? "Use the email and password from your admin."
                : "Find work near you."}
        </p>
        <form onSubmit={submit} className="stack">
          <div className="form-field">
            <label htmlFor="auth-value">
              {mode === "otp"
                ? "6-digit code"
                : staffLogin || emailMode
                  ? "Email address"
                  : "Mobile number"}
            </label>
            {mode === "otp" ? (
              <input
                id="auth-value"
                className="otp-input"
                inputMode="numeric"
                autoComplete="one-time-code"
                maxLength={6}
                value={otp}
                onChange={(e) => setOtp(e.target.value.replace(/\D/g, ""))}
                placeholder="000000"
              />
            ) : staffLogin ? (
              <input
                id="auth-value"
                type="email"
                autoComplete="username"
                placeholder="you@company.com"
                value={value}
                onChange={(e) => setValue(e.target.value)}
              />
            ) : (
              <div className={!emailMode ? "phone-field" : ""}>
                {!emailMode && <span>+91</span>}
                <input
                  id="auth-value"
                  type={emailMode ? "email" : "tel"}
                  inputMode={emailMode ? "email" : "numeric"}
                  autoComplete={emailMode ? "email" : "tel-national"}
                  placeholder={
                    emailMode
                      ? "you@example.com"
                      : "Enter 10-digit mobile number"
                  }
                  maxLength={emailMode ? 100 : 10}
                  value={value}
                  onChange={(e) => setValue(e.target.value)}
                />
              </div>
            )}
          </div>
          {staffLogin && (
            <div className="form-field">
              <label htmlFor="auth-password">Password</label>
              <input
                id="auth-password"
                type="password"
                autoComplete="current-password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
              />
            </div>
          )}
          {error && (
            <p className="field-error" role="alert">
              {error}
            </p>
          )}
          <button
            className="button button-primary button-full"
            disabled={pending}
          >
            {pending
              ? "Please wait…"
              : mode === "otp"
                ? "Verify & Continue"
                : staffLogin
                  ? "Sign in"
                  : "Continue"}
            <ArrowRight size={17} />
          </button>
        </form>
        {mode === "otp" ? (
          <div className="auth-secondary">
            <button
              className="text-link"
              type="button"
              disabled={pending}
              onClick={async () => {
                let context: {
                  value?: string;
                  email?: boolean;
                  role?: string;
                } = {};
                try {
                  context = JSON.parse(
                    sessionStorage.getItem("gigkaro-auth") || "{}",
                  );
                } catch {}
                if (!context.value) {
                  setError("Start with your mobile number or email first.");
                  return;
                }
                const nextRole =
                  context.role === "employer"
                    ? "employer"
                    : context.role === "admin"
                      ? "admin"
                      : "candidate";
                setPending(true);
                setError("");
                try {
                  await requestOtp({
                    role: nextRole,
                    ...(context.email
                      ? { email: context.value }
                      : { mobile: context.value }),
                  });
                  toast("A new code is ready.");
                } catch (err) {
                  setError(
                    err instanceof ApiError
                      ? err.message
                      : "Could not resend the code.",
                  );
                } finally {
                  setPending(false);
                }
              }}
            >
              {uiText("resendDemoCode")}
            </button>
            <Link href={`/login?role=${role}`} className="text-link">
              {uiText("changeMobileEmail")}
            </Link>
          </div>
        ) : staffLogin ? null : (
          <>
            <div className="or-divider">
              <span>or</span>
            </div>
            <button
              type="button"
              className="button button-outline button-full"
              onClick={() => {
                setEmailMode((v) => !v);
                setValue("");
                setError("");
              }}
            >
              {emailMode ? <Phone size={17} /> : <Mail size={17} />}
              {uiText("continueWith")} {emailMode ? "Mobile" : "Email"}
            </button>
            <p className="auth-terms">
              {uiText("byContinuingYouCanExploreTheDemoReadOur")}{" "}
              <Link href="/terms">{uiText("terms2")}</Link> {uiText("and")}{" "}
              <Link href="/privacy">{uiText("privacyNotice")}</Link>.
            </p>
          </>
        )}
        <Link className="text-link" href="/jobs">
          <ArrowLeft size={15} />
          {uiText("keepBrowsingJobs")}
        </Link>
      </section>
    </div>
  );
}
