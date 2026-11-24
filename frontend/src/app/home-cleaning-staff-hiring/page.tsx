import type { Metadata } from "next";
import { HomeCleaningStaffHiringPage } from "@/features/home-cleaning-staff-hiring";
import {
  homeCleaningStaffHiringDescription,
  homeCleaningStaffHiringPath,
  homeCleaningStaffHiringTitle,
} from "@/data/home-cleaning-staff-hiring";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = homeCleaningStaffHiringTitle;
const description = homeCleaningStaffHiringDescription;
const path = homeCleaningStaffHiringPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function homeCleaningStaffHiringGraph() {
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
            name: "Home Cleaning Staff Hiring",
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
          __html: JSON.stringify(homeCleaningStaffHiringGraph()),
        }}
      />
      <HomeCleaningStaffHiringPage />
    </>
  );
}
