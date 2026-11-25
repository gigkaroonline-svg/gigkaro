import type { Metadata } from "next";
import { DarkStoreStaffingPage } from "@/features/dark-store-staffing";
import {
  darkStoreStaffingDescription,
  darkStoreStaffingPath,
  darkStoreStaffingTitle,
  darkStoreStaffingFaqs,
} from "@/data/dark-store-staffing";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = darkStoreStaffingTitle;
const description = darkStoreStaffingDescription;
const path = darkStoreStaffingPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function darkStoreStaffingGraph() {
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
            name: "Dark Store Staffing",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: darkStoreStaffingFaqs.map((item) => ({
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
          __html: JSON.stringify(darkStoreStaffingGraph()),
        }}
      />
      <DarkStoreStaffingPage />
    </>
  );
}
