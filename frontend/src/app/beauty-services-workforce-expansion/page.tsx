import type { Metadata } from "next";
import { BeautyServicesWorkforceExpansionPage } from "@/features/beauty-services-workforce-expansion";
import {
  beautyServicesWorkforceExpansionDescription,
  beautyServicesWorkforceExpansionPath,
  beautyServicesWorkforceExpansionTitle,
  beautyServicesWorkforceExpansionFaqs,
} from "@/data/beauty-services-workforce-expansion";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = beautyServicesWorkforceExpansionTitle;
const description = beautyServicesWorkforceExpansionDescription;
const path = beautyServicesWorkforceExpansionPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function beautyServicesWorkforceExpansionGraph() {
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
            name: "Beauty Services Workforce Expansion",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: beautyServicesWorkforceExpansionFaqs.map((item) => ({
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
          __html: JSON.stringify(beautyServicesWorkforceExpansionGraph()),
        }}
      />
      <BeautyServicesWorkforceExpansionPage />
    </>
  );
}
