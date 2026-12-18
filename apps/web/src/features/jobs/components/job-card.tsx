import { Icon } from "@/shared/components/icon";
import type { Locale } from "@/shared/i18n/config";
import type { Dictionary } from "@/shared/i18n/dictionaries/en";

import type { PublicJob } from "../model/job";
import { textIn } from "../model/public-job";
import { CompanyAvatar } from "./company-avatar";
import { formatDate } from "./format";
import { JobCardLink } from "./job-card-link";

type Props = { job: PublicJob; href: string; locale: Locale; dictionary: Dictionary };

export function JobCard({ job, href, locale, dictionary }: Props) {
  const title = textIn(job.title, locale);
  const t = dictionary.jobs;

  return (
    <li>
      <JobCardLink href={href} jobId={job.id} locked={job.visibility === "locked"}>
        <CompanyAvatar name={job.companyName} logoUrl={job.companyLogoUrl} />
        <span className="job-card__body">
          <span className="job-card__title" lang={title.lang} dir="auto">{title.value}</span>
          <span className="job-card__company" dir="auto">{job.companyName}</span>
          {job.visibility === "public" ? (
            <>
              <span className="job-card__meta">
                {job.location && (
                  <>
                    <Icon name="location" />
                    {job.location[locale]}
                  </>
                )}
                {job.category && (
                  <>
                    <Icon name="jobs" />
                    {job.category[locale]}
                  </>
                )}
              </span>
              <span className="tags">
                <span className="tag tag--primary">{dictionary.types[job.jobType]}</span>
                <span className="tag">{dictionary.modes[job.workMode]}</span>
                <span className="tag">{dictionary.levels[job.level]}</span>
                <span className="tag tag--plain">
                  {job.expiresAt ? `${t.closes} ${formatDate(job.expiresAt, locale)}` : t.openUntilFilled}
                </span>
              </span>
            </>
          ) : (
            <span className="job-card__locked">
              {/* Decorative bars: a locked job's details are never sent here. */}
              <span className="job-card__blur" aria-hidden="true"><span /><span /></span>
              <span className="tag tag--locked">
                <Icon name="lock" />
                {t.lockedCard}
              </span>
            </span>
          )}
        </span>
      </JobCardLink>
    </li>
  );
}
