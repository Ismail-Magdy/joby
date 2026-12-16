import { safeApplyUrl, safeImageUrl } from "../../../shared/security/urls.ts";
import type { LocalizedText, StoredJob, PublicJob } from "./job.ts";

/** Listed means published and not yet past its expiry date. */
export function isListed(job: StoredJob, today: string): boolean {
  return job.status === "published" && job.expiresAt >= today;
}

/**
 * The only way a stored job becomes visible. Fields are copied one by one so a
 * new column can never leak from a locked job by accident.
 */
export function toPublicJob(job: StoredJob): PublicJob {
  const summary = {
    id: job.id,
    title: job.title,
    companyName: job.companyName,
    companyLogoUrl: safeImageUrl(job.companyLogoUrl),
  };
  if (job.visibility === "locked") return { ...summary, visibility: "locked" };

  return {
    ...summary,
    visibility: "public",
    categoryId: job.categoryId,
    locationId: job.locationId,
    jobType: job.jobType,
    workMode: job.workMode,
    level: job.level,
    publishedAt: job.publishedAt,
    expiresAt: job.expiresAt,
    applyUrl: safeApplyUrl(job.applyUrl),
    description: job.description,
  };
}

export function textIn(text: LocalizedText, locale: "en" | "ar"): { value: string; lang: "en" | "ar" } {
  return locale === "ar" && text.ar ? { value: text.ar, lang: "ar" } : { value: text.en, lang: "en" };
}
