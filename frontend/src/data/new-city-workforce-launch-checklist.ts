export const newCityWorkforceLaunchChecklistPath =
  "/resources/new-city-workforce-launch-checklist";

export const newCityWorkforceLaunchChecklistTitle =
  "New City Workforce Launch Checklist | GigKaro";

export const newCityWorkforceLaunchChecklistDescription =
  "Use a practical checklist to plan frontline workforce recruitment for a new city, including roles, locations, headcount and joining requirements.";

export const newCityWorkforceLaunchChecklistRoleOptions = [
  "Delivery Partners and Riders",
  "Warehouse Associates",
  "Pickers and Packers",
  "Retail Store Personnel",
  "Drivers",
  "Field Sales Personnel",
  "Hospitality and Food-Service Staff",
  "Home Services Professionals",
] as const;

export type ChecklistItem = {
  id: string;
  label: string;
};

export type ChecklistCategory = {
  id: string;
  letter: string;
  title: string;
  items: ChecklistItem[];
};

export const newCityWorkforceLaunchChecklistCategories: ChecklistCategory[] = [
  {
    id: "market-location",
    letter: "A",
    title: "Market and Location",
    items: [
      { id: "a1", label: "Target city confirmed." },
      { id: "a2", label: "Operating areas identified." },
      { id: "a3", label: "Worksite or service-zone locations documented." },
      {
        id: "a4",
        label: "Relevant local operating requirements reviewed.",
      },
    ],
  },
  {
    id: "workforce-roles",
    letter: "B",
    title: "Workforce Roles",
    items: [
      { id: "b1", label: "Required job categories defined." },
      { id: "b2", label: "Responsibilities documented." },
      { id: "b3", label: "Qualifications and eligibility specified." },
      { id: "b4", label: "Worker engagement model identified." },
    ],
  },
  {
    id: "hiring-volumes",
    letter: "C",
    title: "Hiring Volumes",
    items: [
      { id: "c1", label: "Headcount approved by role." },
      { id: "c2", label: "Headcount allocated by location." },
      { id: "c3", label: "Shift requirements confirmed." },
      { id: "c4", label: "Joining priorities established." },
    ],
  },
  {
    id: "compensation-conditions",
    letter: "D",
    title: "Compensation and Conditions",
    items: [
      { id: "d1", label: "Compensation approved." },
      { id: "d2", label: "Working hours documented." },
      { id: "d3", label: "Travel or vehicle requirements identified." },
      {
        id: "d4",
        label: "Relevant statutory and contractual obligations reviewed.",
      },
    ],
  },
  {
    id: "recruitment-preparation",
    letter: "E",
    title: "Recruitment Preparation",
    items: [
      { id: "e1", label: "Hiring briefs completed." },
      { id: "e2", label: "Candidate evaluation process assigned." },
      {
        id: "e3",
        label: "Interview or assessment responsibilities confirmed.",
      },
      { id: "e4", label: "Recruitment channels identified." },
    ],
  },
  {
    id: "operational-readiness",
    letter: "F",
    title: "Operational Readiness",
    items: [
      { id: "f1", label: "Training responsibilities assigned." },
      { id: "f2", label: "Equipment and workplace requirements reviewed." },
      { id: "f3", label: "Onboarding process prepared." },
      {
        id: "f4",
        label: "Reporting and supervision arrangements confirmed.",
      },
    ],
  },
];

export const newCityWorkforceLaunchChecklistUseCases = [
  {
    title: "New Retail Markets",
    body: "Store-level hiring preparation.",
  },
  {
    title: "Delivery Network Expansion",
    body: "Service-area workforce planning.",
  },
  {
    title: "Warehouse Launches",
    body: "Facility-level recruitment requirements.",
  },
  {
    title: "Home Services Expansion",
    body: "Professional hiring by category and neighborhood.",
  },
  {
    title: "Food-Service Expansion",
    body: "Restaurant and kitchen workforce planning.",
  },
] as const;

export const newCityWorkforceLaunchChecklistFaqs = [
  {
    question: "What should a new city workforce launch checklist include?",
    answer:
      "It should cover operating locations, roles, headcount, eligibility, compensation, recruitment and onboarding preparation.",
  },
  {
    question:
      "When should a business begin workforce planning for a new city?",
    answer:
      "Planning should begin once the operating model and initial location requirements are sufficiently defined.",
  },
  {
    question: "Does completing the checklist guarantee launch readiness?",
    answer:
      "No. The checklist supports planning and does not replace operational or legal validation.",
  },
  {
    question: "Can GigKaro support new city recruitment?",
    answer:
      "Businesses can submit suitable location-specific workforce requirements for assessment.",
  },
  {
    question: "Can I use the checklist for multiple cities?",
    answer:
      "The checklist can be completed separately for each city or market.",
  },
] as const;
