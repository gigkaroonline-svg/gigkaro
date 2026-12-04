import type { Metadata } from "next";
import Script from "next/script";
import { Suspense } from "react";
import "@fontsource/inter/latin-400.css";
import "@fontsource/inter/latin-500.css";
import "@fontsource/inter/latin-600.css";
import "@fontsource/inter/latin-700.css";
import "@/styles/globals.css";
import { MainHeader, Footer, MobileNav } from "@/components/layout";
import { WebMCP } from "@/components/webmcp";
import { FirstPartyAnalytics } from "@/components/first-party-analytics";
import { DemoProvider } from "@/hooks/use-demo-store";
import { AuthProvider } from "@/hooks/use-auth";
import { ogImage, siteOrigin, siteSchema } from "@/lib/metadata";

const description =
  "Kaam Karo. Kamao. Find nearby delivery, warehouse, logistics and field opportunities by pincode.";

export const metadata: Metadata = {
  metadataBase: new URL(siteOrigin),
  title: {
    default: "GigKaro — Find Gig Jobs Near You",
    template: "%s | GigKaro",
  },
  description,
  icons: { icon: "/favicon.svg" },
  robots: { index: true, follow: true },
  openGraph: {
    title: "GigKaro — Find Gig Jobs Near You",
    description: "Good work. Closer to home.",
    type: "website",
    siteName: "GigKaro",
    url: siteOrigin,
    images: [ogImage],
  },
  twitter: {
    card: "summary_large_image",
    title: "GigKaro — Find Gig Jobs Near You",
    images: [ogImage.url],
  },
};
export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en-IN">
      <body>
        <Script
          id="google-gtag-js"
          strategy="beforeInteractive"
          {...({
            src: "https://www.googletagmanager.com/gtag/js?id=G-4P3BVSX9C2",
          } as Record<string, string>)}
        />
        <Script id="google-tag" strategy="beforeInteractive">
          {`
            window.dataLayer = window.dataLayer || [];
            function gtag(){dataLayer.push(arguments);}
            gtag('js', new Date());
            gtag('config', 'G-4P3BVSX9C2');
          `}
        </Script>
        <script
          type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(siteSchema()) }}
        />
        <DemoProvider>
          <AuthProvider>
            <Suspense fallback={null}>
              <FirstPartyAnalytics />
            </Suspense>
            <WebMCP />
            <a className="skip-link" href="#main">
              Skip to content
            </a>
            <MainHeader />
            <main id="main">{children}</main>
            <Footer />
            <MobileNav />
          </AuthProvider>
        </DemoProvider>
      </body>
    </html>
  );
}
