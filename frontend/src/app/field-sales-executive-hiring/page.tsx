import type { Metadata } from "next";
import { FieldSalesExecutiveHiringPage } from "@/features/field-sales-executive-hiring";
import {
  fieldSalesExecutiveHiringDescription,
  fieldSalesExecutiveHiringPath,
  fieldSalesExecutiveHiringTitle,
  fieldSalesExecutiveHiringFaqs,
} from "@/data/field-sales-executive-hiring";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = fieldSalesExecutiveHiringTitle;
const description = fieldSalesExecutiveHiringDescription;
const path = fieldSalesExecutiveHiringPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function fieldSalesExecutiveHiringGraph() {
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
            name: "Field Sales Executive Hiring",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: fieldSalesExecutiveHiringFaqs.map((item) => ({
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
          __html: JSON.stringify(fieldSalesExecutiveHiringGraph()),
        }}
      />
      <FieldSalesExecutiveHiringPage />
    </>
  );
}
