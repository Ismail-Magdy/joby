import type { Metadata } from "next";

import { findPublicJob } from "@/features/jobs/data/jobs-repository";
import { parseJobId, toShareMetadata } from "@/features/jobs/model/job-metadata";
import { StatusMessage } from "@/shared/components/status-message";
import { getDictionary, resolveLocale } from "@/shared/i18n/get-dictionary";
import { localizedPath } from "@/shared/i18n/routing";

type Props = {
  params: Promise<{ locale: string }>;
  searchParams: Promise<{ job?: string | string[] }>;
};

/**
 * Social crawlers request `/jobs?job=ID` and do not run scripts, so the
 * preview tags for a shared job are rendered here, on the server.
 */
export async function generateMetadata({ params, searchParams }: Props): Promise<Metadata> {
  const locale = await resolveLocale(params);
  const dictionary = getDictionary(locale);
  const jobId = parseJobId((await searchParams).job);
  const job = jobId ? await findPublicJob(jobId, locale) : null;

  if (!job) return { title: dictionary.jobs.title };

  const share = toShareMetadata(job, dictionary.jobs.lockedDescription);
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

export default async function JobsPage({ params }: Props) {
  const { jobs } = getDictionary(await resolveLocale(params));

  return (
    <>
      <h1>{jobs.title}</h1>
      <StatusMessage title={jobs.emptyTitle} body={jobs.emptyBody} />
    </>
  );
}
