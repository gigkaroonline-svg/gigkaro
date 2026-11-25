import type { Metadata } from "next";
import { MultiCityWorkforceHiringPage } from "@/features/multi-city-workforce-hiring";
import {
  multiCityWorkforceHiringDescription,
  multiCityWorkforceHiringPath,
  multiCityWorkforceHiringTitle,
  multiCityWorkforceHiringFaqs,
} from "@/data/multi-city-workforce-hiring";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = multiCityWorkforceHiringTitle;
const description = multiCityWorkforceHiringDescription;
const path = multiCityWorkforceHiringPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function multiCityWorkforceHiringGraph() {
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
            name: "Multi-City Workforce Hiring",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: multiCityWorkforceHiringFaqs.map((item) => ({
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
          __html: JSON.stringify(multiCityWorkforceHiringGraph()),
        }}
      />
      <MultiCityWorkforceHiringPage />
    </>
  );
}
