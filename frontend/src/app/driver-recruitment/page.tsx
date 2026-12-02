import type { Metadata } from "next";
import { DriverRecruitmentPage } from "@/features/driver-recruitment";
import {
  driverRecruitmentDescription,
  driverRecruitmentPath,
  driverRecruitmentTitle,
  driverRecruitmentFaqs,
} from "@/data/driver-recruitment";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = driverRecruitmentTitle;
const description = driverRecruitmentDescription;
const path = driverRecruitmentPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function driverRecruitmentGraph() {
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
            name: "Driver Recruitment",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: driverRecruitmentFaqs.map((item) => ({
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
          __html: JSON.stringify(driverRecruitmentGraph()),
        }}
      />
      <DriverRecruitmentPage />
    </>
  );
}
