export const frontlineHiringCostCalculatorPath =
  "/tools/frontline-hiring-cost-calculator";

export const frontlineHiringCostCalculatorTitle =
  "Frontline Hiring Cost Calculator | GigKaro";

export const frontlineHiringCostCalculatorDescription =
  "Estimate frontline recruitment budgets using headcount, cost per hire and other planning inputs. Use GigKaro's hiring cost calculator for scenario planning.";

export const frontlineHiringCostCalculatorRoleOptions = [
  "Delivery Partners and Riders",
  "Warehouse Associates",
  "Pickers and Packers",
  "Retail Store Personnel",
  "Drivers",
  "Field Sales Personnel",
  "Hospitality and Food-Service Staff",
  "Home Services Professionals",
] as const;

export const frontlineHiringCostCalculatorFaqs = [
  {
    question: "What is cost per hire?",
    answer:
      "Cost per hire is the recruitment cost attributed to each successful hire, calculated using the costs included in the chosen methodology.",
  },
  {
    question: "How do I calculate total frontline hiring cost?",
    answer:
      "Multiply planned hires by estimated variable cost per hire, then add relevant fixed recruitment costs.",
  },
  {
    question: "Does this calculator show GigKaro's pricing?",
    answer:
      "No. It produces illustrative estimates using user-provided assumptions.",
  },
  {
    question: "Does the estimate include employee salaries?",
    answer:
      "Not in the core formula. Salary and other workforce costs should be modeled separately.",
  },
  {
    question: "Can I compare different hiring scenarios?",
    answer:
      "Yes. The tool supports multiple editable scenarios for comparison.",
  },
] as const;
