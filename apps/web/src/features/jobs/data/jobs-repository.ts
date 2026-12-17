import "server-only";

import { cache } from "react";

import { apiJson } from "@/shared/api/server";

import { emptyFilters, toQuery, type JobFilters } from "../model/filters";
import type { Named, PublicJob, Reference } from "../model/job";
import { fromApi, type ApiJob } from "../model/public-job";

export type JobPage = { items: PublicJob[]; total: number; page: number; pageCount: number };

type ApiName = { id: string; nameEn: string; nameAr: string };

const named = (rows: ApiName[]): Named[] => rows.map((row) => ({ id: row.id, name: { en: row.nameEn, ar: row.nameAr } }));

/** Categories and locations. Shared by everything rendered for one request. */
export const getReference = cache(async (): Promise<Reference> => {
  const data = await apiJson<{ categories: ApiName[]; locations: ApiName[] }>("/v1/public/reference");
  if (!data) throw new Error("The jobs service has no reference data");
  return { categories: named(data.categories), locations: named(data.locations) };
});

/** The only place the public site reads job data. Filtering happens in the API. */
export async function searchJobs(filters: JobFilters): Promise<JobPage> {
  const [data, reference] = await Promise.all([
    apiJson<{ items: ApiJob[]; total: number; page: number; pageCount: number }>(`/v1/public/jobs${toQuery(filters)}`),
    getReference(),
  ]);
  if (!data) throw new Error("The jobs service has no job list");
  return { items: data.items.map((job) => fromApi(job, reference)), total: data.total, page: data.page, pageCount: data.pageCount };
}

/** `null` when the job does not exist or is no longer listed. */
export const findJob = cache(async (id: string): Promise<PublicJob | null> => {
  const [data, reference] = await Promise.all([apiJson<{ job: ApiJob }>(`/v1/public/jobs/${encodeURIComponent(id)}`), getReference()]);
  return data ? fromApi(data.job, reference) : null;
});

export async function latestJobs(limit: number): Promise<PublicJob[]> {
  return (await searchJobs(emptyFilters)).items.slice(0, limit);
}
