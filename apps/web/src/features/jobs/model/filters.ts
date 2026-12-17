import { experienceLevels, jobTypes, workModes, type ExperienceLevel, type JobType, type WorkMode } from "./job.ts";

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

export const emptyFilters: JobFilters = { q: "", category: "", location: "", type: "", mode: "", level: "", sort: "newest", page: 1 };

type Params = Record<string, string | string[] | undefined>;

const first = (value: string | string[] | undefined) => (Array.isArray(value) ? value[0] : value)?.trim() ?? "";

function oneOf<T extends string>(value: string, allowed: readonly T[]): T | "" {
  return (allowed as readonly string[]).includes(value) ? (value as T) : "";
}

const identifier = /^[\w-]{1,64}$/;
const id = (value: string) => (identifier.test(value) ? value : "");

/** Reads filters from the query string. Unknown values are ignored. */
export function parseFilters(params: Params): JobFilters {
  const page = Number.parseInt(first(params.page), 10);
  return {
    q: first(params.q).slice(0, 100),
    category: id(first(params.category)),
    location: id(first(params.location)),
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
