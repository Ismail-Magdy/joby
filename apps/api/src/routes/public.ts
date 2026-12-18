import { Hono } from "hono";
import { z } from "zod";

import type { AppContext } from "../env.ts";
import { ApiError, invalid, notFound } from "../lib/errors.ts";
import { clientAddress, fromWebsite, limit, softLimit } from "../lib/limits.ts";
import { likePattern } from "../lib/text.ts";
import { saveFeedback } from "./feedback.ts";
import { today } from "../lib/time.ts";
import { jobTypes, levels, logoKey, parseBody, workModes } from "../lib/validate.ts";

export const pageSize = 8;

const events = ["job_card_click", "job_details_view", "locked_job_click", "apply_now_click"] as const;
const uuid = z.uuid();

/** The only columns selected for any listed job. */
const cardColumns = "j.id, j.title_en, j.title_ar, j.visibility, co.name AS company_name, co.logo_key";
/** Selected only for rows already known to be unlocked. */
const detailColumns = `j.id, j.category_id, j.location_id, j.job_type, j.work_mode, j.level, j.published_at, j.expires_on,
  d.description_en, d.description_ar, d.requirements_en, d.requirements_ar, d.salary_text, d.apply_url`;

type CardRow = { id: string; title_en: string; title_ar: string; visibility: "public" | "locked"; company_name: string; logo_key: string | null };
type DetailRow = {
  id: string; category_id: string; location_id: string | null; job_type: string; work_mode: string; level: string;
  published_at: string; expires_on: string | null; description_en: string; description_ar: string;
  requirements_en: string; requirements_ar: string; salary_text: string; apply_url: string;
};

/** Builds the response. A locked job gets the card fields and nothing else. */
async function present(db: D1Database, cards: CardRow[]) {
  const open = cards.filter((card) => card.visibility === "public").map((card) => card.id);
  const details = new Map<string, DetailRow>();
  if (open.length > 0) {
    const { results } = await db
      .prepare(
        `SELECT ${detailColumns} FROM jobs j JOIN job_details d ON d.job_id = j.id
         WHERE j.visibility = 'public' AND j.id IN (${open.map(() => "?").join(",")})`,
      )
      .bind(...open)
      .all<DetailRow>();
    for (const row of results) details.set(row.id, row);
  }

  return cards.map((card) => {
    const summary = { id: card.id, titleEn: card.title_en, titleAr: card.title_ar, companyName: card.company_name, logoKey: card.logo_key };
    const row = details.get(card.id);
    if (!row) return { ...summary, visibility: "locked" as const };
    return {
      ...summary,
      visibility: "public" as const,
      categoryId: row.category_id,
      locationId: row.location_id,
      jobType: row.job_type,
      workMode: row.work_mode,
      level: row.level,
      publishedAt: row.published_at.slice(0, 10),
      expiresOn: row.expires_on,
      descriptionEn: row.description_en,
      descriptionAr: row.description_ar,
      requirementsEn: row.requirements_en,
      requirementsAr: row.requirements_ar,
      salaryText: row.salary_text,
      applyUrl: row.apply_url,
    };
  });
}

const oneOf = <T extends string>(value: string | undefined, allowed: readonly T[]) => allowed.find((item) => item === value) ?? "";

/** Listed means published and not past its closing date. */
const listed = "j.status = 'published' AND (j.expires_on IS NULL OR j.expires_on >= ?)";
const from = "FROM jobs j JOIN companies co ON co.id = j.company_id";

export function publicRoutes() {
  const routes = new Hono<AppContext>();

  routes.use("*", async (c, next) => {
    if (c.req.method === "GET" && !(await fromWebsite(c))) softLimit(await clientAddress(c), 240, 60_000);
    await next();
  });

  routes.get("/reference", async (c) => {
    const [categories, locations] = await c.env.DB.batch<{ id: string; name_en: string; name_ar: string }>([
      c.env.DB.prepare("SELECT id, name_en, name_ar FROM categories WHERE active = 1 ORDER BY position, name_en"),
      c.env.DB.prepare("SELECT id, name_en, name_ar FROM locations ORDER BY position, name_en"),
    ]);
    const map = (rows: { id: string; name_en: string; name_ar: string }[]) => rows.map((row) => ({ id: row.id, nameEn: row.name_en, nameAr: row.name_ar }));
    return c.json({ categories: map(categories!.results), locations: map(locations!.results) });
  });

  routes.get("/jobs", async (c) => {
    const query = (name: string) => (c.req.query(name) ?? "").trim().slice(0, 100);
    const filters = [
      ["j.category_id = ?", query("category")],
      ["j.location_id = ?", query("location")],
      ["j.job_type = ?", oneOf(query("type"), jobTypes)],
      ["j.work_mode = ?", oneOf(query("mode"), workModes)],
      ["j.level = ?", oneOf(query("level"), levels)],
    ].filter(([, value]) => value) as [string, string][];

    const where = [listed];
    const values: unknown[] = [today()];
    // A locked job matching a filter would reveal the hidden value.
    if (filters.length > 0) where.push("j.visibility = 'public'");
    for (const [clause, value] of filters) {
      where.push(clause);
      values.push(value);
    }
    const q = query("q");
    if (q) {
      where.push("(j.title_en LIKE ? ESCAPE '\\' OR j.title_ar LIKE ? ESCAPE '\\' OR co.name LIKE ? ESCAPE '\\')");
      const pattern = likePattern(q);
      values.push(pattern, pattern, pattern);
    }
    const clause = `WHERE ${where.join(" AND ")}`;
    const total = (await c.env.DB.prepare(`SELECT COUNT(*) AS n ${from} ${clause}`).bind(...values).first<{ n: number }>())?.n ?? 0;

    const requested = Number.parseInt(query("page"), 10);
    const pageCount = Math.max(1, Math.ceil(total / pageSize));
    const page = Math.min(Number.isInteger(requested) && requested > 0 ? requested : 1, pageCount);
    // A locked job's closing date is hidden, so it must not affect its position.
    const order =
      query("sort") === "closing"
        ? "(j.visibility = 'locked'), (j.visibility = 'public' AND j.expires_on IS NULL), CASE WHEN j.visibility = 'public' THEN j.expires_on END, j.published_at DESC, j.id"
        : "j.published_at DESC, j.id";
    const { results } = await c.env.DB.prepare(`SELECT ${cardColumns} ${from} ${clause} ORDER BY ${order} LIMIT ? OFFSET ?`)
      .bind(...values, pageSize, (page - 1) * pageSize)
      .all<CardRow>();

    return c.json({ items: await present(c.env.DB, results), total, page, pageCount });
  });

  routes.get("/jobs/:id", async (c) => {
    const id = c.req.param("id");
    if (!uuid.safeParse(id).success) throw notFound();
    const card = await c.env.DB.prepare(`SELECT ${cardColumns} ${from} WHERE ${listed} AND j.id = ?`).bind(today(), id).first<CardRow>();
    if (!card) throw notFound();
    const [job] = await present(c.env.DB, [card]);
    return c.json({ job });
  });

  routes.get("/logos/:key", async (c) => {
    const key = c.req.param("key");
    if (!logoKey.safeParse(key).success) throw notFound();
    const { value, metadata } = await c.env.LOGOS.getWithMetadata<{ type: string }>(key, "arrayBuffer");
    if (!value || !metadata) throw notFound();
    return c.body(value, 200, {
      "Content-Type": metadata.type,
      // A new upload gets a new key, so this never goes stale.
      "Cache-Control": "public, max-age=31536000, immutable",
      "Cross-Origin-Resource-Policy": "cross-origin",
    });
  });

  routes.post("/events", async (c) => {
    // Browsers reach this through the website, which adds the visitor address.
    await limit(c.env.DB, `events:${await clientAddress(c)}`, 60, 60);
    const { event, jobId } = await parseBody(c, z.strictObject({ event: z.enum(events), jobId: uuid }));
    const day = today();
    const job = await c.env.DB.prepare(`SELECT j.id FROM jobs j WHERE ${listed} AND j.id = ?`).bind(day, jobId).first();
    if (!job) throw invalid();
    await c.env.DB.prepare(
      `INSERT INTO analytics_daily (day, job_id, event, count) VALUES (?, ?, ?, 1)
       ON CONFLICT (day, job_id, event) DO UPDATE SET count = count + 1`,
    )
      .bind(day, jobId, event)
      .run();
    return c.body(null, 204);
  });

  routes.post("/feedback", async (c) => saveFeedback(c, await clientAddress(c)));

  routes.all("*", () => {
    throw new ApiError(404, "not_found");
  });

  return routes;
}
