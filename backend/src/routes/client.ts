import { Router } from "express";
import {
  rateLimitOutputClientApi,
  requireOutputClientApiKey,
} from "../middleware/apiKey.js";
import {
  listOutputCandidates,
  patchOutputCandidateStatus,
} from "../controllers/clientOutputController.js";

export const clientRouter = Router();

clientRouter.use(requireOutputClientApiKey, rateLimitOutputClientApi);
clientRouter.get("/output-candidates", listOutputCandidates);
clientRouter.patch("/output-candidates/status", patchOutputCandidateStatus);
