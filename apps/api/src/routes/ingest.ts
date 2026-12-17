import { Hono } from "hono";
import { z } from "zod";

import type { AppContext } from "../env.ts";
import { newId, sameSecret } from "../lib/crypto.ts";
import { ApiError, notFound } from "../lib/errors.ts";
import { clientAddress, limit } from "../lib/limits.ts";
import { fingerprint } from "../lib/text.ts";
import { nowIso, today } from "../lib/time.ts";
import { candidateInput, parseBody } from "../lib/validate.ts";
import { presentSource } from "./sources.ts";

const maxBatch = 20;

/**
 * The collector's only door. It can add suggestions and finish their
 * translation. No route here reads or writes a job.
 */
export function ingestRoutes() {
  const routes = new Hono<AppContext>();

  routes.use("*", async (c, next) => {
    await limit(c.env.DB, `ingest:${await clientAddress(c)}`, 60, 60);
    const secret = c.env.INGEST_SECRET;
    const given = c.req.header("authorization")?.replace(/^Bearer /, "");
    if (!secret || secret.length < 32 || !given || !(await sameSecret(given, secret))) throw new ApiError(401, "unauthorized");
    await next();
  });

  routes.get("/sources", async (c) => {
    const { results } = await c.env.DB.prepare("SELECT * FROM sources WHERE active = 1 ORDER BY name").all<Parameters<typeof presentSource>[0]>();
    const categories = await c.env.DB.prepare("SELECT id, name_en FROM categories WHERE active = 1 ORDER BY position").all<{ id: string; name_en: string }>();
    const locations = await c.env.DB.prepare("SELECT id, name_en FROM locations ORDER BY position").all<{ id: string; name_en: string }>();
    return c.json({
      sources: results.map(presentSource),
      categories: categories.results.map((row) => ({ id: row.id, name: row.name_en })),
      locations: locations.results.map((row) => ({ id: row.id, name: row.name_en })),
    });
  });

  routes.post("/sources/:id/result", async (c) => {
    const { result } = await parseBody(c, z.strictObject({ result: z.string().max(300) }));
    const done = await c.env.DB.prepare("UPDATE sources SET last_run_at = ?, last_result = ? WHERE id = ?").bind(nowIso(), result, c.req.param("id")).run();
    if (!done.meta.changes) throw notFound();
    return c.body(null, 204);
  });

  routes.post("/candidates", async (c) => {
    const { candidates } = await parseBody(c, z.strictObject({ candidates: z.array(z.unknown()).min(1).max(maxBatch) }));
    const db = c.env.DB;
    let created = 0;
    let duplicates = 0;
    const rejected: { index: number; fields: string[] }[] = [];

    for (const [index, raw] of candidates.entries()) {
      // One bad record must not lose the rest of the batch.
      const parsed = candidateInput.safeParse(raw);
      if (!parsed.success) {
        rejected.push({ index, fields: [...new Set(parsed.error.issues.map((issue) => issue.path.join(".")))] });
        continue;
      }
      const job = parsed.data;
      if (job.expiresOn && job.expiresOn < today()) {
        rejected.push({ index, fields: ["expiresOn"] });
        continue;
      }
      const print = await fingerprint(job.titleEn, job.companyName, job.locationId);
      const seen = await db
        .prepare(
          `SELECT 1 FROM job_candidates WHERE source_url = ?1 OR fingerprint = ?2
           UNION ALL SELECT 1 FROM ignored_candidates WHERE source_url = ?1 OR fingerprint = ?2
           UNION ALL SELECT 1 FROM job_details WHERE source_url = ?1
           UNION ALL SELECT 1 FROM jobs WHERE fingerprint = ?2 AND status <> 'archived' LIMIT 1`,
        )
        .bind(job.sourceUrl, print)
        .first();
      if (seen) {
        duplicates++;
        continue;
      }
      const now = nowIso();
      const result = await db
        .prepare(
          `INSERT INTO job_candidates (id, fingerprint, source_url, source_name, title_en, title_ar, company_name, category_id, location_id,
            job_type, work_mode, level, description_en, description_ar, requirements_en, requirements_ar, salary_text, apply_url, expires_on,
            needs_translation, created_at, updated_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, (SELECT id FROM categories WHERE id = ?), (SELECT id FROM locations WHERE id = ?), ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
           ON CONFLICT (source_url) DO NOTHING`,
        )
        .bind(
          `cand-${newId()}`, print, job.sourceUrl, job.sourceName, job.titleEn, job.titleAr, job.companyName, job.categoryId, job.locationId,
          job.jobType, job.workMode, job.level, job.descriptionEn, job.descriptionAr, job.requirementsEn, job.requirementsAr, job.salaryText,
          job.applyUrl, job.expiresOn, Number(job.needsTranslation), now, now,
        )
        .run();
      if (result.meta.changes) created++;
      else duplicates++;
    }
    return c.json({ created, duplicates, rejected });
  });

  routes.get("/untranslated", async (c) => {
    const { results } = await c.env.DB.prepare(
      "SELECT id, title_en, description_en, requirements_en FROM job_candidates WHERE status = 'pending' AND needs_translation = 1 ORDER BY created_at LIMIT 20",
    ).all<{ id: string; title_en: string; description_en: string; requirements_en: string }>();
    return c.json({ candidates: results.map((row) => ({ id: row.id, titleEn: row.title_en, descriptionEn: row.description_en, requirementsEn: row.requirements_en })) });
  });

  routes.post("/candidates/:id/translation", async (c) => {
    const text = await parseBody(c, z.strictObject({ titleAr: z.string().trim().min(1).max(150), descriptionAr: z.string().max(5000), requirementsAr: z.string().max(5000) }));
    // Only a suggestion still waiting for its translation can be filled in.
    const done = await c.env.DB.prepare(
      `UPDATE job_candidates SET title_ar = ?, description_ar = ?, requirements_ar = ?, needs_translation = 0, updated_at = ?
       WHERE id = ? AND status = 'pending' AND needs_translation = 1`,
    )
      .bind(text.titleAr, text.descriptionAr, text.requirementsAr, nowIso(), c.req.param("id"))
      .run();
    if (!done.meta.changes) throw notFound();
    return c.body(null, 204);
  });

  return routes;
}
