import assert from "node:assert/strict";
import { test } from "node:test";

import { parseJobId, toShareMetadata } from "./job-metadata.ts";

const summary = { id: "1", title: { en: "Designer", ar: "مصمم" }, companyName: "Acme", companyLogoUrl: null };

const details = {
  visibility: "public" as const,
  category: { en: "Design", ar: "تصميم" },
  location: null,
  jobType: "fullTime" as const,
  workMode: "remote" as const,
  level: "mid" as const,
  publishedAt: "2026-12-01",
  expiresAt: "2027-01-01",
  applyUrl: "https://example.com",
  salary: "",
  requirements: { en: [] },
};

test("public job preview uses a plain-text, truncated description", () => {
  const job = { ...summary, ...details, description: { en: [{ type: "paragraph" as const, text: "Hello" }, { type: "list" as const, items: ["x".repeat(300)] }] } };
  const result = toShareMetadata(job, "ar", "locked");
  assert.equal(result.title, "مصمم – Acme");
  assert.ok(result.description.startsWith("Hello x"));
  assert.equal(result.description.length, 200);
});

test("locked job preview uses the generic description", () => {
  const result = toShareMetadata({ ...summary, visibility: "locked" }, "en", "Open the app");
  assert.equal(result.description, "Open the app");
});

test("parseJobId accepts only a single UUID", () => {
  const id = "3f2b8c1e-9a4d-4b7e-8c2a-1d5e6f7a8b9c";
  assert.equal(parseJobId(id), id);
  assert.equal(parseJobId("abc"), null);
  assert.equal(parseJobId([id, id]), null);
  assert.equal(parseJobId(undefined), null);
});
