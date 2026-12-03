import type { Metadata } from "next";
import { PlumberHiringPage } from "@/features/plumber-hiring";
import {
  plumberHiringDescription,
  plumberHiringPath,
  plumberHiringTitle,
  plumberHiringFaqs,
} from "@/data/plumber-hiring";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = plumberHiringTitle;
const description = plumberHiringDescription;
const path = plumberHiringPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function plumberHiringGraph() {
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
            name: "Plumber Hiring",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: plumberHiringFaqs.map((item) => ({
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
          __html: JSON.stringify(plumberHiringGraph()),
        }}
      />
      <PlumberHiringPage />
    </>
  );
}
