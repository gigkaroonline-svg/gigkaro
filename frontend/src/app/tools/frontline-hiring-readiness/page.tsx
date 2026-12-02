import type { Metadata } from "next";
import { FrontlineHiringReadinessPage } from "@/features/frontline-hiring-readiness";
import {
  frontlineHiringReadinessDescription,
  frontlineHiringReadinessPath,
  frontlineHiringReadinessTitle,
  frontlineHiringReadinessFaqs,
} from "@/data/frontline-hiring-readiness";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = frontlineHiringReadinessTitle;
const description = frontlineHiringReadinessDescription;
const path = frontlineHiringReadinessPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function frontlineHiringReadinessGraph() {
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
            name: "Tools",
            item: `${siteOrigin}/tools/gig-workforce-planner/`,
          },
          {
            "@type": "ListItem",
            position: 3,
            name: "Frontline Hiring Readiness",
            item: url,
          },
        ],
      },
      {
        "@type": "SoftwareApplication",
        "@id": `${url}#software`,
        name: "Frontline Hiring Readiness Assessment",
        applicationCategory: "BusinessApplication",
        operatingSystem: "Web",
        description:
          "Assess whether a frontline hiring requirement is ready for recruitment by reviewing roles, locations, headcount, eligibility and joining conditions.",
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
        mainEntity: frontlineHiringReadinessFaqs.map((item) => ({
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
          __html: JSON.stringify(frontlineHiringReadinessGraph()),
        }}
      />
      <FrontlineHiringReadinessPage />
    </>
  );
}
