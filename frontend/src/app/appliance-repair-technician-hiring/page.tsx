import type { Metadata } from "next";
import { ApplianceRepairTechnicianHiringPage } from "@/features/appliance-repair-technician-hiring";
import {
  applianceRepairTechnicianHiringDescription,
  applianceRepairTechnicianHiringPath,
  applianceRepairTechnicianHiringTitle,
  applianceRepairTechnicianHiringFaqs,
} from "@/data/appliance-repair-technician-hiring";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = applianceRepairTechnicianHiringTitle;
const description = applianceRepairTechnicianHiringDescription;
const path = applianceRepairTechnicianHiringPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function applianceRepairTechnicianHiringGraph() {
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
            name: "Appliance Repair Technician Hiring",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: applianceRepairTechnicianHiringFaqs.map((item) => ({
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
          __html: JSON.stringify(applianceRepairTechnicianHiringGraph()),
        }}
      />
      <ApplianceRepairTechnicianHiringPage />
    </>
  );
}
