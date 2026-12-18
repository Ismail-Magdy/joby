/** Fields any visitor may see for every listed job, locked or not. */
export type JobSummary = {
  id: string;
  title: LocalizedText;
  companyName: string;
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

export type RichText = { en: TextBlock[]; ar?: TextBlock[] };

/** A category or location. */
export type Named = { id: string; name: { en: string; ar: string } };

export type JobDetails = {
  category: Named["name"] | null;
  location: Named["name"] | null;
  jobType: JobType;
  workMode: WorkMode;
  level: ExperienceLevel;
  /** ISO dates, `YYYY-MM-DD`. */
  publishedAt: string;
  /** `null` when the job has no closing date: it stays open until it is closed. */
  expiresAt: string | null;
  /** Free text, empty when not stated. */
  salary: string;
  /** `null` when the stored address is not safe to open. */
  applyUrl: string | null;
  description: RichText;
  requirements: RichText;
};

/**
 * A locked job has no details *in its type*: the API does not return them,
 * and the UI cannot render what it never receives.
 */
export type PublicJob =
  | (JobSummary & JobDetails & { visibility: "public" })
  | (JobSummary & { visibility: "locked" });

export type Reference = { categories: Named[]; locations: Named[] };
