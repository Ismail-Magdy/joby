import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

export const database = "joby-web";

/** `--remote` targets the deployed database; the default is the local one. */
export function target(args: string[]): string[] {
  return args.includes("--remote") ? ["--remote"] : ["--local"];
}

export function wrangler(args: string[], options: { quiet?: boolean } = {}): string {
  return execFileSync("npx", ["wrangler", ...args], {
    encoding: "utf8",
    stdio: ["inherit", "pipe", options.quiet ? "pipe" : "inherit"],
    maxBuffer: 256 * 1024 * 1024,
    env: { ...process.env, WRANGLER_SEND_METRICS: "false" },
  });
}

/** An SQL string literal. */
export const literal = (value: string) => `'${value.replaceAll("'", "''")}'`;

export function runSql(sql: string, args: string[]): void {
  const dir = mkdtempSync(join(tmpdir(), "joby-sql-"));
  try {
    const file = join(dir, "statement.sql");
    writeFileSync(file, sql);
    wrangler(["d1", "execute", database, ...target(args), "--file", file, "--yes"], { quiet: true });
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}
