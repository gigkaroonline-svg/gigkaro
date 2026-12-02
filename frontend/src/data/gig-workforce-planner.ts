export const gigWorkforcePlannerPath = "/tools/gig-workforce-planner";

export const gigWorkforcePlannerTitle =
  "Gig Workforce Planner for Businesses | GigKaro";

export const gigWorkforcePlannerDescription =
  "Build a location-specific gig workforce hiring plan by role, headcount, shift and joining date. Explore GigKaro's workforce planning tool.";

export const gigWorkforcePlannerIndustries = [
  "Delivery and logistics",
  "Quick commerce",
  "Warehousing",
  "Retail",
  "Hospitality and food services",
  "Home services",
  "Field sales",
  "Other frontline operations",
] as const;

export const gigWorkforcePlannerRoleOptions = [
  "Delivery Partners and Riders",
  "Warehouse Associates",
  "Pickers and Packers",
  "Retail Store Personnel",
  "Drivers",
  "Field Sales Personnel",
  "Hospitality and Food-Service Staff",
  "Home Services Professionals",
] as const;

export const gigWorkforcePlannerRolesByIndustry: Record<
  string,
  readonly string[]
> = {
  "Delivery and logistics": [
    "Delivery Partners and Riders",
    "Drivers",
    "Warehouse Associates",
    "Pickers and Packers",
  ],
  "Quick commerce": [
    "Delivery Partners and Riders",
    "Pickers and Packers",
    "Warehouse Associates",
    "Retail Store Personnel",
  ],
  Warehousing: [
    "Warehouse Associates",
    "Pickers and Packers",
    "Drivers",
  ],
  Retail: [
    "Retail Store Personnel",
    "Store Promoters",
    "Merchandisers",
    "Drivers",
  ],
  "Hospitality and food services": [
    "Hospitality and Food-Service Staff",
    "Kitchen Support Staff",
    "Delivery Partners and Riders",
  ],
  "Home services": [
    "Home Services Professionals",
    "Technicians",
    "Field Coordinators",
  ],
  "Field sales": [
    "Field Sales Personnel",
    "Promoters",
    "Territory Executives",
  ],
  "Other frontline operations": [...gigWorkforcePlannerRoleOptions],
};

export const gigWorkforcePlannerShiftOptions = [
  "Day shift",
  "Night shift",
  "Rotational",
  "Flexible / gig",
  "Part-time",
  "To be confirmed",
] as const;

export const gigWorkforcePlannerEngagementOptions = [
  "Full-time employment",
  "Contract / temporary",
  "Gig / on-demand",
  "Part-time",
  "To be confirmed",
] as const;

export const gigWorkforcePlannerFaqs = [
  {
    question: "What is a gig workforce planner?",
    answer:
      "It is a tool that helps businesses organize workforce requirements by role, location, headcount and working conditions.",
  },
  {
    question: "Can the planner handle multiple locations?",
    answer:
      "Yes. The tool supports multiple cities and worksites in one hiring plan.",
  },
  {
    question: "Does the planner show available workers?",
    answer:
      "No. It organizes employer requirements and does not provide live candidate supply information.",
  },
  {
    question: "Can I download my workforce plan?",
    answer:
      "Yes. You can download a summary of all requirements you entered.",
  },
  {
    question: "Can I submit the plan to GigKaro?",
    answer:
      "Yes. Employers can share a completed requirement plan for recruitment assessment.",
  },
] as const;
