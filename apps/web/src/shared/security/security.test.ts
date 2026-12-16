import assert from "node:assert/strict";
import { test } from "node:test";

import { parseEvent } from "../../features/analytics/events.ts";
import { boldRuns, parseDescription } from "../../features/jobs/model/rich-text.ts";
import { contentSecurityPolicy } from "./csp.ts";
import { isSecretKey } from "./keys.ts";
import { createRateLimiter } from "./rate-limit.ts";
import { safeApplyUrl, safeImageUrl } from "./urls.ts";

const id = "00000000-0000-4000-8000-000000001001";

test("only https and mailto apply links are opened", () => {
  assert.equal(safeApplyUrl("https://example.com/a?b=1"), "https://example.com/a?b=1");
  assert.equal(safeApplyUrl("mailto:hr@example.com"), "mailto:hr@example.com");
  for (const bad of ["javascript:alert(1)", " JavaScript:alert(1)", "data:text/html,x", "http://example.com", "//example.com", "/jobs", "https://a.com@evil.com", "", null]) {
    assert.equal(safeApplyUrl(bad), null, String(bad));
  }
});

test("logos must be https", () => {
  assert.equal(safeImageUrl("https://cdn.example.com/a.png"), "https://cdn.example.com/a.png");
  assert.equal(safeImageUrl("data:image/svg+xml,<svg/>"), null);
});

test("events accept only the two known fields", () => {
  assert.deepEqual(parseEvent(JSON.stringify({ event: "apply_now_click", jobId: id })), { event: "apply_now_click", jobId: id });
  for (const bad of ["", "null", "[]", "{", JSON.stringify({ event: "job_impression", jobId: id }), JSON.stringify({ event: "apply_now_click", jobId: "1" }), JSON.stringify({ event: "apply_now_click", jobId: id, userId: "x" })]) {
    assert.equal(parseEvent(bad), null, bad);
  }
});

test("the limiter blocks after the limit and recovers", () => {
  const check = createRateLimiter({ limit: 2, windowMs: 1000, maxKeys: 2 });
  assert.equal(check("a", 0).allowed, true);
  assert.equal(check("a", 1).allowed, true);
  assert.deepEqual(check("a", 2), { allowed: false, retryAfterSeconds: 1 });
  assert.equal(check("a", 1001).allowed, true);
});

test("a service role key is recognised", () => {
  const token = (role: string) => `x.${btoa(JSON.stringify({ role }))}.y`;
  assert.equal(isSecretKey(token("service_role")), true);
  assert.equal(isSecretKey("sb_secret_abc"), true);
  assert.equal(isSecretKey(token("anon")), false);
  assert.equal(isSecretKey("sb_publishable_abc"), false);
});

test("the policy requires the nonce and allows no eval in production", () => {
  const policy = contentSecurityPolicy({ nonce: "abc", development: false, https: true });
  assert.match(policy, /script-src 'self' 'nonce-abc' 'strict-dynamic';/);
  assert.doesNotMatch(policy, /unsafe-eval/);
  assert.match(policy, /upgrade-insecure-requests/);
});

test("descriptions are parsed into data, never HTML", () => {
  assert.deepEqual(parseDescription("## Title\n\n- one\n- two\n<script>x</script>"), [
    { type: "heading", text: "Title" },
    { type: "list", items: ["one", "two"] },
    { type: "paragraph", text: "<script>x</script>" },
  ]);
  assert.deepEqual(boldRuns("a **b** c"), [
    { text: "a ", bold: false },
    { text: "b", bold: true },
    { text: " c", bold: false },
  ]);
});
