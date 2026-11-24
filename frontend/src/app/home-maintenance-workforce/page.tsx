import type { Metadata } from "next";
import { HomeMaintenanceWorkforcePage } from "@/features/home-maintenance-workforce";
import {
  homeMaintenanceWorkforceDescription,
  homeMaintenanceWorkforceFaqs,
  homeMaintenanceWorkforcePath,
  homeMaintenanceWorkforceTitle,
} from "@/data/home-maintenance-workforce";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = homeMaintenanceWorkforceTitle;
const description = homeMaintenanceWorkforceDescription;
const path = homeMaintenanceWorkforcePath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function homeMaintenanceWorkforceGraph() {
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
            name: "Home Maintenance Workforce Hiring",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: homeMaintenanceWorkforceFaqs.map((item) => ({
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
          __html: JSON.stringify(homeMaintenanceWorkforceGraph()),
        }}
      />
      <HomeMaintenanceWorkforcePage />
    </>
  );
}
