import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

import { createLocalJWKSet, exportJWK, generateKeyPair, SignJWT } from "jose";
import { getPlatformProxy } from "wrangler";

import { createApp } from "../src/app.ts";
import type { Env } from "../src/env.ts";
import { today, addDays } from "../src/lib/time.ts";

export const clientId = "test-client.apps.googleusercontent.com";
export const ingestSecret = "ingest-secret-for-tests-0123456789abcdef";
export const webSecret = "web-secret-for-tests-0123456789abcdef";
export const inDays = (days: number) => addDays(today(), days);

type Options = { token?: string; body?: unknown; headers?: Record<string, string>; env?: Partial<Env>; raw?: BodyInit };

// Other packages use this harness too, so it does not rely on the current folder.
const apiRoot = fileURLToPath(new URL("..", import.meta.url));

/** A fresh local database with every migration applied, and the app on top. */
export async function setup(options: { gemini?: typeof fetch } = {}) {
  const dir = mkdtempSync(join(tmpdir(), "joby-api-"));
  execFileSync("npx", ["wrangler", "d1", "migrations", "apply", "joby-web", "--local", "--persist-to", dir], {
    cwd: apiRoot,
    stdio: "pipe",
    env: { ...process.env, CI: "true", WRANGLER_SEND_METRICS: "false" },
  });
  const configPath = join(dir, "vars");
  writeFileSync(configPath, "");
  const proxy = await getPlatformProxy<Env>({ configPath: join(apiRoot, "wrangler.jsonc"), persist: { path: join(dir, "v3") }, envFiles: [] });
  const env: Env = {
    DB: proxy.env.DB,
    LOGOS: proxy.env.LOGOS,
    ENVIRONMENT: "development",
    DEV_LOGIN: "true",
    ADMIN_ORIGINS: "http://localhost:8080",
    GOOGLE_CLIENT_ID: clientId,
    WEB_API_SECRET: webSecret,
    INGEST_SECRET: ingestSecret,
  };

  const { publicKey, privateKey } = await generateKeyPair("RS256");
  const jwks = createLocalJWKSet({ keys: [{ ...(await exportJWK(publicKey)), alg: "RS256", kid: "test" }] });
  const app = createApp({ googleKeys: jwks, gemini: options.gemini });

  const googleToken = (claims: Record<string, unknown> = {}, expires = "5m") =>
    new SignJWT({ email: "owner@joby.test", email_verified: true, sub: "google-1", aud: clientId, iss: "https://accounts.google.com", ...claims })
      .setProtectedHeader({ alg: "RS256", kid: "test" })
      .setExpirationTime(expires)
      .sign(privateKey);

  let address = 0;

  async function call(method: string, path: string, options: Options = {}) {
    const headers: Record<string, string> = {
      // Each call comes from its own address unless a test says otherwise.
      "cf-connecting-ip": `10.0.${Math.floor(address / 250)}.${address++ % 250}`,
      ...options.headers,
    };
    if (options.token) headers.authorization = `Bearer ${options.token}`;
    if (options.body !== undefined) headers["content-type"] ??= "application/json";
    const response = await app.fetch(
      new Request(`http://localhost${path}`, { method, headers, body: options.raw ?? (options.body === undefined ? undefined : JSON.stringify(options.body)) }),
      { ...env, ...options.env },
    );
    const text = await response.text();
    let json: any = null;
    try {
      json = JSON.parse(text);
    } catch {}
    return { status: response.status, json, text, headers: response.headers };
  }

  async function addAdmin(email: string, name = "Owner") {
    await env.DB.prepare("INSERT INTO admins (id, email, name, created_at) VALUES (?, ?, ?, ?)")
      .bind(crypto.randomUUID(), email, name, new Date().toISOString())
      .run();
  }

  async function signIn(email = "owner@joby.test"): Promise<string> {
    const response = await call("POST", "/v1/auth/dev", { body: { email } });
    if (response.status !== 200) throw new Error(`sign in failed: ${response.text}`);
    return response.json.token;
  }

  async function dispose() {
    await proxy.dispose();
    rmSync(dir, { recursive: true, force: true });
  }

  return { env, call, addAdmin, signIn, googleToken, dispose, dir };
}

export type Harness = Awaited<ReturnType<typeof setup>>;

export const completeJob = (overrides: Record<string, unknown> = {}) => ({
  titleEn: "Flutter Developer",
  titleAr: "مطور فلاتر",
  companyName: "Nileview",
  categoryId: "software",
  locationId: "cairo",
  jobType: "fullTime",
  workMode: "hybrid",
  level: "mid",
  descriptionEn: "## Role\n- Build apps",
  descriptionAr: "## الدور\n- بناء التطبيقات",
  requirementsEn: "- Dart",
  requirementsAr: "- دارت",
  salaryText: "Negotiable",
  applyUrl: "https://example.com/apply",
  expiresOn: inDays(30),
  visibility: "public",
  ...overrides,
});
