import type { PublicJob } from "./job.ts";
import { textIn } from "./public-job.ts";

export type JobShareMetadata = {
  title: string;
  description: string;
  imageUrl: string | null;
};

const MAX_DESCRIPTION_LENGTH = 200;

export function toShareMetadata(job: PublicJob, locale: "en" | "ar", lockedDescription: string): JobShareMetadata {
  let description = lockedDescription;
  if (job.visibility === "public") {
    const blocks = (locale === "ar" && job.description.ar) || job.description.en;
    description = blocks
      .flatMap((block) => (block.type === "list" ? block.items : [block.text]))
      .join(" ")
      .replace(/\s+/g, " ")
      .trim();
  }

  return {
    title: `${textIn(job.title, locale).value} – ${textIn(job.companyName, locale).value}`,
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
