import assert from "node:assert/strict";
import { test } from "node:test";

import { importPdf, QuotaError, readJobs, toPdfCandidate } from "../src/pdf-import.ts";

const categories = [{ id: "software", name: "Software" }];
const locations = [{ id: "cairo", name: "Cairo" }];
const pdf = new TextEncoder().encode("%PDF-1.7 fake");
const job = { titleEn: "Backend Engineer", titleAr: "مهندس", companyName: "Acme", categoryId: "software", locationId: "cairo", jobType: "partTime", workMode: "remote", level: "senior", descriptionEn: "Build.", descriptionAr: "ابني", requirementsEn: "", requirementsAr: "", salaryText: "", applyUrl: "mailto:jobs@acme.example", expiresOn: "2027-01-31" };

const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), { status });
const gemini = (answer: unknown, status = 200, seen: { url?: string; headers?: Record<string, string> } = {}) =>
  (async (url: string | URL, init?: RequestInit) => {
    seen.url = String(url);
    seen.headers = init?.headers as Record<string, string>;
    return json({ candidates: [{ content: { parts: [{ text: typeof answer === "string" ? answer : JSON.stringify(answer) }] } }] }, status);
  }) as typeof fetch;

function fakeApi(sent: unknown[]) {
  return (async (url: string | URL, init?: RequestInit) => {
    const path = new URL(String(url)).pathname;
    if (path.endsWith("/sources")) return json({ sources: [], categories, locations });
    sent.push(...(JSON.parse(String(init?.body)) as { candidates: unknown[] }).candidates);
    return json({ created: sent.length, duplicates: 0, rejected: [] });
  }) as typeof fetch;
}

const base = { apiUrl: "http://localhost:8787", secret: "s".repeat(40), geminiKey: "KEY-123", model: "m", pdf, fileName: "today", log: () => {} };

test("a model answer becomes a safe suggestion; unknown values are dropped", () => {
  const ok = toPdfCandidate({ ...job, categoryId: "nope", jobType: "hacker", applyUrl: "javascript:alert(1)", expiresOn: "soon" }, 0, "abc", "today", categories, locations);
  assert.equal(ok?.categoryId, null);
  assert.equal(ok?.jobType, "fullTime");
  assert.equal(ok?.applyUrl, "");
  assert.equal(ok?.expiresOn, null);
  assert.equal(ok?.sourceUrl, "https://pdf-import.invalid/abc/1");
  assert.equal(toPdfCandidate({ ...job, companyName: "" }, 0, "abc", "t", categories, locations), null);
  assert.equal(toPdfCandidate({ ...job, titleAr: "" }, 0, "abc", "t", categories, locations)?.needsTranslation, true);
  assert.equal(toPdfCandidate({ ...job }, 0, "abc", "t", categories, locations)?.applyUrl, "mailto:jobs@acme.example");
});

test("JSON in a code fence is read; anything else is refused", () => {
  assert.equal(readJobs('```json\n{"jobs":[{"a":1}]}\n```').length, 1);
  assert.throws(() => readJobs("no json"));
});

test("the key goes in a header, the PDF becomes suggestions, nothing is published", async () => {
  const seen: { url?: string; headers?: Record<string, string> } = {};
  const sent: unknown[] = [];
  const summary = await importPdf({ ...base, geminiFetch: gemini({ jobs: [job, { titleEn: "", companyName: "X" }] }, 200, seen), apiFetch: fakeApi(sent) });
  assert.deepEqual(summary, { found: 2, created: 1, duplicates: 0, refused: 1 });
  assert.doesNotMatch(seen.url!, /KEY-123/);
  assert.equal(seen.headers?.["x-goog-api-key"], "KEY-123");
  assert.equal(sent.length, 1);
});

test("quota, bad key, unknown model and non-PDF files stop with a clear message", async () => {
  const sent: unknown[] = [];
  await assert.rejects(importPdf({ ...base, geminiFetch: gemini({}, 429), apiFetch: fakeApi(sent) }), QuotaError);
  await assert.rejects(importPdf({ ...base, geminiFetch: gemini({}, 403), apiFetch: fakeApi(sent) }), /refused the key/);
  await assert.rejects(importPdf({ ...base, geminiFetch: gemini({}, 404), apiFetch: fakeApi(sent) }), /GEMINI_MODEL/);
  const bad = (async () => new Response(JSON.stringify({ error: { message: "Unsupported file" } }), { status: 400 })) as typeof fetch;
  await assert.rejects(importPdf({ ...base, geminiFetch: bad, apiFetch: fakeApi(sent) }), /400: Unsupported file/);
  const badKey = (async () => new Response(JSON.stringify({ error: { message: "API key not valid. Please pass a valid API key." } }), { status: 400 })) as typeof fetch;
  await assert.rejects(importPdf({ ...base, geminiFetch: badKey, apiFetch: fakeApi(sent) }), /refused the key/);
  await assert.rejects(importPdf({ ...base, pdf: new TextEncoder().encode("hello"), geminiFetch: gemini({}), apiFetch: fakeApi(sent) }), /not a PDF/);
  assert.equal(sent.length, 0);
});

test("a busy Gemini is retried, then gives up with its own message", async () => {
  let calls = 0;
  const busyOnce = (async () => (++calls === 1 ? new Response(JSON.stringify({ error: { message: "high demand" } }), { status: 503 }) : json({ candidates: [{ content: { parts: [{ text: JSON.stringify({ jobs: [job] }) }] } }] }))) as typeof fetch;
  const sent: unknown[] = [];
  const summary = await importPdf({ ...base, geminiFetch: busyOnce, pause: async () => {}, apiFetch: fakeApi(sent) });
  assert.equal(summary.created, 1);
  assert.equal(calls, 2);
  let always = 0;
  const busy = (async () => (++always, new Response(JSON.stringify({ error: { message: "high demand" } }), { status: 503 }))) as typeof fetch;
  await assert.rejects(importPdf({ ...base, geminiFetch: busy, pause: async () => {}, apiFetch: fakeApi(sent) }), /503: high demand/);
  assert.equal(always, 4);
});
