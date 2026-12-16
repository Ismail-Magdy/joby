import { Icon } from "@/shared/components/icon";
import type { Locale } from "@/shared/i18n/config";
import type { Dictionary } from "@/shared/i18n/dictionaries/en";

import { categories, locations } from "../model/catalog";
import type { PublicJob } from "../model/job";
import { textIn } from "../model/public-job";
import { CompanyAvatar } from "./company-avatar";
import { formatDate } from "./format";
import { JobCardLink } from "./job-card-link";

type Props = { job: PublicJob; href: string; locale: Locale; dictionary: Dictionary };

export function JobCard({ job, href, locale, dictionary }: Props) {
  const title = textIn(job.title, locale);
  const company = textIn(job.companyName, locale);
  const t = dictionary.jobs;

  return (
    <li>
      <JobCardLink href={href} jobId={job.id} locked={job.visibility === "locked"}>
        <CompanyAvatar name={company.value} logoUrl={job.companyLogoUrl} />
        <span className="job-card__body">
          <span className="job-card__title" lang={title.lang} dir="auto">{title.value}</span>
          <span className="job-card__company" lang={company.lang} dir="auto">{company.value}</span>
          {job.visibility === "public" ? (
            <>
              <span className="job-card__meta">
                <Icon name="location" />
                {locations.find((item) => item.id === job.locationId)?.name[locale]}
                <Icon name="jobs" />
                {categories.find((item) => item.id === job.categoryId)?.name[locale]}
              </span>
              <span className="tags">
                <span className="tag tag--primary">{dictionary.types[job.jobType]}</span>
                <span className="tag">{dictionary.modes[job.workMode]}</span>
                <span className="tag">{dictionary.levels[job.level]}</span>
                <span className="tag tag--plain">
                  {t.closes} {formatDate(job.expiresAt, locale)}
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
