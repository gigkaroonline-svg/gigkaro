import type { Metadata } from "next";
import { AcTechnicianHiringPage } from "@/features/ac-technician-hiring";
import {
  acTechnicianHiringDescription,
  acTechnicianHiringPath,
  acTechnicianHiringTitle,
} from "@/data/ac-technician-hiring";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = acTechnicianHiringTitle;
const description = acTechnicianHiringDescription;
const path = acTechnicianHiringPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function acTechnicianHiringGraph() {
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
            name: "AC Technician Hiring",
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
          __html: JSON.stringify(acTechnicianHiringGraph()),
        }}
      />
      <AcTechnicianHiringPage />
    </>
  );
}
