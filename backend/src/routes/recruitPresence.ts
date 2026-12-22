import { Router } from "express";

/** Presence pings from the recruit app. Auth is not required. */
export const recruitPresenceRouter = Router();

recruitPresenceRouter.post("/update", (_req, res) => {
  res.json({ status: "success" });
});

recruitPresenceRouter.post("/offline", (_req, res) => {
  res.json({ status: "success" });
});
