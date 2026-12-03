import type { Metadata } from "next";
import { FrontlineRecruitmentVsStaffingPage } from "@/features/frontline-recruitment-vs-staffing";
import {
  frontlineRecruitmentVsStaffingDescription,
  frontlineRecruitmentVsStaffingPath,
  frontlineRecruitmentVsStaffingTitle,
  frontlineRecruitmentVsStaffingFaqs,
} from "@/data/frontline-recruitment-vs-staffing";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = frontlineRecruitmentVsStaffingTitle;
const description = frontlineRecruitmentVsStaffingDescription;
const path = frontlineRecruitmentVsStaffingPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function frontlineRecruitmentVsStaffingGraph() {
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
            name: "Frontline Recruitment vs Staffing",
            item: url,
          },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        mainEntity: frontlineRecruitmentVsStaffingFaqs.map((item) => ({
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
          __html: JSON.stringify(frontlineRecruitmentVsStaffingGraph()),
        }}
      />
      <FrontlineRecruitmentVsStaffingPage />
    </>
  );
}
