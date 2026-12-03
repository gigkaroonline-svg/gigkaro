import type { Metadata } from "next";
import { SpaWellnessStaffHiringPage } from "@/features/spa-wellness-staff-hiring";
import {
  spaWellnessStaffHiringDescription,
  spaWellnessStaffHiringPath,
  spaWellnessStaffHiringTitle,
  spaWellnessStaffHiringFaqs,
} from "@/data/spa-wellness-staff-hiring";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = spaWellnessStaffHiringTitle;
const description = spaWellnessStaffHiringDescription;
const path = spaWellnessStaffHiringPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function spaWellnessStaffHiringGraph() {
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
            name: "Spa & Wellness Staff Recruitment",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: spaWellnessStaffHiringFaqs.map((item) => ({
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
          __html: JSON.stringify(spaWellnessStaffHiringGraph()),
        }}
      />
      <SpaWellnessStaffHiringPage />
    </>
  );
}
