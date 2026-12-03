import type { Metadata } from "next";
import { NewCityWorkforceLaunchChecklistPage } from "@/features/new-city-workforce-launch-checklist";
import {
  newCityWorkforceLaunchChecklistDescription,
  newCityWorkforceLaunchChecklistPath,
  newCityWorkforceLaunchChecklistTitle,
  newCityWorkforceLaunchChecklistFaqs,
} from "@/data/new-city-workforce-launch-checklist";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = newCityWorkforceLaunchChecklistTitle;
const description = newCityWorkforceLaunchChecklistDescription;
const path = newCityWorkforceLaunchChecklistPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function newCityWorkforceLaunchChecklistGraph() {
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
            name: "Resources",
            item: `${siteOrigin}/hire/`,
          },
          {
            "@type": "ListItem",
            position: 3,
            name: "New City Workforce Launch Checklist",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: newCityWorkforceLaunchChecklistFaqs.map((item) => ({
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
          __html: JSON.stringify(newCityWorkforceLaunchChecklistGraph()),
        }}
      />
      <NewCityWorkforceLaunchChecklistPage />
    </>
  );
}
