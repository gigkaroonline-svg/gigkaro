import type { Metadata } from "next";
import { BeauticianRecruitmentPage } from "@/features/beautician-recruitment";
import {
  beauticianRecruitmentDescription,
  beauticianRecruitmentPath,
  beauticianRecruitmentTitle,
} from "@/data/beautician-recruitment";
import { canonicalUrl, pageMetadata, siteOrigin } from "@/lib/metadata";

const title = beauticianRecruitmentTitle;
const description = beauticianRecruitmentDescription;
const path = beauticianRecruitmentPath;
const url = canonicalUrl(path);

export const metadata: Metadata = {
  ...pageMetadata(title, description, path),
  title: { absolute: title },
};

function beauticianRecruitmentGraph() {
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
            name: "Beautician Recruitment",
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
          __html: JSON.stringify(beauticianRecruitmentGraph()),
        }}
      />
      <BeauticianRecruitmentPage />
    </>
  );
}
