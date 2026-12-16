import type { Metadata } from "next";

import { env } from "@/shared/config/env";
import { getDictionary, resolveLocale } from "@/shared/i18n/get-dictionary";

type Props = { params: Promise<{ locale: string }> };

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { download } = getDictionary(await resolveLocale(params));
  return { title: download.title, description: download.subtitle };
}

export default async function DownloadPage({ params }: Props) {
  const { download } = getDictionary(await resolveLocale(params));

  return (
    <section className="hero">
      <h1>{download.title}</h1>
      <p>{download.subtitle}</p>
      <ul className="benefits">
        {download.benefits.map((benefit) => (
          <li key={benefit}>{benefit}</li>
        ))}
      </ul>
      {env.googlePlayUrl ? (
        <a className="button" href={env.googlePlayUrl} rel="noopener noreferrer">
          {download.cta}
        </a>
      ) : (
        <p>{download.comingSoon}</p>
      )}
    </section>
  );
}
