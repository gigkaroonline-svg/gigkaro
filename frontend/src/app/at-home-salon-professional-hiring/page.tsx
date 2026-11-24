import type { Metadata } from "next";
import { AtHomeSalonProfessionalHiringPage } from "@/features/at-home-salon-professional-hiring";
import {
  atHomeSalonProfessionalHiringDescription,
  atHomeSalonProfessionalHiringPath,
  atHomeSalonProfessionalHiringTitle,
} from "@/data/at-home-salon-professional-hiring";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = atHomeSalonProfessionalHiringTitle;
const description = atHomeSalonProfessionalHiringDescription;
const path = atHomeSalonProfessionalHiringPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function atHomeSalonProfessionalHiringGraph() {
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
            name: "At-Home Salon Professional Hiring",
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
          __html: JSON.stringify(atHomeSalonProfessionalHiringGraph()),
        }}
      />
      <AtHomeSalonProfessionalHiringPage />
    </>
  );
}
