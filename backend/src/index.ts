import express from "express";
import path from "path";
import { gzip } from "zlib";
import { promisify } from "util";
import cors from "cors";
import helmet from "helmet";
import morgan from "morgan";
import { env } from "./config/env.js";
import { connectDb } from "./config/db.js";
import { bootstrapAdmin } from "./config/bootstrap.js";
import { authRouter } from "./routes/auth.js";
import { contactRouter } from "./routes/contact.js";
import { jobsRouter } from "./routes/jobs.js";
import { companiesRouter } from "./routes/companies.js";
import { locationsRouter } from "./routes/locations.js";
import { adminRouter } from "./routes/admin.js";
import { blogsRouter } from "./routes/blogs.js";
import { analyticsRouter } from "./routes/analytics.js";
import {
  applicationsRouter,
  savedRouter,
  candidatesRouter,
} from "./routes/candidate.js";

async function main() {
  await connectDb();

  const { ensureApplicationIndexes } = await import("./models/Application.js");
  await ensureApplicationIndexes();

  const { Category } = await import("./models/Category.js");
  const { catalogCategories, retiredCategoryKeys } = await import(
    "./data/taxonomy.js"
  );
  const synced = await Category.bulkWrite(
    catalogCategories.map(({ key, ...fields }) => ({
      updateOne: { filter: { key }, update: { $set: fields }, upsert: true },
    })),
  );
  const retired = await Category.updateMany(
    { key: { $in: retiredCategoryKeys }, active: { $ne: false } },
    { $set: { active: false } },
  );
  if (synced.upsertedCount || synced.modifiedCount || retired.modifiedCount) {
    console.log(
      `Categories synced: ${synced.upsertedCount} added, ${synced.modifiedCount} updated, ${retired.modifiedCount} retired`,
    );
  }
  const { seedPincodesIfEmpty } = await import("./utils/seedPincodes.js");
  await seedPincodesIfEmpty();
  const { seedDummyBlogIfEmpty } = await import("./seed/dummyBlog.js");
  await seedDummyBlogIfEmpty();

  await bootstrapAdmin();
  const { startPartnerChecks } = await import("./services/partnerCheck.js");
  startPartnerChecks();
  const { startJobFreshnessScheduler } = await import(
    "./services/jobFreshness.js"
  );
  startJobFreshnessScheduler();
  const { startJobPublishScheduler } = await import(
    "./services/jobPublishScheduler.js"
  );
  startJobPublishScheduler();
  const { startJobExpiryScheduler } = await import(
    "./services/jobExpiryScheduler.js"
  );
  startJobExpiryScheduler();
  const { startActiveJobsCache } = await import("./services/activeJobsCache.js");
  startActiveJobsCache();

  const app = express();
  const gzipAsync = promisify(gzip);
  app.use(
    helmet({
      crossOriginResourcePolicy: { policy: "cross-origin" },
    }),
  );
  app.use(
    cors({
      origin: env.corsOrigins,
      credentials: true,
    }),
  );
  app.use(morgan("dev"));
  app.use((req, res, next) => {
    const accept = String(req.headers["accept-encoding"] || "");
    if (!accept.includes("gzip")) {
      next();
      return;
    }
    const originalJson = res.json.bind(res);
    res.json = ((body: unknown) => {
      const raw = Buffer.from(JSON.stringify(body));
      if (raw.length < 1024) return originalJson(body);
      void gzipAsync(raw)
        .then((buf) => {
          res.setHeader("Content-Encoding", "gzip");
          res.setHeader("Content-Type", "application/json; charset=utf-8");
          res.setHeader("Vary", "Accept-Encoding");
          res.end(buf);
        })
        .catch(next);
      return res;
    }) as typeof res.json;
    next();
  });
  app.use(express.json());
  app.use("/uploads", express.static(path.resolve(process.cwd(), "uploads")));

  app.get("/api/health", (_req, res) => {
    res.json({ ok: true, service: "gigkaro-api" });
  });

  app.use("/api/auth", authRouter);
  app.use("/api/contact", contactRouter);
  app.use("/api/jobs", jobsRouter);
  app.use("/api/companies", companiesRouter);
  app.use("/api/locations", locationsRouter);
  app.use("/api/applications", applicationsRouter);
  app.use("/api/saved", savedRouter);
  app.use("/api/candidates", candidatesRouter);
  app.use("/api/blogs", blogsRouter);
  app.use("/api/analytics", analyticsRouter);
  app.use("/api/admin", adminRouter);
  const { recruitQueueRouter } = await import("./routes/recruitQueue.js");
  const { recruitPresenceRouter } = await import("./routes/recruitPresence.js");
  app.use("/api/hotline-queue", recruitQueueRouter);
  app.use("/api/active-users", recruitPresenceRouter);
  const { clientRouter } = await import("./routes/client.js");
  app.use("/api/client", clientRouter);

  app.use("/api", (_req, res) => {
    res.status(404).json({ error: "Not found." });
  });

  app.use(
    (
      err: unknown,
      _req: express.Request,
      res: express.Response,
      _next: express.NextFunction,
    ) => {
      console.error(err);
      res.status(500).json({ error: "Internal server error." });
    },
  );

  // Bind all interfaces so physical phones on the same Wi‑Fi can hit the QA API.
  app.listen(env.port, "0.0.0.0", () => {
    console.log(`GigKaro API ready at http://127.0.0.1:${env.port}`);
    console.log(`LAN (phone): http://<your-pc-ip>:${env.port}/api`);
  });
}

main().catch((err) => {
  console.error("Failed to start API", err);
  process.exit(1);
});
