import type { Metadata } from "next";
import { QsrStaffingPage } from "@/features/qsr-staffing";
import {
  qsrStaffingDescription,
  qsrStaffingPath,
  qsrStaffingTitle,
  qsrStaffingFaqs,
} from "@/data/qsr-staffing";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = qsrStaffingTitle;
const description = qsrStaffingDescription;
const path = qsrStaffingPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function qsrStaffingGraph() {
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
            name: "QSR Staffing",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: qsrStaffingFaqs.map((item) => ({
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
          __html: JSON.stringify(qsrStaffingGraph()),
        }}
      />
      <QsrStaffingPage />
    </>
  );
}
