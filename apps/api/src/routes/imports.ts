import { Hono, type Context } from "hono";

import type { AppContext } from "../env.ts";
import { audit } from "../lib/audit.ts";
import { addCandidates } from "../lib/candidates.ts";
import { ApiError } from "../lib/errors.ts";
import { limit } from "../lib/limits.ts";
import { instruction, maxPdfJobs, readJobs, toSuggestion, type Named } from "../lib/pdfImport.ts";
import { readBytes } from "../lib/validate.ts";

// The PDF travels as base64 text so the Worker never re-encodes it: a free
// Worker has only a few milliseconds of CPU per request.
const maxBase64Bytes = 4_200_000;
/** About 60 pages of plain text. */
const maxTextBytes = 200_000;

type Input = {
  admin: AppContext["Variables"]["admin"];
  fileName: string;
  /** The model input: JSON text and Blob pieces that make up the "parts" array. */
  parts: (string | Blob | Uint8Array<ArrayBuffer>)[];
  /** Identifies the same file next time. */
  fingerprint: Uint8Array<ArrayBuffer>;
  source: { host: string; label: string };
};

const cleanName = (value: string | undefined) =>
  (value ?? "upload").replace(/\.(pdf|txt|md)$/i, "").replace(/[^\p{L}\p{N} ._-]/gu, "").trim().slice(0, 60) || "upload";

/** Administrator-only import of job ads (a PDF or a text file) into the review queue. */
export function importRoutes(request: typeof fetch = (...args) => fetch(...args)) {
  const routes = new Hono<AppContext>();

  async function extract(c: Context<AppContext>, input: Input) {
    const key = c.env.GEMINI_API_KEY as string;
    const [categories, locations] = await c.env.DB.batch([
      c.env.DB.prepare("SELECT id, name_en AS name FROM categories WHERE active = 1 ORDER BY position"),
      c.env.DB.prepare("SELECT id, name_en AS name FROM locations ORDER BY position"),
    ]);
    const categoryList = (categories?.results ?? []) as Named[];
    const locationList = (locations?.results ?? []) as Named[];

    const model = (c.env.GEMINI_MODEL || "gemini-flash-latest").replace(/[^A-Za-z0-9._-]/g, "");
    const system = JSON.stringify(instruction(categoryList, locationList));
    const send = () =>
      request(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`, {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": key },
        // A Blob joins the pieces without copying a PDF through JavaScript.
        body: new Blob([
          `{"systemInstruction":{"parts":[{"text":${system}}]},"contents":[{"role":"user","parts":[`,
          ...input.parts,
          `,{"text":"Extract the job advertisements."}]}],"generationConfig":{"temperature":0.1,"responseMimeType":"application/json"}}`,
        ]),
        signal: AbortSignal.timeout(100_000),
      });

    let response: Response;
    try {
      response = await send();
      // A busy Google (500, 503) is usually over in seconds.
      for (const wait of [3_000, 8_000]) {
        if (response.status !== 500 && response.status !== 503) break;
        await new Promise((done) => setTimeout(done, wait));
        response = await send();
      }
    } catch (error) {
      // The reason (timeout, network) goes to the logs and to the administrator.
      const why = error instanceof Error ? `${error.name}: ${error.message}`.slice(0, 160) : "request failed";
      console.error(JSON.stringify({ import: "gemini_request", why }));
      throw new ApiError(502, "ai_failed", undefined, why);
    }
    if (response.status === 429) throw new ApiError(429, "ai_quota");
    if (!response.ok) {
      const text = (await response.text().catch(() => "")).replace(/\s+/g, " ").slice(0, 200);
      console.error(JSON.stringify({ import: "gemini_status", status: response.status, text }));
      throw new ApiError(502, "ai_failed", undefined, `Gemini ${response.status}: ${text}`);
    }

    const answer = (await response.json().catch(() => null)) as { candidates?: { content?: { parts?: { text?: string }[] } }[] } | null;
    const jobs = readJobs(answer?.candidates?.[0]?.content?.parts?.map((part) => part.text ?? "").join("") ?? "");
    if (!jobs) {
      const first = answer?.candidates?.[0] as { finishReason?: string } | undefined;
      const text = (answer?.candidates?.[0]?.content?.parts?.map((part) => part.text ?? "").join("") ?? "").replace(/\s+/g, " ");
      const why = `unreadable answer (finish: ${first?.finishReason ?? "none"}, ${text.length} characters, starts: ${text.slice(0, 80)})`;
      console.error(JSON.stringify({ import: "gemini_answer", why, ends: text.slice(-80) }));
      throw new ApiError(502, "ai_failed", undefined, why);
    }

    const digest = new Uint8Array(await crypto.subtle.digest("SHA-256", input.fingerprint));
    const pdfId = [...digest.subarray(0, 8)].map((byte) => byte.toString(16).padStart(2, "0")).join("");
    const found = jobs.length;
    const suggestions = jobs
      .slice(0, maxPdfJobs)
      .map((job, position) => toSuggestion(job, position, pdfId, input.fileName, categoryList, locationList, input.source))
      .map((job, position) => job ?? { position, unusable: true });
    const results = await addCandidates(c.env.DB, suggestions);
    const created = results.flatMap((result) => (result.status === "created" ? [result.id] : []));
    if (created.length) await c.env.DB.batch([audit(c.env.DB, input.admin, "pdfImported", `${input.fileName}: ${created.length}`, created[0] ?? "")]);
    return c.json({
      found,
      created: created.length,
      duplicates: results.filter((result) => result.status === "duplicate").length,
      refused: results.filter((result) => result.status === "rejected").length,
      leftOut: Math.max(0, found - maxPdfJobs),
      ids: created,
    });
  }

  routes.post("/pdf", async (c) => {
    if (!c.env.GEMINI_API_KEY) throw new ApiError(503, "import_unavailable");
    const admin = c.get("admin");
    await limit(c.env.DB, `pdf:${admin.id}`, 10, 3600);
    if (!c.req.header("content-type")?.startsWith("text/plain")) throw new ApiError(415, "unsupported_type");

    const body = await readBytes(c.req.raw, maxBase64Bytes);
    // "JVBER" is "%PDF-" in base64. A quote or backslash would break out of the JSON string.
    if (body.byteLength < 100 || new TextDecoder().decode(body.subarray(0, 5)) !== "JVBER" || body.includes(34) || body.includes(92)) throw new ApiError(422, "invalid");
    return extract(c, {
      admin,
      fileName: cleanName(c.req.query("name")),
      parts: [`{"inlineData":{"mimeType":"application/pdf","data":"`, body as Uint8Array<ArrayBuffer>, `"}}`],
      fingerprint: body as Uint8Array<ArrayBuffer>,
      source: { host: "pdf-import.invalid", label: "PDF" },
    });
  });

  // A text file is small: the Worker only wraps it in JSON, which needs little CPU.
  routes.post("/text", async (c) => {
    if (!c.env.GEMINI_API_KEY) throw new ApiError(503, "import_unavailable");
    const admin = c.get("admin");
    await limit(c.env.DB, `text:${admin.id}`, 10, 3600);
    if (!c.req.header("content-type")?.startsWith("text/plain")) throw new ApiError(415, "unsupported_type");

    const body = await readBytes(c.req.raw, maxTextBytes);
    let text: string;
    try {
      text = new TextDecoder("utf-8", { fatal: true }).decode(body).trim();
    } catch {
      throw new ApiError(422, "invalid");
    }
    if (text.length < 30) throw new ApiError(422, "invalid");
    return extract(c, {
      admin,
      fileName: cleanName(c.req.query("name")),
      parts: [`{"text":${JSON.stringify(`The job advertisements, as text:\n\n${text}`)}}`],
      fingerprint: body as Uint8Array<ArrayBuffer>,
      source: { host: "text-import.invalid", label: "Text" },
    });
  });

  return routes;
}
