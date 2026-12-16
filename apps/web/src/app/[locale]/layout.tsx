import type { Metadata, Viewport } from "next";
import localFont from "next/font/local";
import { connection } from "next/server";
import type { ReactNode } from "react";

import { usesSampleData } from "@/features/jobs/data/jobs-repository";
import { SiteHeader } from "@/shared/components/site-header";
import { env } from "@/shared/config/env";
import { themeColor } from "@/shared/design/theme-color";
import { directionOf, locales } from "@/shared/i18n/config";
import { getDictionary, resolveLocale } from "@/shared/i18n/get-dictionary";

import "../globals.css";

const poppins = localFont({
  src: [
    { path: "../../shared/fonts/Poppins-Regular.ttf", weight: "400" },
    { path: "../../shared/fonts/Poppins-Medium.ttf", weight: "500" },
    { path: "../../shared/fonts/Poppins-SemiBold.ttf", weight: "600" },
    { path: "../../shared/fonts/Poppins-Bold.ttf", weight: "700" },
  ],
  variable: "--font-poppins",
});

const brunoAce = localFont({ src: "../../shared/fonts/BrunoAceSC-Regular.ttf", variable: "--font-bruno" });

export const viewport: Viewport = { themeColor, viewportFit: "cover" };

type Props = { children: ReactNode; params: Promise<{ locale: string }> };

export function generateStaticParams() {
  return locales.map((locale) => ({ locale }));
}

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const dictionary = getDictionary(await resolveLocale(params));
  return {
    metadataBase: new URL(env.siteUrl),
    title: { default: dictionary.siteName, template: `%s | ${dictionary.siteName}` },
    description: dictionary.siteDescription,
    robots: usesSampleData ? { index: false, follow: false } : undefined,
  };
}

export default async function LocaleLayout({ children, params }: Props) {
  // Each response carries its own CSP nonce, so nothing is pre-rendered.
  await connection();
  const locale = await resolveLocale(params);

  const dictionary = getDictionary(locale);

  return (
    <html lang={locale} dir={directionOf(locale)} className={`${poppins.variable} ${brunoAce.variable}`}>
      <body>
        <a className="skip-link" href="#content">{dictionary.skipToContent}</a>
        <SiteHeader locale={locale} dictionary={dictionary} />
        {usesSampleData && <aside className="sample-banner">{dictionary.sampleData}</aside>}
        <main id="content" className="container">{children}</main>
        <footer className="site-footer">
          <div className="container">
            <strong>{dictionary.footer.rights}</strong>
            <span>{dictionary.footer.tagline}</span>
          </div>
        </footer>
      </body>
    </html>
  );
}
