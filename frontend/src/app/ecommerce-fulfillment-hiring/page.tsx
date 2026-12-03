import type { Metadata } from "next";
import { EcommerceFulfillmentHiringPage } from "@/features/ecommerce-fulfillment-hiring";
import {
  ecommerceFulfillmentHiringDescription,
  ecommerceFulfillmentHiringPath,
  ecommerceFulfillmentHiringTitle,
  ecommerceFulfillmentHiringFaqs,
} from "@/data/ecommerce-fulfillment-hiring";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = ecommerceFulfillmentHiringTitle;
const description = ecommerceFulfillmentHiringDescription;
const path = ecommerceFulfillmentHiringPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function ecommerceFulfillmentHiringGraph() {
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
            name: "E-Commerce Fulfillment Hiring",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: ecommerceFulfillmentHiringFaqs.map((item) => ({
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
          __html: JSON.stringify(ecommerceFulfillmentHiringGraph()),
        }}
      />
      <EcommerceFulfillmentHiringPage />
    </>
  );
}
