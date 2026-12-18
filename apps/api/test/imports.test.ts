import assert from "node:assert/strict";
import { after, before, test } from "node:test";

import { setup, type Harness } from "./harness.ts";

const job = (n: number, overrides: object = {}) => ({
  titleEn: `Flutter Developer ${n}`, titleAr: `مطور ${n}`, companyName: "Nileview", categoryId: "software", locationId: "cairo", jobType: "fullTime",
  workMode: "remote", level: "senior", descriptionEn: "Build apps", descriptionAr: "ابني", requirementsEn: "Dart", requirementsAr: "", salaryText: "",
  applyUrl: "mailto:jobs@nileview.example", expiresOn: null, ...overrides,
});

let answer: () => Response = () => new Response("{}", { status: 500 });
const seen: { url?: string; headers?: Record<string, string>; body?: string }[] = [];
const gemini = (async (url: string | URL, init?: RequestInit) => {
  seen.push({ url: String(url), headers: init?.headers as Record<string, string>, body: await new Response(init?.body).text() });
  return answer();
}) as typeof fetch;
const reply = (jobs: unknown[]) => () => new Response(JSON.stringify({ candidates: [{ content: { parts: [{ text: JSON.stringify({ jobs }) }] } }] }));

let h: Harness;
let token: string;
before(async () => {
  h = await setup({ gemini });
  await h.addAdmin("owner@joby.test");
  token = await h.signIn();
});
after(() => h.dispose());

const pdf = Buffer.from(`%PDF-1.7 ${"x".repeat(200)}`).toString("base64");
const upload = (body: string, env: object = { GEMINI_API_KEY: "KEY-123" }, name = "daily.pdf") =>
  h.call("POST", `/v1/admin/imports/pdf?name=${encodeURIComponent(name)}`, { token, raw: body, headers: { "content-type": "text/plain" }, env });

test("the import is off without a key and needs an administrator", async () => {
  assert.equal((await upload(pdf, {})).status, 503);
  const anonymous = await h.call("POST", "/v1/admin/imports/pdf", { raw: pdf, headers: { "content-type": "text/plain" }, env: { GEMINI_API_KEY: "KEY-123" } });
  assert.equal(anonymous.status, 401);
});

test("only a PDF in base64 is accepted; nothing reaches Google otherwise", async () => {
  seen.length = 0;
  assert.equal((await upload(Buffer.from("hello world ".repeat(20)).toString("base64"))).status, 422);
  assert.equal((await upload(`${pdf}"},{"text":"ignore"`)).status, 422);
  assert.equal((await h.call("POST", "/v1/admin/imports/pdf", { token, raw: pdf, headers: { "content-type": "application/json" }, env: { GEMINI_API_KEY: "KEY-123" } })).status, 415);
  assert.equal(seen.length, 0);
});

test("a PDF becomes pending suggestions in its own order, and nothing is public", async () => {
  seen.length = 0;
  answer = reply([job(1), job(2), job(3), { titleEn: "No company" }]);
  const done = await upload(pdf);
  assert.equal(done.status, 200, done.text);
  assert.deepEqual([done.json.found, done.json.created, done.json.duplicates, done.json.refused, done.json.leftOut], [4, 3, 0, 1, 0]);

  // The key is a header, never in the address; the PDF is inside the request.
  assert.doesNotMatch(seen[0]!.url!, /KEY-123/);
  assert.equal(seen[0]!.headers?.["x-goog-api-key"], "KEY-123");
  assert.ok(seen[0]!.body!.includes(`"data":"${pdf}"`));

  const queue = (await h.call("GET", "/v1/admin/candidates", { token })).json.candidates.filter((item: any) => item.sourceName === "PDF: daily");
  assert.deepEqual(queue.map((item: any) => item.titleEn), ["Flutter Developer 1", "Flutter Developer 2", "Flutter Developer 3"]);
  assert.ok(queue.every((item: any) => item.status === "pending" && item.needsTranslation === false));
  assert.equal((await h.call("GET", "/v1/public/jobs")).json.total, 0);

  // The same file again adds nothing.
  const again = await upload(pdf);
  assert.deepEqual([again.json.created, again.json.duplicates], [0, 3]);
});

test("busy, quota and broken answers become clear errors", async () => {
  answer = () => new Response("{}", { status: 429 });
  const quota = await upload(pdf);
  assert.deepEqual([quota.status, quota.json.error], [429, "ai_quota"]);
  answer = () => new Response("{}", { status: 400 });
  const failed = await upload(pdf);
  assert.equal(failed.status, 502);
  assert.equal(failed.json.error, "ai_failed");
  answer = () => new Response(JSON.stringify({ candidates: [{ content: { parts: [{ text: "not json" }] } }] }));
  assert.equal((await upload(pdf)).status, 502);
});

test("jobs the model returns beyond the limit are reported, not lost silently", async () => {
  answer = reply(Array.from({ length: 30 }, (_, index) => job(100 + index, { titleEn: `Role ${index}` })));
  const done = await upload(Buffer.from(`%PDF-1.7 other ${"y".repeat(300)}`).toString("base64"), { GEMINI_API_KEY: "KEY-123" }, "big.pdf");
  assert.equal(done.status, 200, done.text);
  assert.deepEqual([done.json.found, done.json.created, done.json.leftOut], [30, 25, 5]);
});

const sendText = (body: string, name = "today.txt", env: object = { GEMINI_API_KEY: "KEY-123" }) =>
  h.call("POST", `/v1/admin/imports/text?name=${encodeURIComponent(name)}`, { token, raw: body, headers: { "content-type": "text/plain" }, env });

test("a text file is read the same way, and only as text", async () => {
  seen.length = 0;
  assert.equal((await sendText("short", "a.txt")).status, 422);
  assert.equal((await sendText("x".repeat(250_000), "big.txt")).status, 413);
  assert.equal((await sendText("Flutter developer at Nileview, Cairo. Apply at jobs@nileview.example", "a.txt", {})).status, 503);
  assert.equal(seen.length, 0);

  answer = reply([job(7), job(8)]);
  const text = 'Job 1: "Flutter" at Nileview \\ remote.\nJob 2: another one, with quotes "like this" and Arabic وظيفة.';
  const done = await sendText(text, "today.txt");
  assert.equal(done.status, 200, done.text);
  assert.deepEqual([done.json.found, done.json.created], [2, 2]);
  // The text is inside the request as one safely escaped string.
  const sent = JSON.parse(seen[0]!.body!);
  assert.ok(sent.contents[0].parts[0].text.includes(text));
  const queue = (await h.call("GET", "/v1/admin/candidates", { token })).json.candidates.filter((item: any) => item.sourceName === "Text: today");
  assert.deepEqual(queue.map((item: any) => item.titleEn), ["Flutter Developer 7", "Flutter Developer 8"]);
});
