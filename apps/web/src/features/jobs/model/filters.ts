import { categories, locations } from "./catalog.ts";
import { experienceLevels, jobTypes, workModes, type ExperienceLevel, type JobType, type StoredJob, type WorkMode } from "./job.ts";

export type SortOrder = "newest" | "closing";

export type JobFilters = {
  q: string;
  category: string;
  location: string;
  type: JobType | "";
  mode: WorkMode | "";
  level: ExperienceLevel | "";
  sort: SortOrder;
  page: number;
};

export const pageSize = 8;

export const emptyFilters: JobFilters = { q: "", category: "", location: "", type: "", mode: "", level: "", sort: "newest", page: 1 };

type Params = Record<string, string | string[] | undefined>;

const first = (value: string | string[] | undefined) => (Array.isArray(value) ? value[0] : value)?.trim() ?? "";

function oneOf<T extends string>(value: string, allowed: readonly T[]): T | "" {
  return (allowed as readonly string[]).includes(value) ? (value as T) : "";
}

/** Reads filters from the query string. Unknown values are ignored. */
export function parseFilters(params: Params): JobFilters {
  const page = Number.parseInt(first(params.page), 10);
  return {
    q: first(params.q).slice(0, 100),
    category: oneOf(first(params.category), categories.map((item) => item.id)),
    location: oneOf(first(params.location), locations.map((item) => item.id)),
    type: oneOf(first(params.type), jobTypes),
    mode: oneOf(first(params.mode), workModes),
    level: oneOf(first(params.level), experienceLevels),
    sort: first(params.sort) === "closing" ? "closing" : "newest",
    page: Number.isInteger(page) && page > 0 ? page : 1,
  };
}

/** Query string for `filters`, omitting defaults. `job` opens the details modal. */
export function toQuery(filters: JobFilters, job?: string): string {
  const params = new URLSearchParams();
  for (const key of ["q", "category", "location", "type", "mode", "level"] as const) {
    if (filters[key]) params.set(key, filters[key]);
  }
  if (filters.sort !== "newest") params.set("sort", filters.sort);
  if (filters.page > 1) params.set("page", String(filters.page));
  if (job) params.set("job", job);
  const query = params.toString();
  return query ? `?${query}` : "";
}

/** Filters on details a locked job does not reveal. */
export function usesRestrictedFilter(filters: JobFilters): boolean {
  return Boolean(filters.category || filters.location || filters.type || filters.mode || filters.level);
}

export function activeFilterCount(filters: JobFilters): number {
  return [filters.category, filters.location, filters.type, filters.mode, filters.level].filter(Boolean).length;
}

function matches(job: StoredJob, filters: JobFilters): boolean {
  // Locked jobs would reveal hidden details if they matched a restricted filter.
  if (job.visibility === "locked" && usesRestrictedFilter(filters)) return false;
  if (filters.category && job.categoryId !== filters.category) return false;
  if (filters.location && job.locationId !== filters.location) return false;
  if (filters.type && job.jobType !== filters.type) return false;
  if (filters.mode && job.workMode !== filters.mode) return false;
  if (filters.level && job.level !== filters.level) return false;

  const needle = filters.q.toLocaleLowerCase();
  if (!needle) return true;
  return [job.title.en, job.title.ar, job.companyName.en, job.companyName.ar].some((text) => text?.toLocaleLowerCase().includes(needle));
}

function compare(a: StoredJob, b: StoredJob, sort: SortOrder): number {
  if (sort === "closing") {
    // A locked job's closing date is hidden, so it must not affect its position.
    if (a.visibility !== b.visibility) return a.visibility === "locked" ? 1 : -1;
    if (a.visibility === "public") return a.expiresAt.localeCompare(b.expiresAt) || a.id.localeCompare(b.id);
  }
  return b.publishedAt.localeCompare(a.publishedAt) || a.id.localeCompare(b.id);
}

export function applyFilters(jobs: StoredJob[], filters: JobFilters): { items: StoredJob[]; total: number; page: number; pageCount: number } {
  const found = jobs.filter((job) => matches(job, filters)).sort((a, b) => compare(a, b, filters.sort));
  const pageCount = Math.max(1, Math.ceil(found.length / pageSize));
  const page = Math.min(filters.page, pageCount);
  return { items: found.slice((page - 1) * pageSize, page * pageSize), total: found.length, page, pageCount };
}
