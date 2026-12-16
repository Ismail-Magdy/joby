export const locales = ["en", "ar"] as const;

export type Locale = (typeof locales)[number];

/**
 * Served without a URL prefix, so `/jobs?job=ID` works as a share link.
 * Temporary default: see docs/architecture/OPEN_DECISIONS.md.
 */
export const defaultLocale: Locale = "en";

export function isLocale(value: string): value is Locale {
  return (locales as readonly string[]).includes(value);
}

export function directionOf(locale: Locale): "ltr" | "rtl" {
  return locale === "ar" ? "rtl" : "ltr";
}
