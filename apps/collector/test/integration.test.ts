// Runs the collector against the real API on a throwaway local database.
// Needs `npm ci` in apps/api as well.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { after, before, test } from "node:test";

import { ingestSecret, setup, type Harness } from "../../api/test/harness.ts";
import { collect, type Options } from "../src/collect.ts";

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
