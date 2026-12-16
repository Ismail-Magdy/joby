"use client";

import Link from "next/link";
import { usePathname, useSearchParams } from "next/navigation";

import type { Locale } from "@/shared/i18n/config";
import { localizedPath, splitLocale } from "@/shared/i18n/routing";

/** Switches language while staying on the same page, keeping `?job=`. */
export function LocaleSwitcher({ locale, label }: { locale: Locale; label: string }) {
  const { path } = splitLocale(usePathname());
  const query = useSearchParams().toString();
  const target: Locale = locale === "en" ? "ar" : "en";
  const href = `${localizedPath(path, target)}${query ? `?${query}` : ""}`;

  // A full navigation so <html lang/dir> is rendered again for the new locale.
  return (
    <Link className="nav-link" href={href} hrefLang={target} lang={target} prefetch={false}>
      {label}
    </Link>
  );
}
