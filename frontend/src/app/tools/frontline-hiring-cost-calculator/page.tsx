import type { Metadata } from "next";
import { FrontlineHiringCostCalculatorPage } from "@/features/frontline-hiring-cost-calculator";
import {
  frontlineHiringCostCalculatorDescription,
  frontlineHiringCostCalculatorPath,
  frontlineHiringCostCalculatorTitle,
  frontlineHiringCostCalculatorFaqs,
} from "@/data/frontline-hiring-cost-calculator";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = frontlineHiringCostCalculatorTitle;
const description = frontlineHiringCostCalculatorDescription;
const path = frontlineHiringCostCalculatorPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function frontlineHiringCostCalculatorGraph() {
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
            name: "Frontline Hiring Cost Calculator",
            item: url,
          },
        ],
      },
      {
        "@type": "SoftwareApplication",
        "@id": `${url}#software`,
        name: "Frontline Hiring Cost Calculator",
        applicationCategory: "BusinessApplication",
        operatingSystem: "Web",
        description,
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
        mainEntity: frontlineHiringCostCalculatorFaqs.map((item) => ({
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
          __html: JSON.stringify(frontlineHiringCostCalculatorGraph()),
        }}
      />
      <FrontlineHiringCostCalculatorPage />
    </>
  );
}
