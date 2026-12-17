import type { Context } from "hono";
import { z } from "zod";

import { ApiError, invalid } from "./errors.ts";
import { isDate } from "./time.ts";

const maxJsonBytes = 200_000;

/** Reads at most `limit` bytes of the body, rejecting anything larger. */
export async function readBytes(request: Request, limit: number): Promise<Uint8Array> {
  const reader = request.body?.getReader();
  if (!reader) return new Uint8Array();
  const chunks: Uint8Array[] = [];
  let size = 0;
  for (;;) {
    const { done, value } = await reader.read();
    if (done) break;
    size += value.byteLength;
    if (size > limit) {
      await reader.cancel();
      throw new ApiError(413, "too_large");
    }
    chunks.push(value);
  }
  const all = new Uint8Array(size);
  let offset = 0;
  for (const chunk of chunks) {
    all.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return all;
}

export async function parseBody<T extends z.ZodType>(c: Context, schema: T): Promise<z.infer<T>> {
  if (!c.req.header("content-type")?.startsWith("application/json")) throw new ApiError(415, "unsupported_type");
  let data: unknown;
  try {
    data = JSON.parse(new TextDecoder().decode(await readBytes(c.req.raw, maxJsonBytes)));
  } catch (error) {
    if (error instanceof ApiError) throw error;
    throw invalid();
  }
  const result = schema.safeParse(data);
  if (!result.success) throw invalid([...new Set(result.error.issues.map((issue) => issue.path.join(".")))]);
  return result.data;
}

/** An address a visitor may be sent to: a web page or an email, no credentials. */
export function isSafeLink(value: string): boolean {
  try {
    const url = new URL(value);
    if (url.username || url.password) return false;
    if (url.protocol === "mailto:") return url.pathname.includes("@");
    return url.protocol === "https:" && url.hostname.includes(".");
  } catch {
    return false;
  }
}

const line = (max: number) => z.string().trim().max(max);
const body = (max: number) => z.string().max(max).transform((value) => value.replace(/\r\n/g, "\n").trim());
const link = z.string().trim().max(2000).refine((value) => value === "" || isSafeLink(value)).transform((value) => (value ? new URL(value).href : ""));
const webLink = link.refine((value) => value === "" || value.startsWith("https:"));
const date = z.string().refine(isDate).nullable();
export const slug = z.string().regex(/^[a-z0-9][a-z0-9-]{0,59}$/);
export const logoKey = z.string().regex(/^[0-9a-f]{32}$/);

export const jobTypes = ["fullTime", "partTime", "contract", "internship"] as const;
export const workModes = ["onSite", "remote", "hybrid"] as const;
export const levels = ["junior", "mid", "senior", "lead"] as const;

const content = {
  titleEn: line(150),
  titleAr: line(150).default(""),
  companyName: line(100).default(""),
  categoryId: slug.nullable().default(null),
  locationId: slug.nullable().default(null),
  jobType: z.enum(jobTypes).default("fullTime"),
  workMode: z.enum(workModes).default("onSite"),
  level: z.enum(levels).default("mid"),
  descriptionEn: body(5000).default(""),
  descriptionAr: body(5000).default(""),
  requirementsEn: body(5000).default(""),
  requirementsAr: body(5000).default(""),
  salaryText: line(100).default(""),
  applyUrl: link.default(""),
  expiresOn: date.default(null),
};

export const jobInput = z.strictObject({
  ...content,
  titleEn: content.titleEn.min(1),
  sourceUrl: webLink.default(""),
  visibility: z.enum(["public", "locked"]).default("public"),
  /** Omitted keeps the company's logo; `null` removes it. */
  companyLogoKey: logoKey.nullable().optional(),
});
export type JobInput = z.infer<typeof jobInput>;

export const candidateInput = z.strictObject({
  ...content,
  titleEn: content.titleEn.min(1),
  companyName: line(100).min(1),
  sourceUrl: webLink.refine((value) => value !== ""),
  sourceName: line(100).default(""),
  needsTranslation: z.boolean().default(false),
});
export type CandidateInput = z.infer<typeof candidateInput>;

export const email = z.string().trim().toLowerCase().max(200).pipe(z.email());
