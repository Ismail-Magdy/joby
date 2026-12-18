import assert from "node:assert/strict";
import { test } from "node:test";

import { emptyFilters, parseFilters, toQuery, usesRestrictedFilter } from "./filters.ts";
import type { Reference } from "./job.ts";
import { fromApi, logoPath, textIn, type ApiJob } from "./public-job.ts";

const reference: Reference = {
  categories: [{ id: "software", name: { en: "Software", ar: "برمجيات" } }],
  locations: [{ id: "cairo", name: { en: "Cairo", ar: "القاهرة" } }],
};

const job: ApiJob = {
  id: "1", titleEn: "Role", titleAr: "", companyName: "Acme", logoKey: "0".repeat(32), visibility: "public",
  categoryId: "software", locationId: null, jobType: "fullTime", workMode: "remote", level: "mid",
  publishedAt: "2026-12-01", expiresOn: "2027-01-01", descriptionEn: "## A\n- b", descriptionAr: "", requirementsEn: "", requirementsAr: "",
  salaryText: "secret-salary", applyUrl: "javascript:alert(1)",
};

test("an API job is mapped with names, safe links and parsed text", () => {
  const mapped = fromApi(job, reference);
  assert.equal(mapped.visibility, "public");
  if (mapped.visibility !== "public") return;
  assert.deepEqual(mapped.category, { en: "Software", ar: "برمجيات" });
  assert.equal(mapped.location, null);
  assert.equal(mapped.applyUrl, null);
  assert.equal(mapped.companyLogoUrl, `/logos/${"0".repeat(32)}`);
  assert.equal(mapped.description.ar, undefined);
  assert.deepEqual(mapped.requirements.en, []);
});

test("a job not explicitly public keeps its summary only, even if details arrive", () => {
  const leaked = { ...job, visibility: "locked" } as unknown as ApiJob;
  const mapped = fromApi(leaked, reference);
  assert.deepEqual(Object.keys(mapped).sort(), ["companyLogoUrl", "companyName", "id", "title", "visibility"]);
  assert.ok(!JSON.stringify(mapped).includes("secret"));
});

test("logo keys cannot point elsewhere", () => {
  for (const key of ["../x", "https://evil.example/a.png", "abc", "", null]) assert.equal(logoPath(key), null);
});

test("filters survive a round trip through the query string", () => {
  const filters = { ...emptyFilters, q: "data", category: "data-ai", mode: "hybrid" as const, sort: "closing" as const, page: 3 };
  assert.deepEqual(parseFilters(Object.fromEntries(new URLSearchParams(toQuery(filters)))), filters);
  assert.equal(parseFilters({ type: "nonsense", page: "-2" }).type, "");
  assert.equal(parseFilters({ category: "a b<" }).category, "");
  assert.equal(toQuery(emptyFilters), "");
  assert.equal(usesRestrictedFilter(filters), true);
});

test("Arabic falls back to English", () => {
  assert.deepEqual(textIn({ en: "Designer" }, "ar"), { value: "Designer", lang: "en" });
  assert.deepEqual(textIn({ en: "Designer", ar: "مصمم" }, "ar"), { value: "مصمم", lang: "ar" });
});

test("a job without a closing date maps to null, a dated one keeps its date", () => {
  const open = fromApi({ ...job, expiresOn: null } as ApiJob, reference);
  const dated = fromApi(job, reference);
  assert.equal(open.visibility === "public" && open.expiresAt, null);
  assert.equal(dated.visibility === "public" && dated.expiresAt, "2027-01-01");
});
