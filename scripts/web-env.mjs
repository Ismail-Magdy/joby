// Prints the website's public settings from apps/web/wrangler.jsonc as KEY=value
// lines, so the build and the running Worker use the same values.
// Usage: node scripts/web-env.mjs >> "$GITHUB_ENV"
import { readFileSync } from "node:fs";

const file = new URL("../apps/web/wrangler.jsonc", import.meta.url);
// The file has whole-line comments only.
const { vars } = JSON.parse(readFileSync(file, "utf8").replace(/^\s*\/\/.*$/gm, ""));

for (const name of ["SITE_URL", "API_URL"]) {
  if (!/^https:\/\/[^\s]+$/.test(vars[name] ?? "")) {
    console.error(`apps/web/wrangler.jsonc: set vars.${name} to the deployed https address first`);
    process.exit(1);
  }
}
for (const [name, value] of Object.entries(vars)) console.log(`${name}=${String(value).replace(/[\r\n]/g, "")}`);
