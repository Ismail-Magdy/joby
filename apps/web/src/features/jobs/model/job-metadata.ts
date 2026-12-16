import type { PublicJob } from "./job.ts";

export type JobShareMetadata = {
  title: string;
  description: string;
  imageUrl: string | null;
};

const MAX_DESCRIPTION_LENGTH = 200;

export function toShareMetadata(job: PublicJob, lockedDescription: string): JobShareMetadata {
  // Descriptions are expected to become rich text, so strip markup for previews.
  const description =
    job.visibility === "locked"
      ? lockedDescription
      : job.description.replace(/<[^>]*>/g, " ").replace(/\s+/g, " ").trim();

  return {
    title: `${job.title} – ${job.companyName}`,
    description:
      description.length > MAX_DESCRIPTION_LENGTH
        ? `${description.slice(0, MAX_DESCRIPTION_LENGTH - 1).trimEnd()}…`
        : description,
    imageUrl: job.companyLogoUrl,
  };
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Returns the `?job=` value only when it is a single well-formed id. */
export function parseJobId(value: string | string[] | undefined): string | null {
  return typeof value === "string" && UUID.test(value) ? value : null;
}
