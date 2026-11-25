import type { Metadata } from "next";
import { LogisticsHubStaffingPage } from "@/features/logistics-hub-staffing";
import {
  logisticsHubStaffingDescription,
  logisticsHubStaffingPath,
  logisticsHubStaffingTitle,
  logisticsHubStaffingFaqs,
} from "@/data/logistics-hub-staffing";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = logisticsHubStaffingTitle;
const description = logisticsHubStaffingDescription;
const path = logisticsHubStaffingPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function logisticsHubStaffingGraph() {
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
            name: "Logistics Hub Staffing",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: logisticsHubStaffingFaqs.map((item) => ({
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
          __html: JSON.stringify(logisticsHubStaffingGraph()),
        }}
      />
      <LogisticsHubStaffingPage />
    </>
  );
}
