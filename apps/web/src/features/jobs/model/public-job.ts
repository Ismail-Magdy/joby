import { safeApplyUrl } from "../../../shared/security/urls.ts";
import type { LocalizedText, PublicJob, Reference, RichText, ExperienceLevel, JobType, WorkMode } from "./job.ts";
import { parseDescription } from "./rich-text.ts";

/** A job as the public API sends it. */
export type ApiJob = {
  id: string;
  titleEn: string;
  titleAr: string;
  companyName: string;
  logoKey: string | null;
} & (
  | { visibility: "locked" }
  | {
      visibility: "public";
      categoryId: string;
      locationId: string | null;
      jobType: JobType;
      workMode: WorkMode;
      level: ExperienceLevel;
      publishedAt: string;
      expiresOn: string | null;
      descriptionEn: string;
      descriptionAr: string;
      requirementsEn: string;
      requirementsAr: string;
      salaryText: string;
      applyUrl: string;
    }
);

const logoKey = /^[0-9a-f]{32}$/;

/** Logos are served from this site, which fetches them from the API. */
export function logoPath(key: string | null): string | null {
  return key && logoKey.test(key) ? `/logos/${key}` : null;
}

function rich(en: string, ar: string): RichText {
  return { en: parseDescription(en), ar: ar.trim() ? parseDescription(ar) : undefined };
}

/**
 * Turns an API job into what the pages render. Fields are copied one by one,
 * and a job that is not explicitly public keeps its summary only, so a fault
 * upstream still cannot show a locked job's details.
 */
export function fromApi(job: ApiJob, reference: Reference): PublicJob {
  const summary = {
    id: job.id,
    title: { en: job.titleEn, ar: job.titleAr || undefined },
    companyName: job.companyName,
    companyLogoUrl: logoPath(job.logoKey),
  };
  if (job.visibility !== "public") return { ...summary, visibility: "locked" };

  return {
    ...summary,
    visibility: "public",
    category: reference.categories.find((item) => item.id === job.categoryId)?.name ?? null,
    location: reference.locations.find((item) => item.id === job.locationId)?.name ?? null,
    jobType: job.jobType,
    workMode: job.workMode,
    level: job.level,
    publishedAt: job.publishedAt,
    expiresAt: job.expiresOn ?? null,
    salary: job.salaryText,
    applyUrl: safeApplyUrl(job.applyUrl),
    description: rich(job.descriptionEn, job.descriptionAr),
    requirements: rich(job.requirementsEn, job.requirementsAr),
  };
}

export function textIn(text: LocalizedText, locale: "en" | "ar"): { value: string; lang: "en" | "ar" } {
  return locale === "ar" && text.ar ? { value: text.ar, lang: "ar" } : { value: text.en, lang: "en" };
}
