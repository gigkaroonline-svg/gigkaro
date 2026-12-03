import type { Metadata } from "next";
import { FrontlineWorkforceAttritionPlanningPage } from "@/features/frontline-workforce-attrition-planning";
import {
  frontlineWorkforceAttritionPlanningDescription,
  frontlineWorkforceAttritionPlanningPath,
  frontlineWorkforceAttritionPlanningTitle,
  frontlineWorkforceAttritionPlanningFaqs,
} from "@/data/frontline-workforce-attrition-planning";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = frontlineWorkforceAttritionPlanningTitle;
const description = frontlineWorkforceAttritionPlanningDescription;
const path = frontlineWorkforceAttritionPlanningPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function frontlineWorkforceAttritionPlanningGraph() {
  return {
    "@context": "https://schema.org",
    "@graph": [
      {
        "@type": "WebPage",
        "@id": `${url}#webpage`,
        url,
        name: title,
        description,
        isPartOf: { "@id": `${siteOrigin}/#website` },
        about: { "@id": `${siteOrigin}/#organization` },
        inLanguage: "en-IN",
        publisher: { "@id": `${siteOrigin}/#organization` },
      },
      {
        "@type": "BreadcrumbList",
        "@id": `${url}#breadcrumb`,
        itemListElement: [
          {
            "@type": "ListItem",
            position: 1,
            name: "Home",
            item: `${siteOrigin}/`,
          },
          {
            "@type": "ListItem",
            position: 2,
            name: "Frontline Workforce Attrition Planning",
            item: url,
          },
        ],
      },
      {
        "@type": "SoftwareApplication",
        "@id": `${url}#software`,
        name: "Frontline Replacement Hiring Estimator",
        applicationCategory: "BusinessApplication",
        operatingSystem: "Web",
        description:
          "Estimate frontline replacement hiring needs using current headcount, expected attrition rate, planned additional positions and approved vacancies.",
        url,
        offers: {
          "@type": "Offer",
          price: "0",
          priceCurrency: "INR",
        },
        publisher: { "@id": `${siteOrigin}/#organization` },
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: frontlineWorkforceAttritionPlanningFaqs.map((item) => ({
          "@type": "Question",
          name: item.question,
          acceptedAnswer: {
            "@type": "Answer",
            text: item.answer,
          },
        })),
      },
    ],
  };
}

export default function Page() {
  return (
    <>
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{
          __html: JSON.stringify(frontlineWorkforceAttritionPlanningGraph()),
        }}
      />
      <FrontlineWorkforceAttritionPlanningPage />
    </>
  );
}
