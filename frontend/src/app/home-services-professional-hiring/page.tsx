import type { Metadata } from "next";
import { HomeServicesProfessionalHiringPage } from "@/features/home-services-professional-hiring";
import {
  homeServicesProfessionalHiringDescription,
  homeServicesProfessionalHiringPath,
  homeServicesProfessionalHiringTitle,
  homeServicesProfessionalHiringFaqs,
} from "@/data/home-services-professional-hiring";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = homeServicesProfessionalHiringTitle;
const description = homeServicesProfessionalHiringDescription;
const path = homeServicesProfessionalHiringPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function homeServicesProfessionalHiringGraph() {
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
            name: "Home Services Professional Hiring",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: homeServicesProfessionalHiringFaqs.map((item) => ({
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
          __html: JSON.stringify(homeServicesProfessionalHiringGraph()),
        }}
      />
      <HomeServicesProfessionalHiringPage />
    </>
  );
}
