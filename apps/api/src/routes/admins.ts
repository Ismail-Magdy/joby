import { Hono } from "hono";
import { z } from "zod";

import type { AppContext } from "../env.ts";
import { audit } from "../lib/audit.ts";
import { newId } from "../lib/crypto.ts";
import { notFound } from "../lib/errors.ts";
import { nowIso } from "../lib/time.ts";
import { email, parseBody } from "../lib/validate.ts";

/** All administrators have the same permissions. Only they manage the list. */
export function adminRoutes() {
  const routes = new Hono<AppContext>();

  routes.get("/", async (c) => {
    const { results } = await c.env.DB.prepare("SELECT id, email, name, status, created_at FROM admins ORDER BY created_at, email").all<{
      id: string; email: string; name: string; status: string; created_at: string;
    }>();
    return c.json({ admins: results.map((row) => ({ id: row.id, email: row.email, name: row.name, invited: row.status === "invited", addedAt: row.created_at })) });
  });

  /** Adds an address to the allow-list. No email or password is involved. */
  routes.post("/", async (c) => {
    const input = await parseBody(c, z.strictObject({ name: z.string().trim().min(1).max(80), email }));
    const id = newId();
    const db = c.env.DB;
    await db.batch([
      db.prepare("INSERT INTO admins (id, email, name, created_at) VALUES (?, ?, ?, ?)").bind(id, input.email, input.name, nowIso()),
      audit(db, c.get("admin"), "adminInvited", input.email, id),
    ]);
    return c.json({ id }, 201);
  });

  routes.delete("/:id", async (c) => {
    const id = c.req.param("id");
    const db = c.env.DB;
    const row = await db.prepare("SELECT email FROM admins WHERE id = ?").bind(id).first<{ email: string }>();
    if (!row) throw notFound();
    // The database keeps at least one active administrator. Sessions go too.
    await db.batch([
      db.prepare("DELETE FROM sessions WHERE admin_id = ?").bind(id),
      db.prepare("DELETE FROM admins WHERE id = ?").bind(id),
      audit(db, c.get("admin"), "adminRemoved", row.email, id),
    ]);
    return c.body(null, 204);
  });

  return routes;
}
