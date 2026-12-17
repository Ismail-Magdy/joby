import assert from "node:assert/strict";
import { after, before, test } from "node:test";

import { cleanUp } from "../src/app.ts";
import { completeJob, inDays, ingestSecret, setup, type Harness } from "./harness.ts";

let h: Harness;
let token: string;
before(async () => {
  h = await setup();
  await h.addAdmin("owner@joby.test");
  token = await h.signIn();
});
after(() => h.dispose());

const suggestion = (n: number, overrides: object = {}) => ({
  titleEn: `Engineer ${n}`, companyName: "Board Co", sourceUrl: `https://boards.example.com/jobs/${n}`, sourceName: "Board",
  descriptionEn: "Build things", applyUrl: `https://boards.example.com/jobs/${n}/apply`, categoryId: "software", needsTranslation: true,
  expiresOn: inDays(20), ...overrides,
});
const ingest = (candidates: unknown[], secret = ingestSecret) => h.call("POST", "/v1/ingest/candidates", { token: secret, body: { candidates } });
const candidates = async () => (await h.call("GET", "/v1/admin/candidates", { token })).json.candidates;

test("the collector needs its own secret, and an administrator token is not it", async () => {
  assert.equal((await ingest([suggestion(1)], "wrong")).status, 401);
  assert.equal((await ingest([suggestion(1)], token)).status, 401);
  assert.equal((await h.call("POST", "/v1/ingest/candidates", { token: "x", env: { INGEST_SECRET: "x" }, body: { candidates: [suggestion(1)] } })).status, 401, "a short secret is refused");
});

test("the collector's secret opens nothing else", async () => {
  assert.equal((await h.call("GET", "/v1/admin/jobs", { token: ingestSecret })).status, 401);
  assert.equal((await h.call("POST", "/v1/admin/jobs", { token: ingestSecret, body: { job: completeJob(), publish: true } })).status, 401);
});

test("suggestions are validated, de-duplicated and never published", async () => {
  const result = await ingest([
    suggestion(1),
    suggestion(2),
    suggestion(1),
    suggestion(9, { titleEn: "engineer  2!", sourceUrl: "https://other.example.com/x" }),
    suggestion(3, { applyUrl: "javascript:alert(1)" }),
    suggestion(4, { status: "published" }),
    suggestion(5, { expiresOn: inDays(-1) }),
  ]);
  assert.equal(result.status, 200, result.text);
  assert.equal(result.json.created, 2);
  assert.equal(result.json.duplicates, 2);
  assert.deepEqual(result.json.rejected.map((r: any) => r.index), [4, 5, 6]);
  assert.equal((await candidates()).length, 2);
  assert.equal((await h.call("GET", "/v1/public/jobs")).json.total, 0);
});

test("translation can be added while a suggestion waits", async () => {
  const waiting = (await h.call("GET", "/v1/ingest/untranslated", { token: ingestSecret })).json.candidates;
  assert.equal(waiting.length, 2);
  const id = waiting[0].id;
  const send = () => h.call("POST", `/v1/ingest/candidates/${id}/translation`, { token: ingestSecret, body: { titleAr: "مهندس", descriptionAr: "بناء", requirementsAr: "" } });
  assert.equal((await send()).status, 204);
  assert.equal((await send()).status, 404, "only once");
});

test("reject, reopen, approve and delete", async () => {
  const [first, second] = await candidates();
  const post = (path: string, body?: object) => h.call("POST", `/v1/admin/candidates/${path}`, { token, body: body ?? {} });
  assert.equal((await post(`${first.id}/reject`, { reason: "Not relevant" })).status, 204);
  assert.equal((await post(`${first.id}/approve`, { job: completeJob() })).status, 409);
  assert.equal((await post(`${first.id}/reopen`)).status, 204);

  const incomplete = await post(`${first.id}/approve`, { job: completeJob({ applyUrl: "" }), publish: true });
  assert.equal(incomplete.status, 422);
  const approved = await post(`${first.id}/approve`, { job: completeJob({ titleEn: first.titleEn, sourceUrl: first.sourceUrl }), publish: true });
  assert.equal(approved.status, 201, approved.text);
  const job = (await h.call("GET", `/v1/admin/jobs/${approved.json.jobId}`, { token })).json.job;
  assert.equal(job.source, "automation");
  assert.equal(job.status, "published");
  assert.equal((await post(`${first.id}/approve`, { job: completeJob() })).status, 409);

  assert.equal((await post(`${second.id}/reject`, { reason: "Duplicate" })).status, 204);
  assert.equal((await h.call("DELETE", `/v1/admin/candidates/${second.id}`, { token })).status, 204);
  assert.equal((await candidates()).length, 0);
  // Neither an approved nor a deleted suggestion comes back.
  const again = await ingest([suggestion(1), suggestion(2)]);
  assert.equal(again.json.created, 0);
  assert.equal(again.json.duplicates, 2);
});

test("sources must be public https addresses with recorded terms", async () => {
  const source = { name: "Board", kind: "greenhouse", url: "https://boards-api.greenhouse.io/v1/boards/acme/jobs", companyName: "Acme", termsNote: "Public board API", active: true };
  const post = (overrides: object) => h.call("POST", "/v1/admin/sources", { token, body: { ...source, ...overrides } });
  for (const url of ["http://boards-api.greenhouse.io/x", "https://127.0.0.1/x", "https://localhost/x", "https://router.local/x", "https://evil.example.com/x"]) {
    assert.equal((await post({ url })).status, 422, url);
  }
  assert.equal((await post({ termsNote: "" })).status, 422);
  const added = await post({});
  assert.equal(added.status, 201, added.text);
  const listed = (await h.call("GET", "/v1/ingest/sources", { token: ingestSecret })).json;
  assert.equal(listed.sources.length, 1);
  assert.ok(listed.categories.length >= 17);
  assert.equal((await h.call("POST", `/v1/ingest/sources/${added.json.id}/result`, { token: ingestSecret, body: { result: "2 new" } })).status, 204);
});

test("housekeeping removes only what has expired", async () => {
  await h.env.DB.prepare("INSERT INTO rate_limits (key, window_start, count) VALUES ('old', 1, 1)").run();
  await cleanUp(h.env.DB);
  assert.equal((await h.env.DB.prepare("SELECT COUNT(*) AS n FROM rate_limits WHERE key = 'old'").first<{ n: number }>())?.n, 0);
  assert.equal((await h.call("GET", "/v1/auth/me", { token })).status, 200);
});
