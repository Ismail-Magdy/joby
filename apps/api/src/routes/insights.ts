import { Hono } from "hono";

import type { AppContext } from "../env.ts";
import { invalid } from "../lib/errors.ts";
import { addDays, isDate, today } from "../lib/time.ts";

const maxRangeDays = 366;

/** Analytics, the activity log and the company list. */
export function insightRoutes() {
  const routes = new Hono<AppContext>();

  routes.get("/companies", async (c) => {
    const { results } = await c.env.DB.prepare("SELECT id, name, logo_key FROM companies ORDER BY name LIMIT 1000").all<{ id: string; name: string; logo_key: string | null }>();
    return c.json({ companies: results.map((row) => ({ id: row.id, name: row.name, logoKey: row.logo_key })) });
  });

  routes.get("/analytics", async (c) => {
    const to = c.req.query("to") ?? today();
    const from = c.req.query("from") ?? (isDate(to) ? addDays(to, -29) : "");
    if (!isDate(from) || !isDate(to) || from > to || addDays(from, maxRangeDays) <= to) throw invalid(["from", "to"]);
    const db = c.env.DB;
    const now = today();

    const jobs = await db
      .prepare(
        `SELECT COUNT(*) AS total,
          COALESCE(SUM(status = 'published' AND (expires_on IS NULL OR expires_on >= ?1)), 0) AS published,
          COALESCE(SUM(status = 'published' AND (expires_on IS NULL OR expires_on >= ?1) AND visibility = 'locked'), 0) AS locked,
          COALESCE(SUM(status = 'published' AND expires_on < ?1), 0) AS expired,
          COALESCE(SUM(status = 'draft'), 0) AS drafts,
          COALESCE(SUM(status = 'archived'), 0) AS archived
         FROM jobs`,
      )
      .bind(now)
      .first<Record<string, number>>();
    const pending = await db.prepare("SELECT COUNT(*) AS n FROM job_candidates WHERE status = 'pending'").first<{ n: number }>();
    const daily = await db
      .prepare("SELECT day, event, SUM(count) AS count FROM analytics_daily WHERE day BETWEEN ? AND ? GROUP BY day, event ORDER BY day")
      .bind(from, to)
      .all<{ day: string; event: string; count: number }>();
    const top = await db
      .prepare(
        `SELECT j.id, j.title_en,
          SUM(CASE WHEN a.event = 'job_details_view' THEN a.count ELSE 0 END) AS views,
          SUM(CASE WHEN a.event = 'apply_now_click' THEN a.count ELSE 0 END) AS apply_clicks
         FROM analytics_daily a JOIN jobs j ON j.id = a.job_id
         WHERE a.day BETWEEN ? AND ? GROUP BY j.id ORDER BY views DESC, apply_clicks DESC, j.id LIMIT 10`,
      )
      .bind(from, to)
      .all<{ id: string; title_en: string; views: number; apply_clicks: number }>();

    return c.json({
      from,
      to,
      jobs: { ...jobs, pending: pending?.n ?? 0 },
      daily: daily.results,
      top: top.results.map((row) => ({ id: row.id, titleEn: row.title_en, views: row.views, applyClicks: row.apply_clicks })),
    });
  });

  routes.get("/audit", async (c) => {
    const size = Math.min(Math.max(Number.parseInt(c.req.query("limit") ?? "50", 10) || 50, 1), 200);
    const before = Number.parseInt(c.req.query("before") ?? "", 10) || Number.MAX_SAFE_INTEGER;
    const { results } = await c.env.DB.prepare("SELECT id, at, actor_name, action, subject FROM audit_log WHERE id < ? ORDER BY id DESC LIMIT ?")
      .bind(before, size)
      .all<{ id: number; at: string; actor_name: string; action: string; subject: string }>();
    return c.json({ entries: results.map((row) => ({ id: row.id, at: row.at, actor: row.actor_name, action: row.action, subject: row.subject })) });
  });

  return routes;
}
