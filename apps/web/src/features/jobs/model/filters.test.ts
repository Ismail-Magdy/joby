import assert from "node:assert/strict";
import { test } from "node:test";

import { applyFilters, emptyFilters, pageSize, parseFilters, toQuery } from "./filters.ts";
import type { StoredJob } from "./job.ts";
import { isListed, textIn, toPublicJob } from "./public-job.ts";

function job(id: string, overrides: Partial<StoredJob> = {}): StoredJob {
  return {
    id,
    title: { en: `Role ${id}` },
    companyName: { en: "Acme" },
    companyLogoUrl: null,
    visibility: "public",
    status: "published",
    categoryId: "software",
    locationId: "cairo",
    jobType: "fullTime",
    workMode: "remote",
    level: "mid",
    publishedAt: "2026-12-01",
    expiresAt: "2027-01-01",
    applyUrl: "https://example.com/apply",
    description: { en: [{ type: "paragraph", text: "secret" }] },
    ...overrides,
  };
}

test("a locked job carries no details", () => {
  const locked = toPublicJob(job("1", { visibility: "locked" }));
  assert.deepEqual(Object.keys(locked).sort(), ["companyLogoUrl", "companyName", "id", "title", "visibility"]);
  assert.ok(!JSON.stringify(locked).includes("secret"));
});

test("only published, unexpired jobs are listed", () => {
  assert.equal(isListed(job("1"), "2026-12-17"), true);
  assert.equal(isListed(job("1", { status: "draft" }), "2026-12-17"), false);
  assert.equal(isListed(job("1", { expiresAt: "2026-12-16" }), "2026-12-17"), false);
});

test("restricted filters hide locked jobs; search still finds them", () => {
  const jobs = [job("1"), job("2", { visibility: "locked" })];
  assert.equal(applyFilters(jobs, { ...emptyFilters, q: "role" }).total, 2);
  assert.deepEqual(applyFilters(jobs, { ...emptyFilters, location: "cairo" }).items.map((j) => j.id), ["1"]);
});

test("closing sort never orders locked jobs by their hidden date", () => {
  const jobs = [job("l", { visibility: "locked", expiresAt: "2026-12-18" }), job("b", { expiresAt: "2027-02-01" }), job("a", { expiresAt: "2026-12-20" })];
  assert.deepEqual(applyFilters(jobs, { ...emptyFilters, sort: "closing" }).items.map((j) => j.id), ["a", "b", "l"]);
});

test("pagination clamps the page", () => {
  const jobs = Array.from({ length: pageSize + 1 }, (_, i) => job(String(i)));
  const result = applyFilters(jobs, { ...emptyFilters, page: 99 });
  assert.equal(result.page, 2);
  assert.equal(result.items.length, 1);
});

test("filters survive a round trip through the query string", () => {
  const filters = { ...emptyFilters, q: "data", mode: "hybrid" as const, sort: "closing" as const, page: 3 };
  const parsed = parseFilters(Object.fromEntries(new URLSearchParams(toQuery(filters))));
  assert.deepEqual(parsed, filters);
  assert.equal(parseFilters({ type: "nonsense", page: "-2" }).type, "");
  assert.equal(toQuery(emptyFilters), "");
});

test("Arabic falls back to English", () => {
  assert.deepEqual(textIn({ en: "Designer" }, "ar"), { value: "Designer", lang: "en" });
  assert.deepEqual(textIn({ en: "Designer", ar: "مصمم" }, "ar"), { value: "مصمم", lang: "ar" });
});
