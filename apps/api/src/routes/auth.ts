import { Hono, type Context, type MiddlewareHandler } from "hono";
import { createRemoteJWKSet, jwtVerify, type JWTVerifyGetKey } from "jose";
import { z } from "zod";

import type { Admin, AppContext } from "../env.ts";
import { randomToken, sha256 } from "../lib/crypto.ts";
import { ApiError, notFound } from "../lib/errors.ts";
import { clientAddress, limit } from "../lib/limits.ts";
import { nowIso } from "../lib/time.ts";
import { email as emailSchema, parseBody } from "../lib/validate.ts";

const sessionHours = 8;
const idleMinutes = 30;

export const googleKeys = createRemoteJWKSet(new URL("https://www.googleapis.com/oauth2/v3/certs"));

const unauthorized = () => new ApiError(401, "unauthorized");

type AdminRow = { id: string; email: string; name: string; google_sub: string | null; status: string };

async function startSession(c: Context<AppContext>, row: AdminRow) {
  const token = randomToken();
  const now = new Date();
  const expiresAt = new Date(now.getTime() + sessionHours * 3_600_000).toISOString();
  await c.env.DB.prepare("INSERT INTO sessions (token_hash, admin_id, created_at, expires_at, last_seen_at) VALUES (?, ?, ?, ?, ?)")
    .bind(await sha256(token), row.id, now.toISOString(), expiresAt, now.toISOString())
    .run();
  return c.json({ token, expiresAt, admin: { id: row.id, email: row.email, name: row.name } });
}

/** Requires a live session of a current administrator. */
export const requireAdmin: MiddlewareHandler<AppContext> = async (c, next) => {
  const token = c.req.header("authorization")?.match(/^Bearer ([0-9a-f]{64})$/)?.[1];
  if (!token) throw unauthorized();
  const tokenHash = await sha256(token);
  const row = await c.env.DB.prepare(
    `SELECT a.id, a.email, a.name, s.expires_at, s.last_seen_at
     FROM sessions s JOIN admins a ON a.id = s.admin_id
     WHERE s.token_hash = ? AND a.status = 'active'`,
  )
    .bind(tokenHash)
    .first<Admin & { expires_at: string; last_seen_at: string }>();

  const now = Date.now();
  if (!row || Date.parse(row.expires_at) <= now || now - Date.parse(row.last_seen_at) > idleMinutes * 60_000) {
    throw unauthorized();
  }
  // At most one write a minute.
  if (now - Date.parse(row.last_seen_at) > 60_000) {
    await c.env.DB.prepare("UPDATE sessions SET last_seen_at = ? WHERE token_hash = ?").bind(nowIso(), tokenHash).run();
  }
  c.set("admin", { id: row.id, email: row.email, name: row.name });
  c.set("tokenHash", tokenHash);
  await next();
};

const isLocalhost = (url: string) => ["localhost", "127.0.0.1", "[::1]"].includes(new URL(url).hostname);

export function authRoutes(keys: JWTVerifyGetKey) {
  const routes = new Hono<AppContext>();

  routes.post("/google", async (c) => {
    await limit(c.env.DB, `auth:${await clientAddress(c)}`, 10, 60);
    const { idToken } = await parseBody(c, z.strictObject({ idToken: z.string().min(1).max(5000) }));
    if (!c.env.GOOGLE_CLIENT_ID) throw new ApiError(503, "google_not_configured");

    let claims: { sub?: string; email?: unknown; email_verified?: unknown };
    try {
      claims = (
        await jwtVerify(idToken, keys, {
          algorithms: ["RS256"],
          audience: c.env.GOOGLE_CLIENT_ID,
          issuer: ["https://accounts.google.com", "accounts.google.com"],
          requiredClaims: ["exp", "sub"],
        })
      ).payload;
    } catch {
      throw unauthorized();
    }
    if (typeof claims.email !== "string" || claims.email_verified !== true || !claims.sub) throw unauthorized();

    const row = await c.env.DB.prepare("SELECT id, email, name, google_sub, status FROM admins WHERE email = ?")
      .bind(claims.email.toLowerCase())
      .first<AdminRow>();
    // Not on the allow-list, or the address now belongs to a different account.
    if (!row || (row.google_sub && row.google_sub !== claims.sub)) throw new ApiError(403, "not_an_admin");

    await c.env.DB.prepare("UPDATE admins SET google_sub = ?, status = 'active', last_login_at = ? WHERE id = ?")
      .bind(claims.sub, nowIso(), row.id)
      .run();
    return startSession(c, row);
  });

  // Local development without a Google OAuth client. All three conditions are
  // required, so a production deployment cannot expose it.
  routes.post("/dev", async (c) => {
    if (c.env.ENVIRONMENT !== "development" || c.env.DEV_LOGIN !== "true" || !isLocalhost(c.req.url)) throw notFound();
    await limit(c.env.DB, "auth:dev", 30, 60);
    const { email } = await parseBody(c, z.strictObject({ email: emailSchema }));
    const row = await c.env.DB.prepare("SELECT id, email, name, google_sub, status FROM admins WHERE email = ?")
      .bind(email)
      .first<AdminRow>();
    if (!row) throw new ApiError(403, "not_an_admin");
    await c.env.DB.prepare("UPDATE admins SET status = 'active', last_login_at = ? WHERE id = ?").bind(nowIso(), row.id).run();
    return startSession(c, row);
  });

  routes.get("/me", requireAdmin, (c) => c.json({ admin: c.get("admin") }));

  routes.post("/logout", requireAdmin, async (c) => {
    await c.env.DB.prepare("DELETE FROM sessions WHERE token_hash = ?").bind(c.get("tokenHash")).run();
    return c.body(null, 204);
  });

  return routes;
}
