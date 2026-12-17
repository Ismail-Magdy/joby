import { toCandidate } from "./classify.ts";
import type { Translator } from "./ollama.ts";
import { adapters } from "./sources/index.ts";
import type { Candidate, Named, Source } from "./types.ts";

const maxFeedBytes = 8 * 1024 * 1024;
// A free Worker allows a limited number of database queries per request.
const batch = 15;

export type Options = {
  apiUrl: string;
  secret: string;
  /** Lower-case words; empty keeps every location. */
  locations: string[];
  maxPerSource: number;
  translator: Translator | null;
  /** Replaced in tests. */
  apiFetch?: typeof fetch;
  feedFetch?: typeof fetch;
  log?: (line: string) => void;
};

export type Summary = { sources: number; failed: number; created: number; duplicates: number; invalid: number; translated: number };

async function readFeed(url: string, request: typeof fetch): Promise<string> {
  if (new URL(url).protocol !== "https:") throw new Error("Only https feeds are read");
  // A redirect could lead anywhere, including this computer's own network.
  const response = await request(url, {
    redirect: "error",
    headers: { "User-Agent": "JOBY-Collector/0.1", Accept: "application/json, application/rss+xml, application/atom+xml, application/xml" },
    signal: AbortSignal.timeout(30_000),
  });
  if (!response.ok) throw new Error(`The feed answered ${response.status}`);
  const reader = response.body?.getReader();
  if (!reader) return "";
  const decoder = new TextDecoder();
  let body = "";
  let size = 0;
  for (;;) {
    const { done, value } = await reader.read();
    if (done) return body + decoder.decode();
    size += value.byteLength;
    if (size > maxFeedBytes) {
      await reader.cancel();
      throw new Error("The feed is too large");
    }
    body += decoder.decode(value, { stream: true });
  }
}

export async function collect(options: Options): Promise<Summary> {
  const { apiFetch = fetch, feedFetch = fetch, log = console.log } = options;
  const summary: Summary = { sources: 0, failed: 0, created: 0, duplicates: 0, invalid: 0, translated: 0 };

  async function api<T>(method: string, path: string, body?: unknown): Promise<T> {
    const response = await apiFetch(`${options.apiUrl}/v1/ingest${path}`, {
      method,
      headers: { Authorization: `Bearer ${options.secret}`, ...(body ? { "Content-Type": "application/json" } : {}) },
      body: body ? JSON.stringify(body) : undefined,
      signal: AbortSignal.timeout(30_000),
    });
    if (!response.ok) throw new Error(`The API answered ${response.status} to ${method} ${path}`);
    return (response.status === 204 ? undefined : await response.json()) as T;
  }

  const setup = await api<{ sources: Source[]; categories: Named[]; locations: Named[] }>("GET", "/sources");

  for (const source of setup.sources) {
    summary.sources++;
    let result: string;
    try {
      const adapter = adapters[source.kind];
      const openings = adapter.parse(await readFeed(adapter.url(source), feedFetch), source);
      const wanted = openings.filter((opening) => !options.locations.length || options.locations.some((word) => `${opening.location} ${opening.remote ? "remote" : ""}`.toLowerCase().includes(word)));
      const candidates = wanted
        .map((opening) => toCandidate(opening, source, setup.categories, setup.locations))
        .filter((candidate): candidate is Candidate => candidate !== null)
        .slice(0, options.maxPerSource);

      let created = 0;
      let duplicates = 0;
      let invalid = 0;
      for (let start = 0; start < candidates.length; start += batch) {
        const sent = await api<{ created: number; duplicates: number; rejected: unknown[] }>("POST", "/candidates", { candidates: candidates.slice(start, start + batch) });
        created += sent.created;
        duplicates += sent.duplicates;
        invalid += sent.rejected.length;
      }
      summary.created += created;
      summary.duplicates += duplicates;
      summary.invalid += invalid;
      result = `${openings.length} read, ${created} new, ${duplicates} already known${invalid ? `, ${invalid} refused` : ""}`;
    } catch (error) {
      // One broken source must not stop the others.
      summary.failed++;
      result = `failed: ${error instanceof Error ? error.message : "unknown error"}`;
    }
    log(`${source.name}: ${result}`);
    await api("POST", `/sources/${source.id}/result`, { result: result.slice(0, 300) });
  }

  // Also picks up what earlier runs could not translate.
  if (options.translator) {
    const waiting = await api<{ candidates: { id: string; titleEn: string; descriptionEn: string; requirementsEn: string }[] }>("GET", "/untranslated");
    for (const item of waiting.candidates) {
      try {
        const translation = await options.translator({ title: item.titleEn, description: item.descriptionEn, requirements: item.requirementsEn });
        if (!translation) {
          log(`No usable translation for "${item.titleEn}"`);
          continue;
        }
        await api("POST", `/candidates/${item.id}/translation`, translation);
        summary.translated++;
      } catch (error) {
        log(`Translation stopped: ${error instanceof Error ? error.message : "unknown error"}. It will be retried next run.`);
        break;
      }
    }
  }
  return summary;
}
