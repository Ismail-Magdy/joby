import type { Metadata } from "next";
import Link from "next/link";

import { Icon, type IconName } from "@/shared/components/icon";
import { env } from "@/shared/config/env";
import { getDictionary, resolveLocale } from "@/shared/i18n/get-dictionary";
import { localizedPath } from "@/shared/i18n/routing";

type Props = { params: Promise<{ locale: string }> };

const icons: IconName[] = ["person", "games", "sparkle"];

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { download } = getDictionary(await resolveLocale(params));
  return { title: download.title, description: download.subtitle };
}

export default async function DownloadPage({ params }: Props) {
  const locale = await resolveLocale(params);
  const { download, jobs } = getDictionary(locale);

  return (
    <section className="hero">
      <span className="status__icon"><Icon name="phone" /></span>
      <h1>{download.title}</h1>
      <p>{download.subtitle}</p>
      <ul className="benefits">
        {download.benefits.map((benefit, index) => (
          <li key={benefit}>
            <Icon name={icons[index] ?? "check"} />
            {benefit}
          </li>
        ))}
      </ul>
      {env.googlePlayUrl ? (
        <a className="button" href={env.googlePlayUrl} rel="noopener noreferrer">{download.cta}</a>
      ) : (
        <p className="note"><Icon name="info" />{download.comingSoon}</p>
      )}
      <p>{download.androidOnly}</p>
      <Link href={localizedPath("/jobs", locale)}>{jobs.browseOpen}</Link>
    </section>
  );
}
