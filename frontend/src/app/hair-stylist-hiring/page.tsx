import type { Metadata } from "next";
import { HairStylistHiringPage } from "@/features/hair-stylist-hiring";
import {
  hairStylistHiringDescription,
  hairStylistHiringPath,
  hairStylistHiringTitle,
  hairStylistHiringFaqs,
} from "@/data/hair-stylist-hiring";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = hairStylistHiringTitle;
const description = hairStylistHiringDescription;
const path = hairStylistHiringPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function hairStylistHiringGraph() {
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
            name: "Hair Stylist Recruitment",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: hairStylistHiringFaqs.map((item) => ({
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
          __html: JSON.stringify(hairStylistHiringGraph()),
        }}
      />
      <HairStylistHiringPage />
    </>
  );
}
