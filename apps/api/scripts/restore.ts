// Loads a backup into an EMPTY database that already has the migrations.
//   npm run db:migrate && npm run restore -- backups/<time> [--remote]
import { readFileSync } from "node:fs";
import { join, resolve } from "node:path";

import { runSql, wrangler, target } from "./d1.ts";

const [folder, ...args] = process.argv.slice(2);
if (!folder || folder.startsWith("--")) {
  console.error("Usage: npm run restore -- <backup folder> [--remote]");
  process.exit(1);
}
const dir = resolve(folder);
const data = readFileSync(join(dir, "data.sql"), "utf8");

// The migrations seed categories and locations; the backup replaces them.
// Published jobs are inserted as drafts first, because that is the only way in,
// then published once their details exist.
const published: string[] = [];
const statements = data.replace(/^INSERT INTO "?jobs"? .*$/gm, (line) => {
  if (!line.includes(",'published',")) return line;
  published.push(line.match(/VALUES\('([^']+)'/)![1]!);
  return line.replace(",'published',", ",'draft',");
});
runSql(
  [
    "DELETE FROM categories;",
    "DELETE FROM locations;",
    statements,
    ...published.map((id) => `UPDATE jobs SET status = 'published' WHERE id = '${id}';`),
  ].join("\n"),
  args,
);

const logos = JSON.parse(readFileSync(join(dir, "logos.json"), "utf8")) as { name: string; metadata?: { type?: string } }[];
for (const logo of logos) {
  wrangler(["kv", "key", "put", logo.name, "--binding", "LOGOS", ...target(args), "--path", join(dir, "logos", logo.name), "--metadata", JSON.stringify(logo.metadata ?? {})], { quiet: true });
}
console.log(`Restored from ${dir}.`);
