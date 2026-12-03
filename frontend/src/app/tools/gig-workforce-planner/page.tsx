import type { Metadata } from "next";
import { GigWorkforcePlannerPage } from "@/features/gig-workforce-planner";
import {
  gigWorkforcePlannerDescription,
  gigWorkforcePlannerPath,
  gigWorkforcePlannerTitle,
  gigWorkforcePlannerFaqs,
} from "@/data/gig-workforce-planner";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = gigWorkforcePlannerTitle;
const description = gigWorkforcePlannerDescription;
const path = gigWorkforcePlannerPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function gigWorkforcePlannerGraph() {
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
            name: "Gig Workforce Planner",
            item: url,
          },
        ],
      },
      {
        "@type": "SoftwareApplication",
        "@id": `${url}#software`,
        name: "Gig Workforce Planner",
        applicationCategory: "BusinessApplication",
        operatingSystem: "Web",
        description,
        url,
        offers: {
          "@type": "Offer",
          price: "0",
          priceCurrency: "INR",
        },
        publisher: { "@id": `${siteOrigin}/#organization` },
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: gigWorkforcePlannerFaqs.map((item) => ({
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
          __html: JSON.stringify(gigWorkforcePlannerGraph()),
        }}
      />
      <GigWorkforcePlannerPage />
    </>
  );
}
