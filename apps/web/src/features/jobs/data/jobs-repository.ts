import "server-only";

import { env } from "@/shared/config/env";

import { applyFilters, type JobFilters } from "../model/filters";
import type { PublicJob } from "../model/job";
import { isListed, toPublicJob } from "../model/public-job";
import { mockJobs } from "./mock-jobs";

export type JobPage = { items: PublicJob[]; total: number; page: number; pageCount: number };

/**
 * The only place the public site reads job data. Implement it with Supabase
 * (an RPC or view that omits restricted columns for locked jobs) and return
 * that implementation from `jobsRepository`.
 */
export interface JobsRepository {
  search(filters: JobFilters): Promise<JobPage>;
  /** `null` when the job does not exist or is no longer listed. */
  findById(id: string): Promise<PublicJob | null>;
  latest(limit: number): Promise<PublicJob[]>;
}

const today = () => new Date().toISOString().slice(0, 10);

/** Serves sample data. `MOCK_JOBS_STATE` forces a state for UI review. */
const mockRepository: JobsRepository = {
  async search(filters) {
    const listed = await listedMockJobs();
    const result = applyFilters(listed, filters);
    return { ...result, items: result.items.map(toPublicJob) };
  },
  async findById(id) {
    const job = (await listedMockJobs()).find((candidate) => candidate.id === id);
    return job ? toPublicJob(job) : null;
  },
  async latest(limit) {
    const result = applyFilters(await listedMockJobs(), { q: "", category: "", location: "", type: "", mode: "", level: "", sort: "newest", page: 1 });
    return result.items.slice(0, limit).map(toPublicJob);
  },
};

async function listedMockJobs() {
  if (env.mockJobsState === "error") throw new Error("Simulated jobs failure (MOCK_JOBS_STATE=error)");
  if (env.mockJobsState === "slow") await new Promise((resolve) => setTimeout(resolve, 2500));
  if (env.mockJobsState === "empty") return [];
  return mockJobs.filter((job) => isListed(job, today()));
}

export const jobsRepository: JobsRepository = mockRepository;

/** True while the site shows invented jobs: it must then not be indexed. */
export const usesSampleData = jobsRepository === mockRepository;
