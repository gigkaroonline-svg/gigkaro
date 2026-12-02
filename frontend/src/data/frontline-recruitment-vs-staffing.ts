export const frontlineRecruitmentVsStaffingPath =
  "/compare/frontline-recruitment-vs-staffing";

export const frontlineRecruitmentVsStaffingTitle =
  "Frontline Recruitment vs Staffing: Key Differences | GigKaro";

export const frontlineRecruitmentVsStaffingDescription =
  "Compare frontline recruitment and staffing models, including employment responsibilities, costs, flexibility and workforce management considerations.";

export const frontlineRecruitmentVsStaffingRoleOptions = [
  "Delivery Partners and Riders",
  "Warehouse Associates",
  "Pickers and Packers",
  "Retail Store Personnel",
  "Drivers",
  "Field Sales Personnel",
  "Hospitality and Food-Service Staff",
  "Home Services Professionals",
] as const;

export const frontlineRecruitmentVsStaffingComparison = [
  {
    dimension: "Primary objective",
    recruitment: "Find suitable candidates",
    staffing: "Supply workers under an agreed arrangement",
  },
  {
    dimension: "Employment relationship",
    recruitment: "Usually established by the hiring business",
    staffing: "Depends on the staffing contract",
  },
  {
    dimension: "Payroll responsibility",
    recruitment: "Usually handled by the employer",
    staffing: "May be handled by the staffing provider",
  },
  {
    dimension: "Daily supervision",
    recruitment: "Typically the hiring business",
    staffing: "Depends on operating arrangements",
  },
  {
    dimension: "Commercial structure",
    recruitment: "May be success-based or fee-based",
    staffing: "Often involves ongoing service charges",
  },
  {
    dimension: "Worker replacement",
    recruitment: "Subject to recruitment agreement",
    staffing: "Subject to staffing agreement",
  },
  {
    dimension: "Compliance responsibilities",
    recruitment: "Depend on employer obligations and contracts",
    staffing: "Depend on contracts and applicable law",
  },
  {
    dimension: "Suitable use cases",
    recruitment: "Direct hiring and employer-managed teams",
    staffing: "Outsourced or contract-based workforce arrangements",
  },
] as const;

export const frontlineRecruitmentVsStaffingFaqs = [
  {
    question: "What is the difference between recruitment and staffing?",
    answer:
      "Recruitment primarily focuses on finding candidates, while staffing can involve supplying workers under a contractual workforce arrangement.",
  },
  {
    question: "Is recruitment always cheaper than staffing?",
    answer:
      "No. Costs depend on fees, employment arrangements, worker management, duration and contractual obligations.",
  },
  {
    question: "Does a recruitment agency employ the workers it places?",
    answer:
      "Not necessarily. In direct recruitment, the hiring business generally establishes the worker relationship.",
  },
  {
    question: "Is GigKaro a staffing company?",
    answer:
      "GigKaro's stated proposition focuses on gig and frontline recruitment. Any additional service scope must be separately confirmed.",
  },
  {
    question: "Which model is better for multi-city frontline hiring?",
    answer:
      "The appropriate model depends on who will employ, supervise, pay and manage the workers across locations.",
  },
] as const;
