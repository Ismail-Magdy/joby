// Runs the collector against the real API on a throwaway local database.
// Needs `npm ci` in apps/api as well.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { after, before, test } from "node:test";

import { ingestSecret, setup, type Harness } from "../../api/test/harness.ts";
import { collect, type Options } from "../src/collect.ts";
import { importPdf } from "../src/pdf-import.ts";

let h: Harness;
let token: string;
before(async () => {
  h = await setup();
  await h.addAdmin("owner@joby.test");
  token = await h.signIn();
});
after(() => h.dispose());

/** Sends the collector's requests straight into the API. */
const apiFetch = (async (url: string | URL, init?: RequestInit) => {
  const { pathname } = new URL(String(url));
  const headers = init?.headers as Record<string, string>;
  const response = await h.call(init?.method ?? "GET", pathname, {
    token: headers.Authorization?.replace("Bearer ", ""),
    raw: init?.body as string | undefined,
    headers: { "content-type": "application/json", "cf-connecting-ip": "127.0.0.1" },
  });
  return new Response(response.status === 204 ? null : response.text, { status: response.status });
}) as typeof fetch;

test("a feed becomes reviewable suggestions, translated, published by nobody", async () => {
  const added = await h.call("POST", "/v1/admin/sources", {
    token,
    body: { name: "Acme", kind: "greenhouse", url: "https://boards-api.greenhouse.io/v1/boards/acme/jobs", companyName: "Acme", termsNote: "Public API", active: true },
  });
  assert.equal(added.status, 201, added.text);

  const options: Options = {
    apiUrl: "http://localhost:8787",
    secret: ingestSecret,
    locations: [],
    maxPerSource: 30,
    translator: null,
    apiFetch,
    feedFetch: (async () => new Response(readFileSync(new URL("./fixtures/greenhouse.json", import.meta.url)))) as typeof fetch,
    log: () => {},
  };
  assert.deepEqual(await collect(options), { sources: 1, failed: 0, created: 2, duplicates: 0, invalid: 0, translated: 0 });

  // The computer was without a model; a later run finishes the translation.
  const later = await collect({ ...options, translator: async () => ({ titleAr: "وظيفة", descriptionAr: "وصف", requirementsAr: "متطلبات" }) });
  assert.deepEqual([later.created, later.duplicates, later.translated], [0, 2, 2]);

  const waiting = (await h.call("GET", "/v1/admin/candidates", { token })).json.candidates;
  assert.equal(waiting.length, 2);
  assert.ok(waiting.every((item: any) => item.titleAr === "وظيفة" && item.needsTranslation === false && item.status === "pending"));
  assert.equal((await h.call("GET", "/v1/public/jobs")).json.total, 0);
  const sources = (await h.call("GET", "/v1/admin/sources", { token })).json.sources;
  assert.match(sources[0].lastResult, /3 read/);
});

test("a PDF becomes pending suggestions; approving one makes a draft, nothing goes public", async () => {
  const jobs = [
    { titleEn: "Data Analyst", titleAr: "محلل بيانات", companyName: "Lotus", categoryId: "data-ai", locationId: "cairo", jobType: "fullTime", workMode: "hybrid", level: "mid", descriptionEn: "Analyse.", descriptionAr: "حلل.", requirementsEn: "SQL", requirementsAr: "", salaryText: "", applyUrl: "mailto:hr@lotus.example", expiresOn: null },
  ];
  const gemini = (async () => new Response(JSON.stringify({ candidates: [{ content: { parts: [{ text: JSON.stringify({ jobs }) }] } }] }))) as typeof fetch;
  const options = { apiUrl: "http://localhost:8787", secret: ingestSecret, geminiKey: "k", model: "m", pdf: new TextEncoder().encode("%PDF-1.7 daily"), fileName: "daily", apiFetch, geminiFetch: gemini, log: () => {} };
  assert.deepEqual(await importPdf(options), { found: 1, created: 1, duplicates: 0, refused: 0 });
  // The same PDF again adds nothing.
  assert.deepEqual(await importPdf(options), { found: 1, created: 0, duplicates: 1, refused: 0 });

  const pending = (await h.call("GET", "/v1/admin/candidates", { token })).json.candidates.filter((item: any) => item.sourceName === "PDF: daily");
  assert.equal(pending.length, 1);
  assert.equal(pending[0].status, "pending");
  const job = pending[0];
  const approved = await h.call("POST", `/v1/admin/candidates/${job.id}/approve`, {
    token,
    body: { job: { titleEn: job.titleEn, titleAr: job.titleAr, companyName: job.companyName, categoryId: job.categoryId, locationId: job.locationId, jobType: job.jobType, workMode: job.workMode, level: job.level, descriptionEn: job.descriptionEn, descriptionAr: job.descriptionAr, requirementsEn: job.requirementsEn, requirementsAr: job.requirementsAr, salaryText: job.salaryText, applyUrl: job.applyUrl, expiresOn: null, sourceUrl: job.sourceUrl, visibility: "public" }, publish: false },
  });
  assert.equal(approved.status, 201, approved.text);
  const created = (await h.call("GET", `/v1/admin/jobs/${approved.json.jobId}`, { token })).json;
  assert.equal((created.job ?? created).status, "draft");
  assert.equal((await h.call("GET", "/v1/public/jobs")).json.total, 0);
});
