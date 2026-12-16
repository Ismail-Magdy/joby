import { defaultLocale, isLocale, type Locale } from "./config.ts";

/** Splits `/ar/jobs` into `{ locale: "ar", path: "/jobs" }`. */
export function splitLocale(pathname: string): { locale: Locale | null; path: string } {
  const [, first = "", ...rest] = pathname.split("/");
  if (!isLocale(first)) return { locale: null, path: pathname };
  return { locale: first, path: `/${rest.join("/")}` };
}

/** Public URL path for `path` in `locale`. The default locale has no prefix. */
export function localizedPath(path: string, locale: Locale): string {
  if (locale === defaultLocale) return path;
  return path === "/" ? `/${locale}` : `/${locale}${path}`;
}
