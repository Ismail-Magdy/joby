import Image from "next/image";
import Link from "next/link";
import { Suspense } from "react";

import type { Locale } from "@/shared/i18n/config";
import type { Dictionary } from "@/shared/i18n/dictionaries/en";
import { localizedPath } from "@/shared/i18n/routing";

import { LocaleSwitcher } from "./locale-switcher";
import { SiteNav } from "./site-nav";

export function SiteHeader({ locale, dictionary }: { locale: Locale; dictionary: Dictionary }) {
  const { nav, siteName } = dictionary;

  return (
    <>
      <header className="site-header">
        <div className="container site-header__inner">
          <Link href={localizedPath("/", locale)}>
            <Image className="site-header__logo" src="/joby_logo.svg" alt={siteName} width={115} height={52} unoptimized priority />
          </Link>
          <div className="site-header__end">
            <SiteNav locale={locale} labels={nav} variant="top" />
            <Suspense>
              <LocaleSwitcher locale={locale} label={nav.switchLocale} />
            </Suspense>
          </div>
        </div>
      </header>
      <SiteNav locale={locale} labels={nav} variant="bottom" />
    </>
  );
}
