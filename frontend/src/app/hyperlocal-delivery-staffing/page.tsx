import type { Metadata } from "next";
import { HyperlocalDeliveryStaffingPage } from "@/features/hyperlocal-delivery-staffing";
import {
  hyperlocalDeliveryStaffingDescription,
  hyperlocalDeliveryStaffingPath,
  hyperlocalDeliveryStaffingTitle,
  hyperlocalDeliveryStaffingFaqs,
} from "@/data/hyperlocal-delivery-staffing";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = hyperlocalDeliveryStaffingTitle;
const description = hyperlocalDeliveryStaffingDescription;
const path = hyperlocalDeliveryStaffingPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function hyperlocalDeliveryStaffingGraph() {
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
            name: "Hyperlocal Delivery Staffing",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: hyperlocalDeliveryStaffingFaqs.map((item) => ({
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
          __html: JSON.stringify(hyperlocalDeliveryStaffingGraph()),
        }}
      />
      <HyperlocalDeliveryStaffingPage />
    </>
  );
}
