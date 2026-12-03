import type { Metadata } from "next";
import { MultiStoreWorkforceExpansionPage } from "@/features/multi-store-workforce-expansion";
import {
  multiStoreWorkforceExpansionDescription,
  multiStoreWorkforceExpansionPath,
  multiStoreWorkforceExpansionTitle,
  multiStoreWorkforceExpansionFaqs,
} from "@/data/multi-store-workforce-expansion";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = multiStoreWorkforceExpansionTitle;
const description = multiStoreWorkforceExpansionDescription;
const path = multiStoreWorkforceExpansionPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function multiStoreWorkforceExpansionGraph() {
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
            name: "Multi-Store Workforce Expansion",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: multiStoreWorkforceExpansionFaqs.map((item) => ({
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
          __html: JSON.stringify(multiStoreWorkforceExpansionGraph()),
        }}
      />
      <MultiStoreWorkforceExpansionPage />
    </>
  );
}
