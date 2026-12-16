import assert from "node:assert/strict";
import { test } from "node:test";

import { localizedPath, splitLocale } from "./routing.ts";

test("splitLocale separates a locale prefix", () => {
  assert.deepEqual(splitLocale("/ar/jobs"), { locale: "ar", path: "/jobs" });
  assert.deepEqual(splitLocale("/ar"), { locale: "ar", path: "/" });
  assert.deepEqual(splitLocale("/jobs"), { locale: null, path: "/jobs" });
  assert.deepEqual(splitLocale("/"), { locale: null, path: "/" });
});

test("localizedPath prefixes only the non-default locale", () => {
  assert.equal(localizedPath("/jobs", "en"), "/jobs");
  assert.equal(localizedPath("/jobs", "ar"), "/ar/jobs");
  assert.equal(localizedPath("/", "ar"), "/ar");
});
