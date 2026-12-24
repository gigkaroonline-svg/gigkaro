import { Router } from "express";
import { requireAuth, requireRole } from "../middleware/auth.js";
import {
  optionalBlogCover,
  optionalCompanyLogo,
  requireCsvFile,
} from "../middleware/upload.js";
import {
  analyticsSummary,
  listAdminJobs,
  jobScheduleSummary,
  createAdminJob,
  patchAdminJob,
  runJobFreshness,
  listAdminApplications,
  patchAdminApplication,
  listAdminUsers,
  listStaff,
  listTeamCallStatus,
  createStaffUser,
  patchStaffCompanies,
  listCategories,
  createCategory,
  listLocations,
  listCompanies,
  createCompany,
} from "../controllers/adminController.js";
import { analyticsTraffic } from "../controllers/analyticsController.js";
import {
  createPartnerSheet,
  deletePartnerSheet,
  listPartnerSheets,
  listCombinedApplications,
  listCheckCompanies,
  patchApplicationLocality,
  patchPartnerSheet,
  patchSheetFollowUp,
  reassignApplicationPartnerCheck,
  reassignPartnerLeadCheck,
  saveCheckCompanies,
  syncPartnerSheet,
} from "../controllers/partnerController.js";
import {
  createLeadSheet,
  deleteLeadSheet,
  listLeadSheets,
  patchLeadSheet,
  syncLeadSheetHandler,
} from "../controllers/leadSheetController.js";
import {
  createOutputSheet,
  deleteOutputSheet,
  listOutputSheets,
  patchOutputSheet,
  pushOutputSheetHandler,
} from "../controllers/outputSheetController.js";
import {
  clientApiTracking,
  createClientApiKey,
  deleteClientApiKey,
  patchClientApiKey,
} from "../controllers/clientApiAdminController.js";
import {
  createAdminBlog,
  deleteAdminBlog,
  listAdminBlogs,
  patchAdminBlog,
} from "../controllers/blogsController.js";
import {
  createBulkLeads,
  createSingleLead,
  downloadLeadCsvTemplate,
  listLeadIntakeAssignees,
} from "../controllers/leadIntakeController.js";

export const adminRouter = Router();

adminRouter.use(requireAuth);

const applicationStaff = requireRole("admin", "hiring_manager", "partner", "recruiter");
const hiringManagers = requireRole("admin", "hiring_manager", "partner");

adminRouter.get("/applications", applicationStaff, listAdminApplications);
adminRouter.patch("/applications/:id", applicationStaff, patchAdminApplication);
adminRouter.get("/all-applications", applicationStaff, listCombinedApplications);
adminRouter.patch("/all-applications/follow-up", applicationStaff, patchSheetFollowUp);
adminRouter.get("/staff", hiringManagers, listStaff);
adminRouter.get("/team/call-status", hiringManagers, listTeamCallStatus);

adminRouter.get("/leads/assignees", hiringManagers, listLeadIntakeAssignees);
adminRouter.get("/leads/template", hiringManagers, downloadLeadCsvTemplate);
adminRouter.post("/leads", hiringManagers, createSingleLead);
adminRouter.post("/leads/bulk", hiringManagers, requireCsvFile, createBulkLeads);
adminRouter.use(requireRole("admin"));

adminRouter.get("/analytics/summary", analyticsSummary);
adminRouter.get("/analytics/traffic", analyticsTraffic);
adminRouter.get("/jobs", listAdminJobs);
adminRouter.get("/jobs/schedule", jobScheduleSummary);
adminRouter.post("/jobs", createAdminJob);
adminRouter.patch("/jobs/:id", patchAdminJob);
adminRouter.post("/jobs/freshness-run", runJobFreshness);
adminRouter.get("/users", listAdminUsers);
adminRouter.post("/users", createStaffUser);
adminRouter.patch("/users/:id", patchStaffCompanies);
adminRouter.get("/companies", listCompanies);
adminRouter.post("/companies", optionalCompanyLogo, createCompany);
adminRouter.get("/taxonomy/categories", listCategories);
adminRouter.post("/taxonomy/categories", createCategory);
adminRouter.get("/taxonomy/locations", listLocations);
adminRouter.get("/blogs", listAdminBlogs);
adminRouter.post("/blogs", optionalBlogCover, createAdminBlog);
adminRouter.patch("/blogs/:id", optionalBlogCover, patchAdminBlog);
adminRouter.delete("/blogs/:id", deleteAdminBlog);
adminRouter.get("/check-companies", listCheckCompanies);
adminRouter.put("/check-companies", saveCheckCompanies);
adminRouter.get("/partner-sheets", listPartnerSheets);
adminRouter.post("/partner-sheets", createPartnerSheet);
adminRouter.patch("/partner-sheets/:id", patchPartnerSheet);
adminRouter.delete("/partner-sheets/:id", deletePartnerSheet);
adminRouter.post("/partner-sheets/:id/sync", syncPartnerSheet);
adminRouter.get("/lead-sheets", listLeadSheets);
adminRouter.post("/lead-sheets", createLeadSheet);
adminRouter.patch("/lead-sheets/:id", patchLeadSheet);
adminRouter.delete("/lead-sheets/:id", deleteLeadSheet);
adminRouter.post("/lead-sheets/:id/sync", syncLeadSheetHandler);
adminRouter.get("/output-sheets", listOutputSheets);
adminRouter.post("/output-sheets", createOutputSheet);
adminRouter.patch("/output-sheets/:id", patchOutputSheet);
adminRouter.delete("/output-sheets/:id", deleteOutputSheet);
adminRouter.post("/output-sheets/:id/push", pushOutputSheetHandler);
adminRouter.get("/client-api", clientApiTracking);
adminRouter.post("/client-api/keys", createClientApiKey);
adminRouter.patch("/client-api/keys/:id", patchClientApiKey);
adminRouter.delete("/client-api/keys/:id", deleteClientApiKey);
adminRouter.patch("/applications/:id/partner", patchApplicationLocality);
adminRouter.post("/applications/:id/partner/reassign", reassignApplicationPartnerCheck);
adminRouter.post("/partner/reassign", reassignPartnerLeadCheck);
