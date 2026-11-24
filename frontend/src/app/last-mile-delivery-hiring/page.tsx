import type { Metadata } from "next";
import { LastMileDeliveryHiringPage } from "@/features/last-mile-delivery-hiring";
import {
  lastMileDeliveryHiringDescription,
  lastMileDeliveryHiringPath,
  lastMileDeliveryHiringTitle,
} from "@/data/last-mile-delivery-hiring";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = lastMileDeliveryHiringTitle;
const description = lastMileDeliveryHiringDescription;
const path = lastMileDeliveryHiringPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function lastMileDeliveryHiringGraph() {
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
            name: "Last-Mile Delivery Hiring",
            item: url,
          },
        ],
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
          __html: JSON.stringify(lastMileDeliveryHiringGraph()),
        }}
      />
      <LastMileDeliveryHiringPage />
    </>
  );
}
