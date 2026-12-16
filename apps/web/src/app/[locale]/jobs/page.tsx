import type { Metadata } from "next";
import Link from "next/link";

import { formatNumber } from "@/features/jobs/components/format";
import { JobCard } from "@/features/jobs/components/job-card";
import { JobDetailsView, JobUnavailable, jobTitleId } from "@/features/jobs/components/job-details";
import { JobModal } from "@/features/jobs/components/job-modal";
import { JobsBrowser, type FilterOptions } from "@/features/jobs/components/jobs-browser";
import { Pagination } from "@/features/jobs/components/pagination";
import { jobsRepository } from "@/features/jobs/data/jobs-repository";
import { categories, locations } from "@/features/jobs/model/catalog";
import { activeFilterCount, parseFilters, toQuery, usesRestrictedFilter } from "@/features/jobs/model/filters";
import { experienceLevels, jobTypes, workModes } from "@/features/jobs/model/job";
import { parseJobId, toShareMetadata } from "@/features/jobs/model/job-metadata";
import { StatusMessage } from "@/shared/components/status-message";
import { getDictionary, resolveLocale } from "@/shared/i18n/get-dictionary";
import { localizedPath } from "@/shared/i18n/routing";

type Props = {
  params: Promise<{ locale: string }>;
  searchParams: Promise<Record<string, string | string[] | undefined>>;
};

/**
 * Social crawlers request `/jobs?job=ID` and do not run scripts, so the
 * preview tags for a shared job are rendered here, on the server.
 */
export async function generateMetadata({ params, searchParams }: Props): Promise<Metadata> {
  const locale = await resolveLocale(params);
  const dictionary = getDictionary(locale);
  const jobId = parseJobId((await searchParams).job);
  // A failed lookup must not break the page: the error state renders below.
  const job = jobId ? await jobsRepository.findById(jobId).catch(() => null) : null;

  if (!job) return { title: dictionary.jobs.title };

  const share = toShareMetadata(job, locale, dictionary.jobs.lockedDescription);
  const images = share.imageUrl ? [share.imageUrl] : undefined;

  return {
    title: share.title,
    description: share.description,
    openGraph: {
      type: "website",
      siteName: dictionary.siteName,
      locale: locale === "ar" ? "ar_EG" : "en_US",
      url: `${localizedPath("/jobs", locale)}?job=${job.id}`,
      title: share.title,
      description: share.description,
      images,
    },
    twitter: { card: "summary", title: share.title, description: share.description, images },
  };
}

export default async function JobsPage({ params, searchParams }: Props) {
  const locale = await resolveLocale(params);
  const dictionary = getDictionary(locale);
  const t = dictionary.jobs;
  const query = await searchParams;
  const filters = parseFilters(query);
  const basePath = localizedPath("/jobs", locale);

  const result = await jobsRepository.search(filters);
  const rawJob = query.job;
  const jobId = parseJobId(rawJob);
  const job = jobId ? await jobsRepository.findById(jobId) : null;
  const closeHref = `${basePath}${toQuery(filters)}`;

  const options: FilterOptions = {
    category: categories.map((item) => ({ value: item.id, label: item.name[locale] })),
    location: locations.map((item) => ({ value: item.id, label: item.name[locale] })),
    type: jobTypes.map((value) => ({ value, label: dictionary.types[value] })),
    mode: workModes.map((value) => ({ value, label: dictionary.modes[value] })),
    level: experienceLevels.map((value) => ({ value, label: dictionary.levels[value] })),
  };
  const searching = Boolean(filters.q) || activeFilterCount(filters) > 0;

  return (
    <>
      <h1>{t.title}</h1>
      <JobsBrowser
        basePath={basePath}
        filters={filters}
        options={options}
        labels={t}
        resultsLabel={`${t.title}: ${formatNumber(result.total, locale)}`}
      >
        {usesRestrictedFilter(filters) && <p className="note">{t.lockedHidden}</p>}
        {result.items.length === 0 ? (
          <StatusMessage title={searching ? t.noMatchTitle : t.emptyTitle} body={searching ? t.noMatchBody : t.emptyBody}>
            {searching && <Link className="button" href={basePath}>{t.clear}</Link>}
          </StatusMessage>
        ) : (
          <ul className="job-list">
            {result.items.map((item) => (
              <JobCard key={item.id} job={item} locale={locale} dictionary={dictionary} href={`${basePath}${toQuery({ ...filters, page: result.page }, item.id)}`} />
            ))}
          </ul>
        )}
        <Pagination page={result.page} pageCount={result.pageCount} locale={locale} labels={t} hrefFor={(page) => `${basePath}${toQuery({ ...filters, page })}`} />
      </JobsBrowser>

      {rawJob !== undefined && (
        <JobModal key={jobId ?? "unknown"} jobId={jobId ?? ""} closeHref={closeHref} closeLabel={t.close} labelledBy={jobTitleId} viewed={job?.visibility === "public"}>
          {job ? <JobDetailsView job={job} locale={locale} dictionary={dictionary} /> : <JobUnavailable locale={locale} dictionary={dictionary} />}
        </JobModal>
      )}
    </>
  );
}
