import type { Metadata } from "next";
import { HyperlocalWorkforceInfrastructurePage } from "@/features/hyperlocal-workforce-infrastructure";
import {
  hyperlocalWorkforceInfrastructureDescription,
  hyperlocalWorkforceInfrastructureFaqs,
  hyperlocalWorkforceInfrastructurePath,
  hyperlocalWorkforceInfrastructureTitle,
} from "@/data/hyperlocal-workforce-infrastructure";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = hyperlocalWorkforceInfrastructureTitle;
const description = hyperlocalWorkforceInfrastructureDescription;
const path = hyperlocalWorkforceInfrastructurePath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function hyperlocalWorkforceInfrastructureGraph() {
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
            name: "Hyperlocal Workforce Infrastructure",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: hyperlocalWorkforceInfrastructureFaqs.map((item) => ({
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
          __html: JSON.stringify(hyperlocalWorkforceInfrastructureGraph()),
        }}
      />
      <HyperlocalWorkforceInfrastructurePage />
    </>
  );
}
