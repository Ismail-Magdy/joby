/** Fields any visitor may see for every listed job, locked or not. */
type JobSummary = {
  id: string;
  title: string;
  companyName: string;
  companyLogoUrl: string | null;
};

/**
 * A locked job has no description or requirements *in its type*: the backend
 * must not return them, and the UI cannot render what it never receives.
 * Which other fields stay visible is an open product decision.
 */
export type PublicJob =
  | (JobSummary & { visibility: "public"; description: string })
  | (JobSummary & { visibility: "locked" });
