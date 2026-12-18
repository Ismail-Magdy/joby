import Link from "next/link";

import { Icon } from "@/shared/components/icon";
import type { Locale } from "@/shared/i18n/config";
import type { Dictionary } from "@/shared/i18n/dictionaries/en";
import { localizedPath } from "@/shared/i18n/routing";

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
  const sharePath = `${localizedPath("/jobs", locale)}?job=${job.id}`;

  const header = (
    <header className="job-details__head">
      <CompanyAvatar name={job.companyName} logoUrl={job.companyLogoUrl} />
      <div>
        <h2 id={jobTitleId} lang={title.lang} dir="auto">{title.value}</h2>
        <p dir="auto">{job.companyName}</p>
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

  const useArabic = locale === "ar" && job.description.ar !== undefined;
  const description = (useArabic && job.description.ar) || job.description.en;
  const requirements = (useArabic && job.requirements.ar) || job.requirements.en;
  const language = { lang: useArabic ? "ar" : "en", dir: useArabic ? "rtl" : "ltr" } as const;

  return (
    <article className="job-details">
      {header}
      <p className="tags">
        <span className="tag tag--primary">{dictionary.types[job.jobType]}</span>
        <span className="tag">{dictionary.modes[job.workMode]}</span>
        <span className="tag">{dictionary.levels[job.level]}</span>
      </p>
      <dl className="facts">
        {job.location && <div><dt>{t.location}</dt><dd>{job.location[locale]}</dd></div>}
        {job.category && <div><dt>{t.category}</dt><dd>{job.category[locale]}</dd></div>}
        {job.salary && <div><dt>{t.salary}</dt><dd dir="auto">{job.salary}</dd></div>}
        <div><dt>{t.posted}</dt><dd>{formatDate(job.publishedAt, locale)}</dd></div>
        <div><dt>{t.closes}</dt><dd>{job.expiresAt ? formatDate(job.expiresAt, locale) : t.openUntilFilled}</dd></div>
      </dl>
      {locale === "ar" && !useArabic && <p className="note"><Icon name="info" />{t.englishOnly}</p>}
      <div className="rich-text" {...language}>
        <Blocks blocks={description} />
      </div>
      {requirements.length > 0 && (
        <section>
          <h3>{t.requirements}</h3>
          <div className="rich-text" {...language}>
            <Blocks blocks={requirements} />
          </div>
        </section>
      )}
      <div className="job-details__actions">
        {job.applyUrl && <ApplyButton jobId={job.id} href={job.applyUrl} label={t.apply} />}
        <ShareButton path={sharePath} title={title.value} labels={t} />
        <small>{job.applyUrl ? t.applyNote : t.applyUnavailable}</small>
      </div>
    </article>
  );
}
