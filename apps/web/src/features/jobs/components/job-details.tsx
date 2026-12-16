import Link from "next/link";

import { Icon } from "@/shared/components/icon";
import type { Locale } from "@/shared/i18n/config";
import type { Dictionary } from "@/shared/i18n/dictionaries/en";
import { localizedPath } from "@/shared/i18n/routing";

import { categories, locations } from "../model/catalog";
import type { PublicJob, TextBlock } from "../model/job";
import { textIn } from "../model/public-job";
import { boldRuns } from "../model/rich-text";
import { CompanyAvatar } from "./company-avatar";
import { formatDate } from "./format";
import { ApplyButton, ShareButton } from "./job-actions";

export const jobTitleId = "job-dialog-title";

function Rich({ text }: { text: string }) {
  return boldRuns(text).map((run, index) => (run.bold ? <strong key={index}>{run.text}</strong> : run.text));
}

function Blocks({ blocks }: { blocks: TextBlock[] }) {
  return blocks.map((block, index) => {
    if (block.type === "heading") return <h3 key={index}><Rich text={block.text} /></h3>;
    if (block.type === "paragraph") return <p key={index}><Rich text={block.text} /></p>;
    return (
      <ul key={index}>
        {block.items.map((item, position) => <li key={position}><Rich text={item} /></li>)}
      </ul>
    );
  });
}

export function JobUnavailable({ locale, dictionary }: { locale: Locale; dictionary: Dictionary }) {
  return (
    <div className="status">
      <span className="status__icon"><Icon name="clock" /></span>
      <h2 id={jobTitleId}>{dictionary.jobs.unavailableTitle}</h2>
      <p>{dictionary.jobs.unavailableBody}</p>
      <Link className="button" href={localizedPath("/jobs", locale)}>{dictionary.jobs.browseOpen}</Link>
    </div>
  );
}

export function JobDetailsView({ job, locale, dictionary }: { job: PublicJob; locale: Locale; dictionary: Dictionary }) {
  const t = dictionary.jobs;
  const title = textIn(job.title, locale);
  const company = textIn(job.companyName, locale);
  const sharePath = `${localizedPath("/jobs", locale)}?job=${job.id}`;

  const header = (
    <header className="job-details__head">
      <CompanyAvatar name={company.value} logoUrl={job.companyLogoUrl} />
      <div>
        <h2 id={jobTitleId} lang={title.lang} dir="auto">{title.value}</h2>
        <p lang={company.lang} dir="auto">{company.value}</p>
      </div>
    </header>
  );

  if (job.visibility === "locked") {
    return (
      <article className="job-details">
        {header}
        <div className="locked-panel">
          <div className="locked-panel__blur" aria-hidden="true"><span /><span /><span /><span /><span /></div>
          <div className="locked-panel__message">
            <span className="locked-panel__icon"><Icon name="lock" /></span>
            <h3>{t.lockedTitle}</h3>
            <p>{t.lockedBody}</p>
            <Link className="button" href={localizedPath("/download", locale)}>{t.getApp}</Link>
          </div>
        </div>
        <div className="job-details__actions">
          <ShareButton path={sharePath} title={title.value} labels={t} />
        </div>
      </article>
    );
  }

  const useArabic = locale === "ar" && job.description.ar;

  return (
    <article className="job-details">
      {header}
      <p className="tags">
        <span className="tag tag--primary">{dictionary.types[job.jobType]}</span>
        <span className="tag">{dictionary.modes[job.workMode]}</span>
        <span className="tag">{dictionary.levels[job.level]}</span>
      </p>
      <dl className="facts">
        <div><dt>{t.location}</dt><dd>{locations.find((item) => item.id === job.locationId)?.name[locale]}</dd></div>
        <div><dt>{t.category}</dt><dd>{categories.find((item) => item.id === job.categoryId)?.name[locale]}</dd></div>
        <div><dt>{t.posted}</dt><dd>{formatDate(job.publishedAt, locale)}</dd></div>
        <div><dt>{t.closes}</dt><dd>{formatDate(job.expiresAt, locale)}</dd></div>
      </dl>
      {locale === "ar" && !useArabic && <p className="note"><Icon name="info" />{t.englishOnly}</p>}
      <div className="rich-text" lang={useArabic ? "ar" : "en"} dir={useArabic ? "rtl" : "ltr"}>
        <Blocks blocks={(useArabic && job.description.ar) || job.description.en} />
      </div>
      <div className="job-details__actions">
        {job.applyUrl && <ApplyButton jobId={job.id} href={job.applyUrl} label={t.apply} />}
        <ShareButton path={sharePath} title={title.value} labels={t} />
        <small>{job.applyUrl ? t.applyNote : t.applyUnavailable}</small>
      </div>
    </article>
  );
}
