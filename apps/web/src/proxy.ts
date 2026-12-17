import { NextResponse, type NextRequest } from "next/server";

import { defaultLocale } from "@/shared/i18n/config";
import { splitLocale } from "@/shared/i18n/routing";
import { contentSecurityPolicy } from "@/shared/security/csp";

export function proxy(request: NextRequest) {
  const { locale, path } = splitLocale(request.nextUrl.pathname);
  const url = request.nextUrl.clone();

  // One canonical URL per page: the default locale is never prefixed.
  if (locale === defaultLocale) {
    url.pathname = path;
    return NextResponse.redirect(url, 308);
  }

  const policy = contentSecurityPolicy({
    nonce: btoa(crypto.randomUUID()),
    development: process.env.NODE_ENV === "development",
    https: process.env.SITE_URL?.startsWith("https://") ?? false,
  });
  // Next reads the nonce from the request and puts it on its own scripts.
  const headers = new Headers(request.headers);
  headers.set("Content-Security-Policy", policy);
  const init = { request: { headers } };

  let response: NextResponse;
  if (locale) {
    response = NextResponse.next(init);
  } else {
    url.pathname = `/${defaultLocale}${path === "/" ? "" : path}`;
    response = NextResponse.rewrite(url, init);
  }
  response.headers.set("Content-Security-Policy", policy);
  return response;
}

export const config = {
  // Skip Next internals, API routes, logos and files with an extension.
  matcher: ["/((?!_next|api/|logos/|.*\\..*).*)"],
};
