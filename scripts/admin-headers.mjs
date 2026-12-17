// Writes the security headers into the built dashboard, for Cloudflare.
// Run after `flutter build web`: node scripts/admin-headers.mjs
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const admin = join(dirname(fileURLToPath(import.meta.url)), "../apps/admin");
const build = join(admin, "build/web");
if (!existsSync(join(build, "index.html"))) throw new Error("Build the dashboard first: flutter build web --release");

const { API_URL, DEV_SIGN_IN } = JSON.parse(readFileSync(join(admin, "env/production.json"), "utf8"));
const api = new URL(API_URL);
if (api.protocol !== "https:") throw new Error("env/production.json: API_URL must be an https address");
if (DEV_SIGN_IN) throw new Error("env/production.json: DEV_SIGN_IN must not be set");

const headers = JSON.parse(readFileSync(join(admin, "security-headers.json"), "utf8").replaceAll("{API_ORIGIN}", api.origin));
writeFileSync(join(build, "_headers"), `/*\n${Object.entries(headers).map(([name, value]) => `  ${name}: ${value}`).join("\n")}\n`);
console.log(`Wrote ${join(build, "_headers")}`);
