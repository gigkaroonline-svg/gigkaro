import type { MetadataRoute } from "next";
import { siteOrigin } from "@/lib/metadata";

/** Private / shell routes — keep out of SEO and AI crawls. */
const privatePaths = [
  "/admin/",
  "/employer/",
  "/candidate/",
  "/login/",
  "/register/",
  "/verify-otp/",
  "/job/local/",
  "/job/view/",
  "/blog/view/",
  "/locations/view/",
];

/**
 * Answer / generative engines that should read public pages for AEO + GEO.
 * Same disallow list as everyone else — public content stays open.
 */
const aiAgents = [
  "GPTBot",
  "ChatGPT-User",
  "OAI-SearchBot",
  "ClaudeBot",
  "anthropic-ai",
  "PerplexityBot",
  "Google-Extended",
  "Applebot-Extended",
  "CCBot",
  "Bytespider",
  "meta-externalagent",
  "FacebookBot",
];

export default function robots(): MetadataRoute.Robots {
  return {
    rules: [
      {
        userAgent: "*",
        allow: "/",
        disallow: privatePaths,
      },
      {
        userAgent: aiAgents,
        allow: "/",
        disallow: privatePaths,
      },
    ],
    host: siteOrigin.replace(/^https?:\/\//, ""),
    sitemap: `${siteOrigin}/sitemap.xml`,
  };
}
