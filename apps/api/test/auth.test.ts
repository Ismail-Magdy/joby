import assert from "node:assert/strict";
import { after, before, test } from "node:test";

import { setup, type Harness } from "./harness.ts";

let h: Harness;
before(async () => {
  h = await setup();
  await h.addAdmin("owner@joby.test");
});
after(() => h.dispose());

const google = (idToken: string) => h.call("POST", "/v1/auth/google", { body: { idToken } });

test("an allow-listed Google account signs in and is bound to that account", async () => {
  const first = await google(await h.googleToken());
  assert.equal(first.status, 200);
  assert.match(first.json.token, /^[0-9a-f]{64}$/);
  const me = await h.call("GET", "/v1/auth/me", { token: first.json.token });
  assert.equal(me.json.admin.email, "owner@joby.test");
  // The same address from another Google account is refused.
  assert.equal((await google(await h.googleToken({ sub: "google-2" }))).status, 403);
});

test("Google tokens are fully verified", async () => {
  assert.equal((await google(await h.googleToken({ aud: "someone-else" }))).status, 401);
  assert.equal((await google(await h.googleToken({ iss: "https://evil.example" }))).status, 401);
  assert.equal((await google(await h.googleToken({}, "-1m"))).status, 401);
  assert.equal((await google(await h.googleToken({ email_verified: false }))).status, 401);
  assert.equal((await google("not.a.token")).status, 401);
  const forged = `${(await h.googleToken()).split(".").slice(0, 2).join(".")}.AAAA`;
  assert.equal((await google(forged)).status, 401);
});

test("an account that is not on the allow-list gets nothing", async () => {
  const response = await google(await h.googleToken({ email: "stranger@joby.test", sub: "google-9" }));
  assert.equal(response.status, 403);
  assert.equal(response.json.error, "not_an_admin");
});

test("development sign-in exists only in development on localhost", async () => {
  const body = { email: "owner@joby.test" };
  assert.equal((await h.call("POST", "/v1/auth/dev", { body, env: { ENVIRONMENT: "production" } })).status, 404);
  assert.equal((await h.call("POST", "/v1/auth/dev", { body, env: { DEV_LOGIN: "" } })).status, 404);
  assert.equal((await h.call("POST", "/v1/auth/dev", { body })).status, 200);
});

test("every administrator route refuses a caller without a session", async () => {
  const id = "00000000-0000-4000-8000-000000000001";
  const routes: [string, string][] = [
    ["GET", "/jobs"], ["GET", `/jobs/${id}`], ["POST", "/jobs"], ["PUT", `/jobs/${id}`], ["POST", `/jobs/${id}/actions`], ["DELETE", `/jobs/${id}`],
    ["GET", "/candidates"], ["POST", `/candidates/${id}/approve`], ["POST", `/candidates/${id}/reject`], ["POST", `/candidates/${id}/reopen`], ["DELETE", `/candidates/${id}`],
    ["GET", "/categories"], ["POST", "/categories"], ["PUT", "/categories/software"], ["DELETE", "/categories/software"],
    ["GET", "/admins"], ["POST", "/admins"], ["DELETE", `/admins/${id}`],
    ["POST", "/logos"], ["GET", "/sources"], ["POST", "/sources"], ["PUT", `/sources/${id}`], ["DELETE", `/sources/${id}`],
    ["GET", "/companies"], ["GET", "/analytics"], ["GET", "/audit"],
  ];
  for (const [method, path] of routes) {
    for (const token of [undefined, "0".repeat(64), "ingest"]) {
      const response = await h.call(method, `/v1/admin${path}`, { token, body: method === "GET" || method === "DELETE" ? undefined : {} });
      assert.equal(response.status, 401, `${method} ${path} ${token}`);
    }
  }
});

test("sessions expire, go idle, and end on sign-out", async () => {
  const expired = await h.signIn();
  await h.env.DB.prepare("UPDATE sessions SET expires_at = '2000-01-01T00:00:00.000Z'").run();
  assert.equal((await h.call("GET", "/v1/auth/me", { token: expired })).status, 401);

  const idle = await h.signIn();
  await h.env.DB.prepare("UPDATE sessions SET last_seen_at = ?").bind(new Date(Date.now() - 31 * 60_000).toISOString()).run();
  assert.equal((await h.call("GET", "/v1/auth/me", { token: idle })).status, 401);

  const out = await h.signIn();
  assert.equal((await h.call("POST", "/v1/auth/logout", { token: out })).status, 204);
  assert.equal((await h.call("GET", "/v1/auth/me", { token: out })).status, 401);
});

test("only a hash of the session token is stored", async () => {
  const token = await h.signIn();
  const found = await h.env.DB.prepare("SELECT COUNT(*) AS n FROM sessions WHERE token_hash = ?").bind(token).first<{ n: number }>();
  assert.equal(found?.n, 0);
});

test("administrators are added and removed, never the last active one", async () => {
  const token = await h.signIn();
  const added = await h.call("POST", "/v1/admin/admins", { token, body: { name: "Second", email: "Second@Joby.test" } });
  assert.equal(added.status, 201);
  assert.equal((await h.call("POST", "/v1/admin/admins", { token, body: { name: "Again", email: "second@joby.test" } })).status, 409);

  const list = (await h.call("GET", "/v1/admin/admins", { token })).json.admins;
  const owner = list.find((a: any) => a.email === "owner@joby.test");
  assert.equal(list.find((a: any) => a.email === "second@joby.test").invited, true);
  // An invitation that was never used does not count.
  const last = await h.call("DELETE", `/v1/admin/admins/${owner.id}`, { token });
  assert.equal(last.status, 409);
  assert.equal(last.json.error, "last_admin");
  // The refused removal is atomic: the session survives.
  assert.equal((await h.call("GET", "/v1/auth/me", { token })).status, 200);

  const second = await h.signIn("second@joby.test");
  assert.equal((await h.call("DELETE", `/v1/admin/admins/${owner.id}`, { token: second })).status, 204);
  assert.equal((await h.call("GET", "/v1/auth/me", { token })).status, 401, "removal ends sessions");
  await assert.rejects(h.env.DB.prepare("DELETE FROM admins").run(), /last_admin/);
});

test("sign-in attempts are rate limited", async () => {
  const headers = { "cf-connecting-ip": "203.0.113.9" };
  const statuses = [];
  for (let i = 0; i < 12; i++) statuses.push((await h.call("POST", "/v1/auth/google", { headers, body: { idToken: "x" } })).status);
  assert.equal(statuses.filter((status) => status === 429).length >= 1, true, statuses.join());
});

test("only the configured dashboard origin gets CORS access", async () => {
  const preflight = (origin: string) => h.call("OPTIONS", "/v1/admin/jobs", { headers: { origin, "access-control-request-method": "GET" } });
  assert.equal((await preflight("http://localhost:8080")).headers.get("access-control-allow-origin"), "http://localhost:8080");
  assert.equal((await preflight("https://evil.example")).headers.get("access-control-allow-origin"), null);
});
