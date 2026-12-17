import { Hono } from "hono";
import { z } from "zod";

import type { AppContext } from "../env.ts";
import { audit } from "../lib/audit.ts";
import { newId } from "../lib/crypto.ts";
import { notFound } from "../lib/errors.ts";
import { parseBody } from "../lib/validate.ts";

export const sourceKinds = ["greenhouse", "lever", "ashby", "rss"] as const;

/** Board sources may only point at the provider's own public API. */
const apiHosts: Partial<Record<(typeof sourceKinds)[number], string>> = {
  greenhouse: "boards-api.greenhouse.io",
  lever: "api.lever.co",
  ashby: "api.ashbyhq.com",
};

/** Refuses addresses inside a private network: the collector fetches these. */
export function isPublicAddress(value: string): boolean {
  let url: URL;
  try {
    url = new URL(value);
  } catch {
    return false;
  }
  const host = url.hostname;
  if (url.protocol !== "https:" || url.username || url.password || (url.port && url.port !== "443")) return false;
  // Names only: no IP literals, no local names.
  return /^([a-z0-9-]+\.)+[a-z]{2,}$/i.test(host) && !/(^|\.)(localhost|local|internal|lan|home|arpa)$/i.test(host);
}

const sourceInput = z
  .strictObject({
    name: z.string().trim().min(1).max(100),
    kind: z.enum(sourceKinds),
    url: z.string().trim().max(500).refine(isPublicAddress),
    companyName: z.string().trim().max(100).default(""),
    termsNote: z.string().trim().min(1).max(500),
    active: z.boolean().default(false),
  })
  .refine((source) => !apiHosts[source.kind] || new URL(source.url).hostname === apiHosts[source.kind], { path: ["url"] });

type SourceRow = { id: string; name: string; kind: string; url: string; company_name: string; terms_note: string; active: number; last_run_at: string | null; last_result: string };

export const presentSource = (row: SourceRow) => ({
  id: row.id, name: row.name, kind: row.kind, url: row.url, companyName: row.company_name, termsNote: row.terms_note,
  active: row.active === 1, lastRunAt: row.last_run_at, lastResult: row.last_result,
});

export function sourceRoutes() {
  const routes = new Hono<AppContext>();

  routes.get("/", async (c) => {
    const { results } = await c.env.DB.prepare("SELECT * FROM sources ORDER BY name").all<SourceRow>();
    return c.json({ sources: results.map(presentSource) });
  });

  routes.post("/", async (c) => {
    const s = await parseBody(c, sourceInput);
    const id = newId();
    const db = c.env.DB;
    await db.batch([
      db.prepare("INSERT INTO sources (id, name, kind, url, company_name, terms_note, active) VALUES (?, ?, ?, ?, ?, ?, ?)").bind(id, s.name, s.kind, s.url, s.companyName, s.termsNote, Number(s.active)),
      audit(db, c.get("admin"), "sourceSaved", s.name, id),
    ]);
    return c.json({ id }, 201);
  });

  const find = async (db: D1Database, id: string) => {
    const row = await db.prepare("SELECT name FROM sources WHERE id = ?").bind(id).first<{ name: string }>();
    if (!row) throw notFound();
    return row;
  };

  routes.put("/:id", async (c) => {
    const id = c.req.param("id");
    const db = c.env.DB;
    await find(db, id);
    const s = await parseBody(c, sourceInput);
    await db.batch([
      db.prepare("UPDATE sources SET name = ?, kind = ?, url = ?, company_name = ?, terms_note = ?, active = ? WHERE id = ?").bind(s.name, s.kind, s.url, s.companyName, s.termsNote, Number(s.active), id),
      audit(db, c.get("admin"), "sourceSaved", s.name, id),
    ]);
    return c.body(null, 204);
  });

  routes.delete("/:id", async (c) => {
    const id = c.req.param("id");
    const db = c.env.DB;
    const source = await find(db, id);
    await db.batch([db.prepare("DELETE FROM sources WHERE id = ?").bind(id), audit(db, c.get("admin"), "sourceDeleted", source.name, id)]);
    return c.body(null, 204);
  });

  return routes;
}
