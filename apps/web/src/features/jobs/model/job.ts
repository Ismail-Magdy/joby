/** Fields any visitor may see for every listed job, locked or not. */
export type JobSummary = {
  id: string;
  title: LocalizedText;
  companyName: LocalizedText;
  companyLogoUrl: string | null;
};

/** Arabic may be missing; readers then see the English text. */
export type LocalizedText = { en: string; ar?: string };

export type JobType = "fullTime" | "partTime" | "contract" | "internship";
export type WorkMode = "onSite" | "remote" | "hybrid";
export type ExperienceLevel = "junior" | "mid" | "senior" | "lead";

export const jobTypes: readonly JobType[] = ["fullTime", "partTime", "contract", "internship"];
export const workModes: readonly WorkMode[] = ["onSite", "remote", "hybrid"];
export const experienceLevels: readonly ExperienceLevel[] = ["junior", "mid", "senior", "lead"];

/** Structured rich text, so no HTML ever has to be sanitized. */
export type TextBlock =
  | { type: "heading"; text: string }
  | { type: "paragraph"; text: string }
  | { type: "list"; items: string[] };

export type JobDetails = {
  categoryId: string;
  locationId: string;
  jobType: JobType;
  workMode: WorkMode;
  level: ExperienceLevel;
  /** ISO dates, `YYYY-MM-DD`. */
  publishedAt: string;
  expiresAt: string;
  /** `null` when the stored address is not safe to open. */
  applyUrl: string | null;
  description: { en: TextBlock[]; ar?: TextBlock[] };
};

/**
 * A locked job has no details *in its type*: the backend must not return them,
 * and the UI cannot render what it never receives. Which other fields stay
 * visible is an open product decision.
 */
export type PublicJob =
  | (JobSummary & JobDetails & { visibility: "public" })
  | (JobSummary & { visibility: "locked" });

/** A job as the backend stores it. Never send this type to the browser. */
export type StoredJob = JobSummary &
  JobDetails & {
    visibility: "public" | "locked";
    status: "draft" | "published" | "expired" | "archived";
  };
