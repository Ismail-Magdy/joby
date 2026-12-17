import { collect } from "./collect.ts";
import { ollamaTranslator } from "./ollama.ts";

const setting = (name: string) => process.env[name]?.trim() ?? "";

const apiUrl = (setting("API_URL") || "http://localhost:8787").replace(/\/+$/, "");
const secret = setting("INGEST_SECRET");
if (secret.length < 32) {
  console.error("Set INGEST_SECRET (at least 32 characters) in apps/collector/.env");
  process.exit(1);
}
const host = new URL(apiUrl).hostname;
if (!apiUrl.startsWith("https://") && host !== "localhost" && host !== "127.0.0.1") {
  console.error("The secret is only sent over https, or to this computer.");
  process.exit(1);
}

const model = setting("OLLAMA_MODEL");
try {
  const summary = await collect({
    apiUrl,
    secret,
    locations: setting("COLLECT_LOCATIONS").toLowerCase().split(",").map((word) => word.trim()).filter(Boolean),
    maxPerSource: Math.max(1, Number.parseInt(setting("MAX_PER_SOURCE"), 10) || 30),
    translator: model ? ollamaTranslator(setting("OLLAMA_URL") || "http://localhost:11434", model) : null,
  });
  console.log(`Done: ${JSON.stringify(summary)}`);
  process.exit(summary.failed ? 2 : 0);
} catch (error) {
  console.error(`Could not collect: ${error instanceof Error ? error.message : "unknown error"}`);
  process.exit(1);
}
