import assert from "node:assert/strict";
import { test } from "node:test";

import { parseFeedback } from "./model.ts";

const valid = { kind: "suggestion", message: "Please add a salary filter.", name: " Sara ", contact: "", locale: "ar" };

test("feedback is validated and trimmed", () => {
  assert.deepEqual(parseFeedback(JSON.stringify(valid)), { kind: "suggestion", message: "Please add a salary filter.", name: "Sara", contact: "", locale: "ar", website: "" });
  assert.equal(parseFeedback("not json"), null);
  assert.equal(parseFeedback(JSON.stringify([valid])), null);
  assert.equal(parseFeedback(JSON.stringify({ ...valid, message: "short" })), null);
  assert.equal(parseFeedback(JSON.stringify({ ...valid, message: "x".repeat(2001) })), null);
  assert.equal(parseFeedback(JSON.stringify({ ...valid, kind: "spam" })), null);
  assert.equal(parseFeedback(JSON.stringify({ ...valid, locale: "fr" })), null);
  assert.equal(parseFeedback(JSON.stringify({ ...valid, extra: 1 })), null);
  assert.equal(parseFeedback(JSON.stringify({ ...valid, name: 5 })), null);
});
