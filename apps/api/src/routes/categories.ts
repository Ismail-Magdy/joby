import { Hono } from "hono";
import { z } from "zod";

import type { AppContext } from "../env.ts";
import { audit } from "../lib/audit.ts";
import { newId } from "../lib/crypto.ts";
import { conflict, notFound } from "../lib/errors.ts";
import { parseBody, slug } from "../lib/validate.ts";

const categoryInput = z.strictObject({
  nameEn: z.string().trim().min(1).max(80),
  nameAr: z.string().trim().min(1).max(80),
  active: z.boolean().default(true),
});

export function categoryRoutes() {
  const routes = new Hono<AppContext>();

  routes.get("/", async (c) => {
    const { results } = await c.env.DB.prepare(
      `SELECT c.id, c.name_en, c.name_ar, c.active, (SELECT COUNT(*) FROM jobs j WHERE j.category_id = c.id) AS job_count
       FROM categories c ORDER BY c.position, c.name_en`,
    ).all<{ id: string; name_en: string; name_ar: string; active: number; job_count: number }>();
    return c.json({ categories: results.map((row) => ({ id: row.id, nameEn: row.name_en, nameAr: row.name_ar, active: row.active === 1, jobCount: row.job_count })) });
  });

  routes.post("/", async (c) => {
    const input = await parseBody(c, categoryInput);
    const id = newId();
    const db = c.env.DB;
    await db.batch([
      db.prepare("INSERT INTO categories (id, name_en, name_ar, active) VALUES (?, ?, ?, ?)").bind(id, input.nameEn, input.nameAr, Number(input.active)),
      audit(db, c.get("admin"), "categorySaved", input.nameEn, id),
    ]);
    return c.json({ id }, 201);
  });

  const find = async (db: D1Database, id: string) => {
    if (!slug.safeParse(id).success) throw notFound();
    const row = await db.prepare("SELECT name_en FROM categories WHERE id = ?").bind(id).first<{ name_en: string }>();
    if (!row) throw notFound();
    return row;
  };

  routes.put("/:id", async (c) => {
    const id = c.req.param("id");
    const db = c.env.DB;
    await find(db, id);
    const input = await parseBody(c, categoryInput);
    await db.batch([
      db.prepare("UPDATE categories SET name_en = ?, name_ar = ?, active = ? WHERE id = ?").bind(input.nameEn, input.nameAr, Number(input.active), id),
      audit(db, c.get("admin"), "categorySaved", input.nameEn, id),
    ]);
    return c.body(null, 204);
  });

  /** A category in use is only deleted after its jobs move elsewhere. */
  routes.delete("/:id", async (c) => {
    const id = c.req.param("id");
    const db = c.env.DB;
    const category = await find(db, id);
    const used = await db.prepare("SELECT COUNT(*) AS n FROM jobs WHERE category_id = ?").bind(id).first<{ n: number }>();
    const statements: D1PreparedStatement[] = [];
    if ((used?.n ?? 0) > 0) {
      const target = c.req.query("reassignTo");
      if (!target || target === id) throw conflict("category_in_use");
      await find(db, target);
      statements.push(
        db.prepare("UPDATE jobs SET category_id = ? WHERE category_id = ?").bind(target, id),
        db.prepare("UPDATE job_candidates SET category_id = ? WHERE category_id = ?").bind(target, id),
      );
    }
    await db.batch([
      ...statements,
      db.prepare("DELETE FROM categories WHERE id = ?").bind(id),
      audit(db, c.get("admin"), "categoryDeleted", category.name_en, id),
    ]);
    return c.body(null, 204);
  });

  return routes;
}
