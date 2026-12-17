export type SourceKind = "greenhouse" | "lever" | "ashby" | "rss";

export type Source = { id: string; name: string; kind: SourceKind; url: string; companyName: string };

export type Named = { id: string; name: string };

/** One opening as a feed describes it, before classification. */
export type Opening = {
  title: string;
  companyName: string;
  url: string;
  applyUrl: string;
  /** Plain text in the site's markup: `## `, `- ` and `**bold**`. */
  description: string;
  location: string;
  /** Free words from the feed, such as "Part-time" or a department. */
  hints: string;
  remote: boolean;
};

/** The body the ingestion API accepts. */
export type Candidate = {
  titleEn: string;
  titleAr: string;
  companyName: string;
  categoryId: string | null;
  locationId: string | null;
  jobType: "fullTime" | "partTime" | "contract" | "internship";
  workMode: "onSite" | "remote" | "hybrid";
  level: "junior" | "mid" | "senior" | "lead";
  descriptionEn: string;
  descriptionAr: string;
  requirementsEn: string;
  requirementsAr: string;
  salaryText: string;
  applyUrl: string;
  expiresOn: string | null;
  sourceUrl: string;
  sourceName: string;
  needsTranslation: boolean;
};
