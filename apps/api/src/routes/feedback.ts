import { Hono } from "hono";
import { z } from "zod";

import type { AppContext } from "../env.ts";
import { audit } from "../lib/audit.ts";
import { newId } from "../lib/crypto.ts";
import { notFound } from "../lib/errors.ts";
import { limit } from "../lib/limits.ts";
import { nowIso } from "../lib/time.ts";
import { parseBody } from "../lib/validate.ts";

export const feedbackKinds = ["complaint", "suggestion", "other"] as const;
export const feedbackStatuses = ["new", "read", "resolved"] as const;

/** What a visitor may send. The message is plain text and is never rendered as HTML. */
export const feedbackInput = z.strictObject({
  kind: z.enum(feedbackKinds),
  message: z.string().trim().min(10).max(2000),
  name: z.string().trim().max(100).default(""),
  contact: z.string().trim().max(200).default(""),
  locale: z.enum(["en", "ar"]).default("en"),
});

type Row = { id: string; kind: string; message: string; name: string; contact: string; locale: string; status: string; created_at: string };

const present = (row: Row) => ({
  id: row.id, kind: row.kind, message: row.message, name: row.name, contact: row.contact, locale: row.locale, status: row.status, createdAt: row.created_at,
});

/** The visitor side. The website adds the visitor's address; it is only used to limit abuse. */
export async function saveFeedback(c: import("hono").Context<AppContext>, address: string): Promise<Response> {
  await limit(c.env.DB, `feedback:${address}`, 3, 3600);
  // A flood from many addresses must not fill the inbox either.
  await limit(c.env.DB, "feedback:all", 200, 86_400);
  const f = await parseBody(c, feedbackInput);
  const id = newId();
  await c.env.DB.prepare("INSERT INTO feedback (id, kind, message, name, contact, locale, status, created_at) VALUES (?, ?, ?, ?, ?, ?, 'new', ?)")
    .bind(id, f.kind, f.message, f.name, f.contact, f.locale, nowIso())
    .run();
  return c.body(null, 204);
}

/** Administrator side: read, mark and remove what visitors sent. */
export function feedbackRoutes() {
  const routes = new Hono<AppContext>();

  routes.get("/", async (c) => {
    const status = c.req.query("status");
    const filter = feedbackStatuses.includes(status as never) ? status : null;
    const db = c.env.DB;
    const [rows, counts] = await db.batch([
      db.prepare("SELECT * FROM feedback WHERE (?1 IS NULL OR status = ?1) ORDER BY created_at DESC LIMIT 200").bind(filter),
      db.prepare("SELECT status, COUNT(*) AS total FROM feedback GROUP BY status"),
    ]);
    const totals: Record<string, number> = { new: 0, read: 0, resolved: 0 };
    for (const row of (counts?.results ?? []) as { status: string; total: number }[]) totals[row.status] = row.total;
    return c.json({ feedback: ((rows?.results ?? []) as Row[]).map(present), counts: totals });
  });

  routes.put("/:id", async (c) => {
    const id = c.req.param("id");
    const { status } = await parseBody(c, z.strictObject({ status: z.enum(feedbackStatuses) }));
    const db = c.env.DB;
    const row = await db.prepare("SELECT kind FROM feedback WHERE id = ?").bind(id).first<{ kind: string }>();
    if (!row) throw notFound();
    await db.batch([
      db.prepare("UPDATE feedback SET status = ? WHERE id = ?").bind(status, id),
      audit(db, c.get("admin"), "feedbackUpdated", `${row.kind}: ${status}`, id),
    ]);
    return c.body(null, 204);
  });

  routes.delete("/:id", async (c) => {
    const id = c.req.param("id");
    const db = c.env.DB;
    const row = await db.prepare("SELECT kind FROM feedback WHERE id = ?").bind(id).first<{ kind: string }>();
    if (!row) throw notFound();
    await db.batch([db.prepare("DELETE FROM feedback WHERE id = ?").bind(id), audit(db, c.get("admin"), "feedbackDeleted", row.kind, id)]);
    return c.body(null, 204);
  });

  return routes;
}
