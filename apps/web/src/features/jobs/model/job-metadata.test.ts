import assert from "node:assert/strict";
import { test } from "node:test";

import { parseJobId, toShareMetadata } from "./job-metadata.ts";

const summary = { id: "1", title: "Designer", companyName: "Acme", companyLogoUrl: null };

test("public job preview uses a plain-text, truncated description", () => {
  const result = toShareMetadata(
    { ...summary, visibility: "public", description: `<p>Hello</p> ${"x".repeat(300)}` },
    "locked",
  );
  assert.equal(result.title, "Designer – Acme");
  assert.ok(result.description.startsWith("Hello x"));
  assert.equal(result.description.length, 200);
});

test("locked job preview uses the generic description", () => {
  const result = toShareMetadata({ ...summary, visibility: "locked" }, "Open the app");
  assert.equal(result.description, "Open the app");
});

test("parseJobId accepts only a single UUID", () => {
  const id = "3f2b8c1e-9a4d-4b7e-8c2a-1d5e6f7a8b9c";
  assert.equal(parseJobId(id), id);
  assert.equal(parseJobId("abc"), null);
  assert.equal(parseJobId([id, id]), null);
  assert.equal(parseJobId(undefined), null);
});
