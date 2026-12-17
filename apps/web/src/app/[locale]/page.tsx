import Link from "next/link";

import { JobCard } from "@/features/jobs/components/job-card";
import { getReference, latestJobs } from "@/features/jobs/data/jobs-repository";
import { categoryIcon } from "@/features/jobs/model/catalog";
import { Icon } from "@/shared/components/icon";
import { StatusMessage } from "@/shared/components/status-message";
import { getDictionary, resolveLocale } from "@/shared/i18n/get-dictionary";
import { localizedPath } from "@/shared/i18n/routing";

/** The latest jobs change over time, so this page is rendered per request. */
export const dynamic = "force-dynamic";

export default async function HomePage({ params }: { params: Promise<{ locale: string }> }) {
  const locale = await resolveLocale(params);
  const dictionary = getDictionary(locale);
  const { home, jobs: t } = dictionary;
  const jobsPath = localizedPath("/jobs", locale);
  const [latest, { categories }] = await Promise.all([latestJobs(4), getReference()]);

  return (
    <>
      <section className="hero">
        <h1>{home.title}</h1>
        <p>{home.subtitle}</p>
        <form className="search" role="search" action={jobsPath}>
          <label className="visually-hidden" htmlFor="home-search">{t.searchLabel}</label>
          <input id="home-search" className="input" type="search" name="q" maxLength={100} placeholder={t.searchPlaceholder} />
          <button className="button" type="submit">
            <Icon name="search" />
            <span>{t.search}</span>
          </button>
        </form>
      </section>

      <section className="block">
        <h2>{home.categories}</h2>
        <ul className="category-grid">
          {categories.map((category) => (
            <li key={category.id}>
              <Link className="category-tile" href={`${jobsPath}?category=${category.id}`}>
                <Icon name={categoryIcon(category.id)} />
                {category.name[locale]}
              </Link>
            </li>
          ))}
        </ul>
      </section>

      <section className="block">
        <div className="block__head">
          <h2>{home.latest}</h2>
          <Link href={jobsPath}>{home.seeAll}</Link>
        </div>
        {latest.length === 0 ? (
          <StatusMessage title={t.emptyTitle} body={t.emptyBody} />
        ) : (
          <ul className="job-list job-list--grid">
            {latest.map((job) => (
              <JobCard key={job.id} job={job} locale={locale} dictionary={dictionary} href={`${jobsPath}?job=${job.id}`} />
            ))}
          </ul>
        )}
      </section>

      <section className="banner">
        <div>
          <h2>{home.bannerTitle}</h2>
          <p>{home.bannerBody}</p>
        </div>
        <Link className="button button--inverse" href={localizedPath("/download", locale)}>{t.getApp}</Link>
      </section>
    </>
  );
}
