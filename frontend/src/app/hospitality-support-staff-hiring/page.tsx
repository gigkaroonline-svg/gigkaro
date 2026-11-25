import type { Metadata } from "next";
import { HospitalitySupportStaffHiringPage } from "@/features/hospitality-support-staff-hiring";
import {
  hospitalitySupportStaffHiringDescription,
  hospitalitySupportStaffHiringPath,
  hospitalitySupportStaffHiringTitle,
  hospitalitySupportStaffHiringFaqs,
} from "@/data/hospitality-support-staff-hiring";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = hospitalitySupportStaffHiringTitle;
const description = hospitalitySupportStaffHiringDescription;
const path = hospitalitySupportStaffHiringPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function hospitalitySupportStaffHiringGraph() {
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
            name: "Hospitality Support Staff Hiring",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: hospitalitySupportStaffHiringFaqs.map((item) => ({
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
          __html: JSON.stringify(hospitalitySupportStaffHiringGraph()),
        }}
      />
      <HospitalitySupportStaffHiringPage />
    </>
  );
}
