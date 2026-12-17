import type { Context } from "hono";

import type { AppContext } from "../env.ts";
import { sameSecret } from "./crypto.ts";
import { ApiError } from "./errors.ts";

/** True when the request comes from our own website server. */
export async function fromWebsite(c: Context<AppContext>): Promise<boolean> {
  const secret = c.env.WEB_API_SECRET;
  const given = c.req.header("x-web-secret");
  return Boolean(secret && given && (await sameSecret(given, secret)));
}

/** The visitor's address. A forwarded one is trusted only from the website. */
export async function clientAddress(c: Context<AppContext>): Promise<string> {
  if (await fromWebsite(c)) {
    const forwarded = c.req.header("x-client-ip");
    if (forwarded) return forwarded.slice(0, 64);
  }
  return c.req.header("cf-connecting-ip") ?? "local";
}

const tooMany = () => new ApiError(429, "rate_limited");

const windows = new Map<string, { count: number; resetAt: number }>();

/** A cheaper, per-instance limit for public reads: no database writes. */
export function softLimit(key: string, max: number, windowMs: number): void {
  const now = Date.now();
  let current = windows.get(key);
  if (!current || current.resetAt <= now) {
    if (windows.size > 5000) windows.clear();
    current = { count: 0, resetAt: now + windowMs };
    windows.set(key, current);
  }
  if (++current.count > max) throw tooMany();
}

/**
 * A fixed window counted in the database, so it holds across instances. Used
 * where abuse matters: sign-in, events and ingestion. The in-memory check comes
 * first, so a flood does not spend the free plan's daily database writes.
 */
export async function limit(db: D1Database, key: string, max: number, windowSeconds: number): Promise<void> {
  softLimit(key, max, windowSeconds * 1000);
  const window = Math.floor(Date.now() / 1000 / windowSeconds) * windowSeconds;
  const row = await db
    .prepare(
      `INSERT INTO rate_limits (key, window_start, count) VALUES (?, ?, 1)
       ON CONFLICT (key, window_start) DO UPDATE SET count = count + 1
       RETURNING count`,
    )
    .bind(key, window)
    .first<{ count: number }>();
  if ((row?.count ?? 0) > max) throw tooMany();
}
