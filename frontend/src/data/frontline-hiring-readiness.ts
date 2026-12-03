export const frontlineHiringReadinessPath =
  "/tools/frontline-hiring-readiness";

export const frontlineHiringReadinessTitle =
  "Frontline Hiring Readiness Assessment Tool | GigKaro";

export const frontlineHiringReadinessDescription =
  "Assess whether your frontline hiring requirement is ready for recruitment. Review roles, locations, headcount, eligibility and joining conditions.";

export const frontlineHiringReadinessRoleOptions = [
  "Delivery Partners and Riders",
  "Warehouse Associates",
  "Pickers and Packers",
  "Retail Store Personnel",
  "Drivers",
  "Field Sales Personnel",
  "Hospitality and Food-Service Staff",
  "Home Services Professionals",
] as const;

export type ReadinessAnswer = "yes" | "partially" | "no";

export type ReadinessQuestion = {
  id: string;
  number: number;
  prompt: string;
  action: string;
};

export const frontlineHiringReadinessQuestions: ReadinessQuestion[] = [
  {
    id: "roles",
    number: 1,
    prompt: "Are the required job roles clearly defined?",
    action: "Define the role responsibilities.",
  },
  {
    id: "locations",
    number: 2,
    prompt: "Are the work locations confirmed?",
    action: "Confirm worksite locations.",
  },
  {
    id: "headcount",
    number: 3,
    prompt: "Is the required headcount approved?",
    action: "Approve required headcount.",
  },
  {
    id: "compensation",
    number: 4,
    prompt: "Are compensation and engagement conditions confirmed?",
    action: "Finalize compensation.",
  },
  {
    id: "eligibility",
    number: 5,
    prompt: "Are qualifications and eligibility requirements documented?",
    action: "Document eligibility.",
  },
  {
    id: "shifts",
    number: 6,
    prompt: "Are shift or working-hour requirements defined?",
    action: "Confirm working schedules.",
  },
  {
    id: "joining",
    number: 7,
    prompt: "Is the expected joining period identified?",
    action: "Set joining expectations.",
  },
  {
    id: "evaluation",
    number: 8,
    prompt: "Is the employer's candidate evaluation process assigned?",
    action: "Assign candidate evaluation responsibilities.",
  },
];

export const frontlineHiringReadinessAnswerScores: Record<
  ReadinessAnswer,
  number
> = {
  yes: 2,
  partially: 1,
  no: 0,
};

export const frontlineHiringReadinessMaxScore = 16;

export type ReadinessBand = {
  id: "definition-needed" | "partially-prepared" | "largely-prepared";
  min: number;
  max: number;
  title: string;
  body: string;
};

export const frontlineHiringReadinessBands: ReadinessBand[] = [
  {
    id: "definition-needed",
    min: 0,
    max: 5,
    title: "Requirement Definition Needed",
    body: "Several important hiring details are incomplete.",
  },
  {
    id: "partially-prepared",
    min: 6,
    max: 11,
    title: "Partially Prepared",
    body: "Some requirements are clear, but additional decisions are needed.",
  },
  {
    id: "largely-prepared",
    min: 12,
    max: 16,
    title: "Largely Prepared",
    body: "Most core hiring details have been defined.",
  },
];

export const frontlineHiringReadinessFaqs = [
  {
    question: "What is hiring readiness?",
    answer:
      "Hiring readiness describes how clearly a business has defined the roles, locations, headcount and conditions required before recruitment.",
  },
  {
    question: "Does a high readiness score guarantee successful hiring?",
    answer:
      "No. The score reflects planning completeness, not candidate availability or hiring outcomes.",
  },
  {
    question: "Can the assessment support bulk hiring?",
    answer:
      "Yes. Employers can use the criteria when preparing high-volume workforce requirements.",
  },
  {
    question:
      "Does GigKaro automatically recruit candidates after the assessment?",
    answer:
      "No. Recruitment requires a separate employer enquiry and assessment.",
  },
  {
    question: "Can I improve my score?",
    answer:
      "Yes. Complete missing requirements and reassess using the same criteria.",
  },
] as const;
