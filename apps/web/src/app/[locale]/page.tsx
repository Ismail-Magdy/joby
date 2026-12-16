import Link from "next/link";

import { getDictionary, resolveLocale } from "@/shared/i18n/get-dictionary";
import { localizedPath } from "@/shared/i18n/routing";

export default async function HomePage({ params }: { params: Promise<{ locale: string }> }) {
  const locale = await resolveLocale(params);
  const { home } = getDictionary(locale);

  return (
    <section className="hero">
      <h1>{home.title}</h1>
      <p>{home.subtitle}</p>
      <Link className="button" href={localizedPath("/jobs", locale)}>
        {home.cta}
      </Link>
    </section>
  );
}
