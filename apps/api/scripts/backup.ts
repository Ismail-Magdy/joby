// Writes the database and every logo to backups/<time>/. The folder holds
// administrator addresses: keep it private and off Git.
//   npm run backup [-- --remote]
import { execFileSync } from "node:child_process";
import { mkdirSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";

import { database, target, wrangler } from "./d1.ts";

const args = process.argv.slice(2);
const stamp = new Date().toISOString().replace(/[:.]/g, "-");
const dir = resolve(args.find((arg) => arg.startsWith("--out="))?.slice(6) ?? join("backups", stamp));
mkdirSync(join(dir, "logos"), { recursive: true, mode: 0o700 });

// Data only: the schema comes from the migrations, so a restore also upgrades.
// Sessions and rate limit counters are deliberately left out.
const tables = ["admins", "categories", "locations", "companies", "jobs", "job_details", "job_candidates", "ignored_candidates", "sources", "audit_log", "analytics_daily"];
wrangler(["d1", "export", database, ...target(args), "--no-schema", ...tables.map((table) => `--table=${table}`), "--output", join(dir, "data.sql")]);

const keys = JSON.parse(wrangler(["kv", "key", "list", "--binding", "LOGOS", ...target(args)], { quiet: true })) as { name: string; metadata?: { type?: string } }[];
for (const key of keys) {
  const bytes = execFileSync("npx", ["wrangler", "kv", "key", "get", key.name, "--binding", "LOGOS", ...target(args)], { maxBuffer: 8 * 1024 * 1024 });
  writeFileSync(join(dir, "logos", key.name), bytes);
}
writeFileSync(join(dir, "logos.json"), JSON.stringify(keys, null, 2));
console.log(`Backup written to ${dir} (${keys.length} logos).`);
