import { NextResponse, type NextRequest } from "next/server";

import { defaultLocale } from "@/shared/i18n/config";
import { splitLocale } from "@/shared/i18n/routing";

export function proxy(request: NextRequest) {
  const { locale, path } = splitLocale(request.nextUrl.pathname);
  const url = request.nextUrl.clone();

  // One canonical URL per page: the default locale is never prefixed.
  if (locale === defaultLocale) {
    url.pathname = path;
    return NextResponse.redirect(url, 308);
  }
  if (locale) return NextResponse.next();

  url.pathname = `/${defaultLocale}${path === "/" ? "" : path}`;
  return NextResponse.rewrite(url);
}

export const config = {
  // Skip Next internals and files with an extension.
  matcher: ["/((?!_next|.*\\..*).*)"],
};
