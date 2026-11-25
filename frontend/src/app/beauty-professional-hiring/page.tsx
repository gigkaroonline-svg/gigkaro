import type { Metadata } from "next";
import { BeautyProfessionalHiringPage } from "@/features/beauty-professional-hiring";
import {
  beautyProfessionalHiringDescription,
  beautyProfessionalHiringPath,
  beautyProfessionalHiringTitle,
  beautyProfessionalHiringFaqs,
} from "@/data/beauty-professional-hiring";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = beautyProfessionalHiringTitle;
const description = beautyProfessionalHiringDescription;
const path = beautyProfessionalHiringPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function beautyProfessionalHiringGraph() {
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
            name: "Beauty Professional Hiring",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: beautyProfessionalHiringFaqs.map((item) => ({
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
          __html: JSON.stringify(beautyProfessionalHiringGraph()),
        }}
      />
      <BeautyProfessionalHiringPage />
    </>
  );
}
