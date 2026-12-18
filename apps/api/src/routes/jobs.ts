import { Hono, type Context } from "hono";
import { z } from "zod";

import type { AppContext } from "../env.ts";
import { audit, type AuditAction } from "../lib/audit.ts";
import { newId } from "../lib/crypto.ts";
import { ApiError, conflict, invalid, notFound } from "../lib/errors.ts";
import { fingerprint } from "../lib/text.ts";
import { addDays, isDate, nowIso, today } from "../lib/time.ts";
import { jobInput, parseBody, type JobInput } from "../lib/validate.ts";

type JobRow = {
  id: string; title_en: string; title_ar: string; company_id: string | null; company_name: string | null; logo_key: string | null;
  category_id: string | null; location_id: string | null; job_type: JobInput["jobType"]; work_mode: JobInput["workMode"];
  level: JobInput["level"]; status: "draft" | "published" | "archived"; visibility: "public" | "locked"; source: string;
  expires_on: string | null; published_at: string | null; created_at: string; updated_at: string;
  description_en: string; description_ar: string; requirements_en: string; requirements_ar: string;
  salary_text: string; apply_url: string; source_url: string; views: number; apply_clicks: number;
};

const select = `SELECT j.*, co.name AS company_name, co.logo_key,
  d.description_en, d.description_ar, d.requirements_en, d.requirements_ar, d.salary_text, d.apply_url, d.source_url,
  (SELECT COALESCE(SUM(count), 0) FROM analytics_daily a WHERE a.job_id = j.id AND a.event = 'job_details_view') AS views,
  (SELECT COALESCE(SUM(count), 0) FROM analytics_daily a WHERE a.job_id = j.id AND a.event = 'apply_now_click') AS apply_clicks
  FROM jobs j JOIN job_details d ON d.job_id = j.id LEFT JOIN companies co ON co.id = j.company_id`;

export const statusOf = (status: string, expiresOn: string | null) =>
  status === "published" && expiresOn !== null && expiresOn < today() ? "expired" : status;

const present = (row: JobRow) => ({
  id: row.id,
  titleEn: row.title_en,
  titleAr: row.title_ar,
  companyId: row.company_id,
  companyName: row.company_name ?? "",
  companyLogoKey: row.logo_key,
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
  sourceUrl: row.source_url,
  expiresOn: row.expires_on,
  status: statusOf(row.status, row.expires_on),
  visibility: row.visibility,
  source: row.source,
  views: row.views,
  applyClicks: row.apply_clicks,
  createdAt: row.created_at,
  updatedAt: row.updated_at,
});

async function load(db: D1Database, id: string): Promise<JobRow> {
  const row = await db.prepare(`${select} WHERE j.id = ?`).bind(id).first<JobRow>();
  if (!row) throw notFound();
  return row;
}

/** What visitors need before a job goes live. Triggers enforce it again. */
export function publishProblems(job: JobInput): string[] {
  const problems: string[] = [];
  if (!job.companyName) problems.push("company");
  if (!job.categoryId) problems.push("category");
  if (!job.descriptionEn) problems.push("description");
  if (!job.applyUrl) problems.push("applyUrl");
  // A closing date is optional. A job without one stays listed until it is closed by hand.
  if (job.expiresOn && job.expiresOn < today()) problems.push("expiresAt");
  return problems;
}

const incomplete = (fields: string[]) => new ApiError(422, "incomplete", fields);

const toInput = (row: JobRow): JobInput => ({
  titleEn: row.title_en, titleAr: row.title_ar, companyName: row.company_name ?? "", categoryId: row.category_id,
  locationId: row.location_id, jobType: row.job_type, workMode: row.work_mode, level: row.level,
  descriptionEn: row.description_en, descriptionAr: row.description_ar, requirementsEn: row.requirements_en,
  requirementsAr: row.requirements_ar, salaryText: row.salary_text, applyUrl: row.apply_url, sourceUrl: row.source_url,
  expiresOn: row.expires_on, visibility: row.visibility,
});

/** Statements that create the company if new and apply a logo change. */
function companyStatements(db: D1Database, job: JobInput): D1PreparedStatement[] {
  if (!job.companyName) return [];
  const statements = [
    db.prepare("INSERT INTO companies (id, name, created_at) VALUES (?, ?, ?) ON CONFLICT (name) DO NOTHING").bind(newId(), job.companyName, nowIso()),
  ];
  if (job.companyLogoKey !== undefined) {
    statements.push(db.prepare("UPDATE companies SET logo_key = ? WHERE name = ?").bind(job.companyLogoKey, job.companyName));
  }
  return statements;
}

export async function assertLogoExists(logos: KVNamespace, job: JobInput): Promise<void> {
  if (job.companyLogoKey && !(await logos.get(job.companyLogoKey, "stream"))) throw invalid(["companyLogoKey"]);
}

/**
 * Statements that write a job (new or existing) and optionally publish it, for
 * one atomic batch.
 */
export async function writeJob(
  db: D1Database,
  id: string,
  job: JobInput,
  options: { create: boolean; publish: boolean; source?: "manual" | "automation" },
): Promise<D1PreparedStatement[]> {
  const now = nowIso();
  const print = await fingerprint(job.titleEn, job.companyName, job.locationId);
  const card = [job.titleEn, job.titleAr, job.companyName, job.categoryId, job.locationId, job.jobType, job.workMode, job.level, job.visibility, print, job.expiresOn, now];
  const details = [job.descriptionEn, job.descriptionAr, job.requirementsEn, job.requirementsAr, job.salaryText, job.applyUrl, job.sourceUrl];
  const company = "(SELECT id FROM companies WHERE name = ?)";

  const statements = companyStatements(db, job);
  if (options.create) {
    statements.push(
      db
        .prepare(
          `INSERT INTO jobs (title_en, title_ar, company_id, category_id, location_id, job_type, work_mode, level, visibility, fingerprint, expires_on, updated_at, created_at, id, source)
           VALUES (?, ?, ${company}, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        )
        .bind(...card, now, id, options.source ?? "manual"),
      db
        .prepare("INSERT INTO job_details (description_en, description_ar, requirements_en, requirements_ar, salary_text, apply_url, source_url, job_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?)")
        .bind(...details, id),
    );
  } else {
    statements.push(
      db
        .prepare(
          `UPDATE jobs SET title_en = ?, title_ar = ?, company_id = ${company}, category_id = ?, location_id = ?, job_type = ?, work_mode = ?, level = ?,
           visibility = ?, fingerprint = ?, expires_on = ?, updated_at = ? WHERE id = ?`,
        )
        .bind(...card, id),
      db
        .prepare("UPDATE job_details SET description_en = ?, description_ar = ?, requirements_en = ?, requirements_ar = ?, salary_text = ?, apply_url = ?, source_url = ? WHERE job_id = ?")
        .bind(...details, id),
    );
  }
  if (options.publish) {
    statements.push(db.prepare("UPDATE jobs SET status = 'published', published_at = ?, updated_at = ? WHERE id = ?").bind(now, now, id));
  }
  return statements;
}

const saveBody = z.strictObject({ job: jobInput, publish: z.boolean().default(false) });
const actionBody = z.strictObject({
  action: z.enum(["publish", "unpublish", "close", "archive", "restore", "duplicate", "lock", "unlock"]),
  /** Required to republish a job that has expired. */
  expiresOn: z.string().refine(isDate).optional(),
});

export function jobRoutes() {
  const routes = new Hono<AppContext>();

  const respond = async (c: Context<AppContext>, id: string, status: 200 | 201 = 200) =>
    c.json({ job: present(await load(c.env.DB, id)) }, status);

  routes.get("/", async (c) => {
    const { results } = await c.env.DB.prepare(`${select} ORDER BY j.updated_at DESC, j.id LIMIT 2000`).all<JobRow>();
    return c.json({ jobs: results.map(present) });
  });

  routes.get("/:id", async (c) => respond(c, c.req.param("id")));

  routes.post("/", async (c) => {
    const { job, publish } = await parseBody(c, saveBody);
    if (publish && publishProblems(job).length) throw incomplete(publishProblems(job));
    await assertLogoExists(c.env.LOGOS, job);
    const id = newId();
    const db = c.env.DB;
    await db.batch([
      ...(await writeJob(db, id, job, { create: true, publish })),
      audit(db, c.get("admin"), publish ? "jobPublished" : "jobCreated", job.titleEn, id),
    ]);
    return respond(c, id, 201);
  });

  routes.put("/:id", async (c) => {
    const id = c.req.param("id");
    const current = await load(c.env.DB, id);
    const { job, publish } = await parseBody(c, saveBody);
    if (current.status === "archived") throw conflict("archived");
    const republish = publish && statusOf(current.status, current.expires_on) !== "published";
    // A live job stays complete, although its closing date may have passed.
    let problems: string[] = [];
    if (republish) problems = publishProblems(job);
    else if (current.status === "published") problems = publishProblems(job).filter((field) => field !== "expiresAt");
    if (problems.length) throw incomplete(problems);
    await assertLogoExists(c.env.LOGOS, job);
    const db = c.env.DB;
    await db.batch([
      ...(await writeJob(db, id, job, { create: false, publish: republish })),
      audit(db, c.get("admin"), republish ? "jobPublished" : "jobUpdated", job.titleEn, id),
    ]);
    return respond(c, id);
  });

  routes.post("/:id/actions", async (c) => {
    const id = c.req.param("id");
    const current = await load(c.env.DB, id);
    const { action, expiresOn } = await parseBody(c, actionBody);
    const db = c.env.DB;
    const state = statusOf(current.status, current.expires_on);
    const now = nowIso();
    const record = (name: AuditAction) => audit(db, c.get("admin"), name, current.title_en, id);
    const set = (columns: string, ...values: unknown[]) =>
      db.prepare(`UPDATE jobs SET ${columns}, updated_at = ? WHERE id = ?`).bind(...values, now, id);
    const only = (...states: string[]) => {
      if (!states.includes(state)) throw conflict("wrong_state");
    };

    switch (action) {
      case "publish": {
        only("draft", "expired");
        const job = { ...toInput(current), expiresOn: expiresOn ?? current.expires_on };
        const problems = publishProblems(job);
        if (problems.length) throw incomplete(problems);
        await db.batch([set("status = 'published', published_at = ?, expires_on = ?", now, job.expiresOn), record("jobPublished")]);
        break;
      }
      case "unpublish":
        only("published", "expired");
        await db.batch([set("status = 'draft'"), record("jobUnpublished")]);
        break;
      case "close":
        only("published");
        await db.batch([set("expires_on = ?", addDays(today(), -1)), record("jobClosed")]);
        break;
      case "archive":
        only("draft", "published", "expired");
        await db.batch([set("status = 'archived'"), record("jobArchived")]);
        break;
      case "restore":
        only("archived");
        await db.batch([set("status = 'draft'"), record("jobRestored")]);
        break;
      case "lock":
      case "unlock":
        only("draft", "published", "expired");
        await db.batch([set("visibility = ?", action === "lock" ? "locked" : "public"), record(action === "lock" ? "jobLocked" : "jobUnlocked")]);
        break;
      case "duplicate": {
        const copy = { ...toInput(current), titleEn: `${current.title_en} (copy)`.slice(0, 150), sourceUrl: "" };
        const copyId = newId();
        await db.batch([
          ...(await writeJob(db, copyId, copy, { create: true, publish: false })),
          audit(db, c.get("admin"), "jobCreated", copy.titleEn, copyId),
        ]);
        return respond(c, copyId, 201);
      }
    }
    return respond(c, id);
  });

  routes.delete("/:id", async (c) => {
    const id = c.req.param("id");
    const current = await load(c.env.DB, id);
    // The database refuses anything but a draft.
    const db = c.env.DB;
    await db.batch([
      db.prepare("DELETE FROM jobs WHERE id = ?").bind(id),
      audit(db, c.get("admin"), "jobDeleted", current.title_en, id),
    ]);
    return c.body(null, 204);
  });

  return routes;
}
