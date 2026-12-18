import assert from "node:assert/strict";
import { after, before, test } from "node:test";

import { setup, webSecret, type Harness } from "./harness.ts";

let h: Harness;
let token: string;
before(async () => {
  h = await setup();
  await h.addAdmin("owner@joby.test");
  token = await h.signIn();
});
after(() => h.dispose());

const send = (body: unknown, ip: string) =>
  h.call("POST", "/v1/public/feedback", { body, headers: { "x-web-secret": webSecret, "x-client-ip": ip } });

const valid = { kind: "suggestion", message: "Please add a filter for salary ranges.", name: "Sara", contact: "sara@example.com", locale: "en" };

test("a visitor can send feedback; it is validated and limited", async () => {
  assert.equal((await send(valid, "10.0.0.1")).status, 204);
  assert.equal((await send({ ...valid, message: "short" }, "10.0.1.1")).status, 422);
  assert.equal((await send({ ...valid, kind: "spam" }, "10.0.1.2")).status, 422);
  assert.equal((await send({ ...valid, extra: "x" }, "10.0.1.3")).status, 422);
  assert.equal((await send({ ...valid, message: "x".repeat(2001) }, "10.0.1.4")).status, 422);

  // Three a time from one address.
  assert.equal((await send(valid, "10.0.0.3")).status, 204);
  assert.equal((await send(valid, "10.0.0.3")).status, 204);
  assert.equal((await send(valid, "10.0.0.3")).status, 204);
  assert.equal((await send(valid, "10.0.0.3")).status, 429);
});

test("only administrators read and handle feedback, and every change is logged", async () => {
  assert.equal((await h.call("GET", "/v1/admin/feedback")).status, 401);

  const all = await h.call("GET", "/v1/admin/feedback", { token });
  assert.equal(all.status, 200);
  const first = all.json.feedback[0];
  assert.deepEqual(Object.keys(first).sort(), ["contact", "createdAt", "id", "kind", "locale", "message", "name", "status"]);
  assert.ok(all.json.counts.new >= 4);
  // The message is returned as text; nothing about the sender's address is stored.
  assert.equal(first.status, "new");

  assert.equal((await h.call("PUT", `/v1/admin/feedback/${first.id}`, { token, body: { status: "resolved" } })).status, 204);
  assert.equal((await h.call("PUT", `/v1/admin/feedback/${first.id}`, { token, body: { status: "gone" } })).status, 422);
  assert.equal((await h.call("PUT", "/v1/admin/feedback/nope", { token, body: { status: "read" } })).status, 404);

  const resolved = await h.call("GET", "/v1/admin/feedback?status=resolved", { token });
  assert.deepEqual(resolved.json.feedback.map((item: any) => item.id), [first.id]);

  assert.equal((await h.call("DELETE", `/v1/admin/feedback/${first.id}`, { token })).status, 204);
  assert.equal((await h.call("DELETE", `/v1/admin/feedback/${first.id}`, { token })).status, 404);

  const log = (await h.call("GET", "/v1/admin/audit", { token })).json;
  const actions = JSON.stringify(log);
  assert.match(actions, /feedbackUpdated/);
  assert.match(actions, /feedbackDeleted/);
});
