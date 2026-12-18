import { readFileSync, statSync } from "node:fs";
import { basename } from "node:path";

import { describePdf, importPdf, maxPdfBytes, QuotaError } from "./pdf-import.ts";

const setting = (name: string) => process.env[name]?.trim() ?? "";
const stop = (message: string): never => {
  console.error(message);
  process.exit(1);
};

const describe = process.argv.includes("--describe");
const file = process.argv.slice(2).find((arg) => !arg.startsWith("--"));
if (!file) stop("Usage: npm run import-pdf -- /path/to/jobs.pdf [--describe]");

const apiUrl = (setting("API_URL") || "http://localhost:8787").replace(/\/+$/, "");
const secret = setting("INGEST_SECRET");
if (secret.length < 32) stop("Set INGEST_SECRET (at least 32 characters) in apps/collector/.env");
const host = new URL(apiUrl).hostname;
if (!apiUrl.startsWith("https://") && host !== "localhost" && host !== "127.0.0.1") stop("The secret is only sent over https, or to this computer.");
const geminiKey = setting("GEMINI_API_KEY");
if (!geminiKey) stop("Set GEMINI_API_KEY in apps/collector/.env (a new key from Google AI Studio).");

try {
  const size = statSync(file!).size;
  if (size > maxPdfBytes) stop(`The PDF is larger than ${maxPdfBytes / 1024 / 1024} MB. Split it and import the parts.`);
  if (describe) {
    console.log(await describePdf({ geminiKey, model: setting("GEMINI_MODEL") || "gemini-flash-latest", pdf: readFileSync(file!) }));
    process.exit(0);
  }
  const summary = await importPdf({
    apiUrl,
    secret,
    geminiKey,
    model: setting("GEMINI_MODEL") || "gemini-flash-latest",
    pdf: readFileSync(file!),
    fileName: basename(file!).replace(/\.pdf$/i, ""),
  });
  console.log(`Done: ${summary.found} found, ${summary.created} new suggestions, ${summary.duplicates} already known, ${summary.refused} skipped.`);
  console.log("Open Review in the dashboard to check each one and save it as a draft.");
} catch (error) {
  console.error(`Could not import: ${error instanceof Error ? error.message : "unknown error"}`);
  process.exit(error instanceof QuotaError ? 3 : 1);
}
