import assert from "node:assert/strict";
import { after, before, test } from "node:test";

import { completeJob, inDays, setup, webSecret, type Harness } from "./harness.ts";

let h: Harness;
let token: string;
before(async () => {
  h = await setup();
  await h.addAdmin("owner@joby.test");
  token = await h.signIn();
});
after(() => h.dispose());

const create = async (overrides: Record<string, unknown> = {}, publish = true) => {
  const response = await h.call("POST", "/v1/admin/jobs", { token, body: { job: completeJob(overrides), publish } });
  assert.equal(response.status, 201, response.text);
  return response.json.job;
};
const act = (id: string, action: string, extra: object = {}) => h.call("POST", `/v1/admin/jobs/${id}/actions`, { token, body: { action, ...extra } });
const search = async (query = "") => (await h.call("GET", `/v1/public/jobs${query}`)).json;
const titles = async (query = "") => (await search(query)).items.map((job: any) => job.titleEn);

test("a draft needs only a title and is invisible to visitors", async () => {
  const draft = await create({ titleEn: "Only a title", companyName: "", categoryId: null, descriptionEn: "", applyUrl: "", expiresOn: null }, false);
  assert.equal(draft.status, "draft");
  assert.equal((await h.call("GET", `/v1/public/jobs/${draft.id}`)).status, 404);
  const published = await act(draft.id, "publish");
  assert.equal(published.status, 422);
  assert.deepEqual(published.json.fields.sort(), ["applyUrl", "category", "company", "description"]);
  assert.equal((await h.call("DELETE", `/v1/admin/jobs/${draft.id}`, { token })).status, 204);
});

test("the database itself refuses an incomplete published job", async () => {
  const draft = await create({ titleEn: "Raw", descriptionEn: "" }, false);
  await assert.rejects(h.env.DB.prepare("UPDATE jobs SET status = 'published', published_at = 'x' WHERE id = ?").bind(draft.id).run(), /incomplete_job/);
  const live = await create({ titleEn: "Live raw" });
  await assert.rejects(h.env.DB.prepare("UPDATE job_details SET apply_url = '' WHERE job_id = ?").bind(live.id).run(), /incomplete_job/);
  await assert.rejects(h.env.DB.prepare("UPDATE job_details SET apply_url = 'javascript:alert(1)' WHERE job_id = ?").bind(live.id).run(), /CHECK/);
  await assert.rejects(h.env.DB.prepare("DELETE FROM jobs WHERE id = ?").bind(live.id).run(), /not_draft/);
});

test("input is validated", async () => {
  const attempt = async (overrides: Record<string, unknown>) => (await h.call("POST", "/v1/admin/jobs", { token, body: { job: completeJob(overrides) } })).status;
  for (const applyUrl of ["javascript:alert(1)", "http://example.com", "https://a.com@evil.com", "//evil.com"]) {
    assert.equal(await attempt({ applyUrl }), 422, applyUrl);
  }
  assert.equal(await attempt({ titleEn: "x".repeat(151) }), 422);
  assert.equal(await attempt({ expiresOn: "2026-02-30" }), 422);
  assert.equal(await attempt({ jobType: "gig" }), 422);
  assert.equal(await attempt({ status: "published" }), 422, "unknown fields are refused");
  assert.equal(await attempt({ categoryId: "no-such-category" }), 422);
  assert.equal((await h.call("POST", "/v1/admin/jobs", { token, raw: "x".repeat(300_000), headers: { "content-type": "application/json" } })).status, 413);
});

test("a locked job reveals only its card fields, however it is asked", async () => {
  const locked = await create({
    titleEn: "Locked Analyst", visibility: "locked", salaryText: "SECRET-SALARY", descriptionEn: "SECRET-DESCRIPTION",
    requirementsEn: "SECRET-REQUIREMENTS", applyUrl: "https://secret.example.com/apply", categoryId: "data-ai", locationId: "giza",
  });
  const allowed = ["companyName", "id", "logoKey", "titleAr", "titleEn", "visibility"];
  const one = await h.call("GET", `/v1/public/jobs/${locked.id}`);
  assert.deepEqual(Object.keys(one.json.job).sort(), allowed);
  const all = await h.call("GET", "/v1/public/jobs?q=Locked");
  assert.deepEqual(Object.keys(all.json.items[0]).sort(), allowed);
  assert.doesNotMatch(one.text + all.text, /SECRET|secret\.example|data-ai|giza/);
  // Restricted filters must not betray a hidden value.
  for (const query of ["?category=data-ai", "?location=giza", "?type=fullTime", "?mode=hybrid", "?level=mid"]) {
    assert.ok(!(await titles(query)).includes("Locked Analyst"), query);
  }
  // Searching hidden text finds nothing.
  assert.deepEqual(await titles("?q=SECRET-DESCRIPTION"), []);
  // Being the web server grants no extra data.
  const asWeb = await h.call("GET", `/v1/public/jobs/${locked.id}`, { headers: { "x-web-secret": webSecret } });
  assert.deepEqual(Object.keys(asWeb.json.job).sort(), allowed);

  await act(locked.id, "unlock");
  assert.equal((await h.call("GET", `/v1/public/jobs/${locked.id}`)).json.job.salaryText, "SECRET-SALARY");
  await act(locked.id, "lock");
  assert.equal((await h.call("GET", `/v1/public/jobs/${locked.id}`)).json.job.salaryText, undefined);
});

test("search, filters, sorting and pagination", async () => {
  for (let i = 0; i < 10; i++) await create({ titleEn: `Paged ${String(i).padStart(2, "0")}`, companyName: "Paging Co", categoryId: "design", expiresOn: inDays(40 - i) });
  const first = await search("?category=design");
  assert.equal(first.total, 10);
  assert.equal(first.pageCount, 2);
  assert.equal(first.items.length, 8);
  assert.equal((await search("?category=design&page=2")).items.length, 2);
  assert.equal((await search("?category=design&page=99")).page, 2);
  assert.equal((await titles("?category=design&sort=closing"))[0], "Paged 09");
  assert.equal((await search("?q=paging%20co")).total, 10);
  assert.equal((await search("?q=%25")).total, 0, "wildcards are literal");
  assert.equal((await search("?q=_")).total, 0);
  assert.equal((await search("?q=%27%20OR%201%3D1--")).total, 0);
  assert.equal((await search("?category=%27%3BDROP%20TABLE%20jobs%3B--")).total, 0);
  assert.equal((await search("?q=" + encodeURIComponent("فلاتر"))).total > 0, true);
});

test("the lifecycle: close, republish, unpublish, archive, restore, duplicate", async () => {
  const job = await create({ titleEn: "Lifecycle" });
  assert.equal((await act(job.id, "close")).json.job.status, "expired");
  assert.equal((await h.call("GET", `/v1/public/jobs/${job.id}`)).status, 404);
  assert.equal((await act(job.id, "publish")).status, 422, "needs a new closing date");
  assert.equal((await act(job.id, "publish", { expiresOn: inDays(10) })).json.job.status, "published");
  assert.equal((await act(job.id, "unpublish")).json.job.status, "draft");
  assert.equal((await act(job.id, "archive")).json.job.status, "archived");
  assert.equal((await act(job.id, "publish", { expiresOn: inDays(10) })).status, 409);
  assert.equal((await h.call("PUT", `/v1/admin/jobs/${job.id}`, { token, body: { job: completeJob() } })).status, 409);
  assert.equal((await act(job.id, "restore")).json.job.status, "draft");
  const copy = await act(job.id, "duplicate");
  assert.equal(copy.status, 201);
  assert.equal(copy.json.job.titleEn, "Lifecycle (copy)");
  assert.equal(copy.json.job.status, "draft");
});

test("editing a live job keeps it complete", async () => {
  const job = await create({ titleEn: "Editable" });
  const put = (overrides: object) => h.call("PUT", `/v1/admin/jobs/${job.id}`, { token, body: { job: completeJob({ titleEn: "Edited", ...overrides }) } });
  assert.equal((await put({ descriptionEn: "" })).status, 422);
  const edited = await put({ salaryText: "20,000 EGP" });
  assert.equal(edited.json.job.titleEn, "Edited");
  assert.equal(edited.json.job.status, "published");
});

test("logos are checked by content and served publicly", async () => {
  const upload = (bytes: number[] | Uint8Array, type = "image/png") =>
    h.call("POST", "/v1/admin/logos", { token, raw: new Uint8Array(bytes), headers: { "content-type": type } });
  assert.equal((await upload(new TextEncoder().encode('<svg onload="x()"/>'), "image/svg+xml")).status, 415);
  assert.equal((await upload([1, 2, 3])).status, 415);
  const huge = new Uint8Array(1024 * 1024 + 1);
  huge.set([0xff, 0xd8, 0xff]);
  assert.equal((await upload(huge)).status, 413);

  const png = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0];
  const { key } = (await upload(png, "text/html")).json;
  const served = await h.call("GET", `/v1/public/logos/${key}`);
  assert.equal(served.headers.get("content-type"), "image/png");
  assert.equal(served.headers.get("x-content-type-options"), "nosniff");
  assert.equal((await h.call("GET", "/v1/public/logos/../secret")).status, 404);

  const job = await create({ titleEn: "With logo", companyName: "Logo Co", companyLogoKey: key });
  assert.equal((await h.call("GET", `/v1/public/jobs/${job.id}`)).json.job.logoKey, key);
  assert.equal((await h.call("POST", "/v1/admin/jobs", { token, body: { job: completeJob({ companyLogoKey: "0".repeat(32) }) } })).status, 422);
  // Saving the same company without naming a logo keeps it.
  const again = await create({ titleEn: "Second role", companyName: "logo co" });
  assert.equal(again.companyLogoKey, key);
});

test("a category in use is only deleted by moving its jobs", async () => {
  const added = await h.call("POST", "/v1/admin/categories", { token, body: { nameEn: "Hospitality", nameAr: "الضيافة" } });
  assert.equal(added.status, 201);
  assert.equal((await h.call("POST", "/v1/admin/categories", { token, body: { nameEn: "hospitality", nameAr: "أخرى" } })).status, 409);
  const id = added.json.id;
  const job = await create({ titleEn: "Chef", categoryId: id });
  const refused = await h.call("DELETE", `/v1/admin/categories/${id}`, { token });
  assert.equal(refused.json.error, "category_in_use");
  await assert.rejects(h.env.DB.prepare("DELETE FROM categories WHERE id = ?").bind(id).run());
  assert.equal((await h.call("PUT", `/v1/admin/categories/${id}`, { token, body: { nameEn: "Hospitality", nameAr: "الضيافة", active: false } })).status, 204);
  const reference = (await h.call("GET", "/v1/public/reference")).json;
  assert.ok(!reference.categories.some((c: any) => c.id === id), "inactive categories are not offered");
  assert.equal((await h.call("DELETE", `/v1/admin/categories/${id}?reassignTo=operations`, { token })).status, 204);
  assert.equal((await h.call("GET", `/v1/admin/jobs/${job.id}`, { token })).json.job.categoryId, "operations");
});

test("events are counted per day and reported", async () => {
  const job = await create({ titleEn: "Measured" });
  const send = (event: string, jobId = job.id, headers = {}) => h.call("POST", "/v1/public/events", { body: { event, jobId }, headers });
  for (const event of ["job_card_click", "job_details_view", "job_details_view", "apply_now_click"]) assert.equal((await send(event)).status, 204);
  assert.equal((await send("job_impression")).status, 422);
  assert.equal((await send("apply_now_click", "00000000-0000-4000-8000-000000000000")).status, 422, "unknown job");

  const report = (await h.call("GET", "/v1/admin/analytics", { token })).json;
  assert.equal(report.daily.find((d: any) => d.event === "job_details_view").count, 2);
  assert.equal(report.top[0].id, job.id);
  assert.equal(report.jobs.published > 0, true);
  assert.equal((await h.call("GET", `/v1/admin/jobs/${job.id}`, { token })).json.job.views, 2);
  assert.equal((await h.call("GET", "/v1/admin/analytics?from=2020-01-01&to=2026-01-01", { token })).status, 422);

  const same = { "cf-connecting-ip": "198.51.100.1" };
  let limited = 0;
  for (let i = 0; i < 65; i++) if ((await send("job_card_click", job.id, same)).status === 429) limited++;
  assert.ok(limited >= 1);
  // A forwarded address counts only with the website's secret.
  assert.equal((await send("job_card_click", job.id, { ...same, "x-client-ip": "1.1.1.1", "x-web-secret": "wrong" })).status, 429);
  assert.equal((await send("job_card_click", job.id, { ...same, "x-client-ip": "1.1.1.1", "x-web-secret": webSecret })).status, 204);
});

test("every change is in an append-only activity log", async () => {
  const { entries } = (await h.call("GET", "/v1/admin/audit?limit=200", { token })).json;
  const actions = new Set(entries.map((e: any) => e.action));
  for (const action of ["jobCreated", "jobPublished", "jobUpdated", "jobClosed", "jobArchived", "jobRestored", "jobDeleted", "jobLocked", "jobUnlocked", "jobUnpublished", "categorySaved", "categoryDeleted"]) {
    assert.ok(actions.has(action), action);
  }
  assert.equal(entries[0].actor, "Owner");
  await assert.rejects(h.env.DB.prepare("DELETE FROM audit_log").run(), /append_only/);
  await assert.rejects(h.env.DB.prepare("UPDATE audit_log SET actor_name = 'x'").run(), /append_only/);
});

test("a closing date is optional: such a job stays listed until it is closed", async () => {
  const job = await create({ titleEn: "No closing date", expiresOn: null });
  assert.equal(job.status, "published");
  assert.equal(job.expiresOn, null);
  assert.ok((await titles()).includes("No closing date"));
  assert.equal((await h.call("GET", `/v1/public/jobs/${job.id}`)).json.job.expiresOn, null);
  const first = await search("?sort=closing");
  const all: string[] = [];
  for (let page = 1; page <= first.pageCount; page++) all.push(...(await titles(`?sort=closing&page=${page}`)));
  const at = all.indexOf("No closing date");
  for (const dated of all.filter((title) => title.startsWith("Paged"))) {
    assert.ok(all.indexOf(dated) < at, "jobs without a date come after dated ones");
  }
  assert.equal((await act(job.id, "close")).json.job.status, "expired");
  assert.ok(!(await titles()).includes("No closing date"));
});
