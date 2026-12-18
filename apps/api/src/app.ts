import { Hono } from "hono";
import { cors } from "hono/cors";
import type { JWTVerifyGetKey } from "jose";

import type { AppContext } from "./env.ts";
import { ApiError, fromDatabase } from "./lib/errors.ts";
import { adminRoutes } from "./routes/admins.ts";
import { authRoutes, googleKeys, requireAdmin } from "./routes/auth.ts";
import { candidateRoutes } from "./routes/candidates.ts";
import { categoryRoutes } from "./routes/categories.ts";
import { importRoutes } from "./routes/imports.ts";
import { ingestRoutes } from "./routes/ingest.ts";
import { insightRoutes } from "./routes/insights.ts";
import { jobRoutes } from "./routes/jobs.ts";
import { feedbackRoutes } from "./routes/feedback.ts";
import { logoRoutes } from "./routes/logos.ts";
import { publicRoutes } from "./routes/public.ts";
import { sourceRoutes } from "./routes/sources.ts";

/** `googleKeys` is replaceable so tests can sign their own tokens. */
export function createApp(options: { googleKeys?: JWTVerifyGetKey; gemini?: typeof fetch } = {}) {
  const app = new Hono<AppContext>();

  app.use("*", async (c, next) => {
    await next();
    c.res.headers.set("X-Content-Type-Options", "nosniff");
    c.res.headers.set("Referrer-Policy", "no-referrer");
    c.res.headers.set("Content-Security-Policy", "default-src 'none'; frame-ancestors 'none'");
    c.res.headers.set("Strict-Transport-Security", "max-age=31536000");
    if (!c.res.headers.has("Cache-Control")) c.res.headers.set("Cache-Control", "no-store");
  });

  // Browsers may call the API only from the admin dashboard. Sessions travel in
  // a header, not a cookie, so there is nothing for a forged request to reuse.
  app.use("*", (c, next) => {
    const allowed = c.env.ADMIN_ORIGINS.split(",").map((origin) => origin.trim()).filter(Boolean);
    return cors({
      origin: (origin) => (allowed.includes(origin) ? origin : null),
      allowMethods: ["GET", "POST", "PUT", "DELETE"],
      allowHeaders: ["Authorization", "Content-Type"],
      maxAge: 600,
    })(c, next);
  });

  app.get("/v1/health", async (c) => {
    await c.env.DB.prepare("SELECT 1 FROM categories LIMIT 1").first();
    return c.json({ ok: true });
  });

  app.route("/v1/public", publicRoutes());
  app.route("/v1/auth", authRoutes(options.googleKeys ?? googleKeys));
  app.route("/v1/ingest", ingestRoutes());

  // Every administrator route sits behind the same check.
  const admin = new Hono<AppContext>();
  admin.use("*", requireAdmin);
  admin.route("/jobs", jobRoutes());
  admin.route("/candidates", candidateRoutes());
  admin.route("/categories", categoryRoutes());
  admin.route("/admins", adminRoutes());
  admin.route("/logos", logoRoutes());
  admin.route("/sources", sourceRoutes());
  admin.route("/imports", importRoutes(options.gemini));
  admin.route("/feedback", feedbackRoutes());
  admin.route("/", insightRoutes());
  app.route("/v1/admin", admin);

  app.notFound((c) => c.json({ error: "not_found" }, 404));

  app.onError((error, c) => {
    const known = error instanceof ApiError ? error : fromDatabase(error);
    if (known) return c.json({ error: known.code, fields: known.fields, detail: known.detail }, known.status);
    // Details go to the logs, never to the client.
    const id = crypto.randomUUID();
    console.error(JSON.stringify({ id, path: c.req.path, method: c.req.method, error: error instanceof Error ? error.message : String(error) }));
    // A daily free-plan limit looks like this: say so instead of "broken".
    if (/limit|quota|exceeded/i.test(error instanceof Error ? error.message : "")) return c.json({ error: "over_capacity", id }, 503);
    return c.json({ error: "server_error", id }, 500);
  });

  return app;
}

/** Daily housekeeping. Nothing the product relies on happens here. */
export async function cleanUp(db: D1Database, now = new Date()): Promise<void> {
  await db.batch([
    db.prepare("DELETE FROM sessions WHERE expires_at <= ?").bind(now.toISOString()),
    db.prepare("DELETE FROM rate_limits WHERE window_start < ?").bind(Math.floor(now.getTime() / 1000) - 86_400),
  ]);
}
