import { Hono } from "hono";
import { z } from "zod";

import type { AppContext } from "../env.ts";
import { audit } from "../lib/audit.ts";
import { newId } from "../lib/crypto.ts";
import { ApiError, conflict, notFound } from "../lib/errors.ts";
import { nowIso } from "../lib/time.ts";
import { jobInput, parseBody } from "../lib/validate.ts";
import { assertLogoExists, publishProblems, writeJob } from "./jobs.ts";

export type CandidateRow = {
  id: string; status: "pending" | "rejected" | "approved"; fingerprint: string; source_url: string; source_name: string;
  title_en: string; title_ar: string; company_name: string; category_id: string | null; location_id: string | null;
  job_type: string; work_mode: string; level: string; description_en: string; description_ar: string;
  requirements_en: string; requirements_ar: string; salary_text: string; apply_url: string; expires_on: string | null;
  needs_translation: number; rejection_reason: string; created_at: string; updated_at: string;
};

export const presentCandidate = (row: CandidateRow) => ({
  id: row.id,
  status: row.status,
  sourceUrl: row.source_url,
  sourceName: row.source_name,
  titleEn: row.title_en,
  titleAr: row.title_ar,
  companyName: row.company_name,
  categoryId: row.category_id,
  locationId: row.location_id,
  jobType: row.job_type,
  workMode: row.work_mode,
  level: row.level,
  descriptionEn: row.description_en,
  descriptionAr: row.description_ar,
  requirementsEn: row.requirements_en,
  requirementsAr: row.requirements_ar,
  salaryText: row.salary_text,
  applyUrl: row.apply_url,
  expiresOn: row.expires_on,
  needsTranslation: row.needs_translation === 1,
  rejectionReason: row.rejection_reason,
  createdAt: row.created_at,
  updatedAt: row.updated_at,
});

export function candidateRoutes() {
  const routes = new Hono<AppContext>();

  const load = async (db: D1Database, id: string, status: CandidateRow["status"]) => {
    const row = await db.prepare("SELECT * FROM job_candidates WHERE id = ?").bind(id).first<CandidateRow>();
    if (!row) throw notFound();
    if (row.status !== status) throw conflict("wrong_state");
    return row;
  };

  routes.get("/", async (c) => {
    const { results } = await c.env.DB.prepare(
      "SELECT * FROM job_candidates WHERE status IN ('pending', 'rejected') ORDER BY created_at DESC, id LIMIT 500",
    ).all<CandidateRow>();
    return c.json({ candidates: results.map(presentCandidate) });
  });

  /** The administrator's reviewed version becomes a job. */
  routes.post("/:id/approve", async (c) => {
    const db = c.env.DB;
    const candidate = await load(db, c.req.param("id"), "pending");
    const { job, publish } = await parseBody(c, z.strictObject({ job: jobInput, publish: z.boolean().default(false) }));
    const problems = publish ? publishProblems(job) : [];
    if (problems.length) throw new ApiError(422, "incomplete", problems);
    await assertLogoExists(c.env.LOGOS, job);
    const id = newId();
    await db.batch([
      ...(await writeJob(db, id, job, { create: true, publish, source: "automation" })),
      db.prepare("UPDATE job_candidates SET status = 'approved', updated_at = ? WHERE id = ?").bind(nowIso(), candidate.id),
      audit(db, c.get("admin"), publish ? "jobPublished" : "jobCreated", job.titleEn, id),
    ]);
    return c.json({ jobId: id }, 201);
  });

  routes.post("/:id/reject", async (c) => {
    const db = c.env.DB;
    const candidate = await load(db, c.req.param("id"), "pending");
    const { reason } = await parseBody(c, z.strictObject({ reason: z.string().trim().min(1).max(200) }));
    await db.batch([
      db.prepare("UPDATE job_candidates SET status = 'rejected', rejection_reason = ?, updated_at = ? WHERE id = ?").bind(reason, nowIso(), candidate.id),
      audit(db, c.get("admin"), "jobRejected", candidate.title_en, candidate.id),
    ]);
    return c.body(null, 204);
  });

  routes.post("/:id/reopen", async (c) => {
    const db = c.env.DB;
    const candidate = await load(db, c.req.param("id"), "rejected");
    await db.batch([
      db.prepare("UPDATE job_candidates SET status = 'pending', rejection_reason = '', updated_at = ? WHERE id = ?").bind(nowIso(), candidate.id),
      audit(db, c.get("admin"), "jobReopened", candidate.title_en, candidate.id),
    ]);
    return c.body(null, 204);
  });

  routes.delete("/:id", async (c) => {
    const db = c.env.DB;
    const candidate = await load(db, c.req.param("id"), "rejected");
    await db.batch([
      db.prepare("INSERT OR IGNORE INTO ignored_candidates (source_url, fingerprint, created_at) VALUES (?, ?, ?)").bind(candidate.source_url, candidate.fingerprint, nowIso()),
      db.prepare("DELETE FROM job_candidates WHERE id = ?").bind(candidate.id),
      audit(db, c.get("admin"), "jobDeleted", candidate.title_en, candidate.id),
    ]);
    return c.body(null, 204);
  });

  return routes;
}
