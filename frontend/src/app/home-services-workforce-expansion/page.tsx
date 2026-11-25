import type { Metadata } from "next";
import { HomeServicesWorkforceExpansionPage } from "@/features/home-services-workforce-expansion";
import {
  homeServicesWorkforceExpansionDescription,
  homeServicesWorkforceExpansionPath,
  homeServicesWorkforceExpansionTitle,
  homeServicesWorkforceExpansionFaqs,
} from "@/data/home-services-workforce-expansion";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = homeServicesWorkforceExpansionTitle;
const description = homeServicesWorkforceExpansionDescription;
const path = homeServicesWorkforceExpansionPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function homeServicesWorkforceExpansionGraph() {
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
            name: "Home Services Workforce Expansion",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: homeServicesWorkforceExpansionFaqs.map((item) => ({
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
          __html: JSON.stringify(homeServicesWorkforceExpansionGraph()),
        }}
      />
      <HomeServicesWorkforceExpansionPage />
    </>
  );
}
