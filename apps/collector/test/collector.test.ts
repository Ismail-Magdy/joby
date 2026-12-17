import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

import { categoryOf, levelOf, toCandidate } from "../src/classify.ts";
import { collect } from "../src/collect.ts";
import { readTranslation } from "../src/ollama.ts";
import { adapters } from "../src/sources/index.ts";
import { htmlToText, truncate } from "../src/text.ts";
import type { Source } from "../src/types.ts";

const fixture = (name: string) => readFileSync(new URL(`./fixtures/${name}`, import.meta.url), "utf8");
const source = (kind: Source["kind"]): Source => ({ id: "s", name: "Board", kind, url: "https://example.org/feed", companyName: "Acme" });
const categories = ["software", "data-ai", "design", "sales", "hr"].map((id) => ({ id, name: id }));
const locations = [{ id: "cairo", name: "Cairo" }, { id: "dubai", name: "Dubai" }];
const read = (kind: Source["kind"], file: string) =>
  adapters[kind].parse(fixture(file), source(kind)).map((opening) => toCandidate(opening, source(kind), categories, locations));

test("greenhouse content becomes clean text with its requirements apart", () => {
  const [flutter, intern, broken] = read("greenhouse", "greenhouse.json");
  assert.equal(flutter?.categoryId, "software");
  assert.equal(flutter?.locationId, "cairo");
  assert.equal(flutter?.level, "senior");
  assert.equal(flutter?.requirementsEn, "- **Dart** experience\n\n- Testing".replace("\n\n", "\n"));
  assert.match(flutter!.descriptionEn, /Build apps & ship them\./);
  assert.doesNotMatch(JSON.stringify(flutter), /<|alert/);
  assert.equal(intern?.jobType, "internship");
  assert.equal(intern?.locationId, null);
  assert.equal(broken, null, "an unsafe link is dropped");
});

test("lever, ashby and RSS are read", () => {
  const [analyst] = read("lever", "lever.json");
  assert.deepEqual([analyst?.categoryId, analyst?.jobType, analyst?.workMode, analyst?.requirementsEn], ["data-ai", "partTime", "remote", "- SQL"]);
  const people = read("ashby", "ashby.json");
  assert.equal(people.length, 1);
  assert.deepEqual([people[0]?.categoryId, people[0]?.level, people[0]?.locationId], ["hr", "lead", "dubai"]);
  const [designer] = read("rss", "feed.xml");
  assert.deepEqual([designer?.categoryId, designer?.workMode, designer?.sourceUrl], ["design", "remote", "https://example.org/jobs/7"]);
  assert.equal(designer?.needsTranslation, true);
  assert.equal(designer?.expiresOn, null);
  assert.throws(() => adapters.rss.parse("<html></html>", source("rss")));
  assert.throws(() => adapters.lever.parse("nope", source("lever")));
});

test("classification and text helpers", () => {
  assert.equal(categoryOf("Mystery role", "Sales", categories), "sales");
  assert.equal(categoryOf("Mystery role", "", categories), null);
  assert.equal(categoryOf("DevOps Engineer", "", categories), null, "only categories the site has");
  assert.equal(levelOf("Graduate Engineer"), "junior");
  assert.equal(htmlToText("<ul><li><p>One</p></li></ul>&#x41;&unknown;"), "- One\n\nA&unknown;");
  assert.ok(truncate("a".repeat(6000), 5000).length <= 5000);
});

test("only a real translation is accepted", () => {
  const input = { description: "d", requirements: "" };
  assert.ok(readTranslation('{"titleAr":"مهندس","descriptionAr":"وصف","requirementsAr":""}', input));
  for (const bad of ["no", "null", '{"titleAr":"Engineer","descriptionAr":"وصف"}', '{"titleAr":"مهندس","descriptionAr":""}', '{"titleAr":"مهندس","descriptionAr":"same english"}']) {
    assert.equal(readTranslation(bad, input), null, bad);
  }
});

test("a broken source does not stop the run, and feeds must be https without redirects", async () => {
  const results: string[] = [];
  const sent: unknown[] = [];
  const summary = await collect({
    apiUrl: "http://localhost:1",
    secret: "x".repeat(40),
    locations: ["cairo", "remote"],
    maxPerSource: 30,
    translator: null,
    log: (line) => results.push(line),
    apiFetch: (async (url: string | URL, init?: RequestInit) => {
      const path = String(url).split("/v1/ingest")[1]!;
      if (path === "/sources") {
        return Response.json({ sources: [{ ...source("greenhouse"), id: "1", name: "Plain", url: "http://example.org/x" }, { ...source("greenhouse"), id: "2" }], categories, locations });
      }
      if (path === "/candidates") {
        sent.push(...JSON.parse(String(init?.body)).candidates);
        return Response.json({ created: 1, duplicates: 0, rejected: [] });
      }
      return new Response(null, { status: 204 });
    }) as typeof fetch,
    feedFetch: (async (_url: string | URL, init?: RequestInit) => {
      assert.equal(init?.redirect, "error");
      return new Response(fixture("greenhouse.json"));
    }) as typeof fetch,
  });
  assert.equal(summary.failed, 1);
  assert.equal(sent.length, 1, "Berlin is filtered out and the unsafe link dropped");
  assert.match(results[0]!, /Only https/);
});
