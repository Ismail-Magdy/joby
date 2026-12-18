import { newId } from "./crypto.ts";
import { fingerprint } from "./text.ts";
import { nowIso, today } from "./time.ts";
import { candidateInput } from "./validate.ts";

export type CandidateResult =
  | { status: "created"; id: string }
  | { status: "duplicate" }
  | { status: "rejected"; fields: string[] };

const known = `SELECT 1 FROM job_candidates WHERE source_url = ?1 OR fingerprint = ?2
  UNION ALL SELECT 1 FROM ignored_candidates WHERE source_url = ?1 OR fingerprint = ?2
  UNION ALL SELECT 1 FROM job_details WHERE source_url = ?1
  UNION ALL SELECT 1 FROM jobs WHERE fingerprint = ?2 AND status <> 'archived' LIMIT 1`;

/**
 * Validates suggestions and adds the new ones to the review queue. They are
 * never published. One answer per input, in the same order.
 *
 * The queue lists newest first, so the first input gets the latest timestamp
 * and a list reads in the order it was written.
 */
export async function addCandidates(db: D1Database, inputs: unknown[]): Promise<CandidateResult[]> {
  const base = Date.now();
  const results: (CandidateResult | null)[] = inputs.map(() => null);
  const ready: { index: number; job: ReturnType<typeof candidateInput.parse>; print: string }[] = [];
  const seen = new Set<string>();

  for (const [index, raw] of inputs.entries()) {
    // One bad record must not lose the rest.
    const parsed = candidateInput.safeParse(raw);
    if (!parsed.success) {
      results[index] = { status: "rejected", fields: [...new Set(parsed.error.issues.map((issue) => issue.path.join(".")))] };
      continue;
    }
    const job = parsed.data;
    if (job.expiresOn && job.expiresOn < today()) {
      results[index] = { status: "rejected", fields: ["expiresOn"] };
      continue;
    }
    const print = await fingerprint(job.titleEn, job.companyName, job.locationId);
    // The same opening twice in one list counts once.
    if (seen.has(print) || seen.has(job.sourceUrl)) {
      results[index] = { status: "duplicate" };
      continue;
    }
    seen.add(print);
    seen.add(job.sourceUrl);
    ready.push({ index, job, print });
  }
  if (!ready.length) return results as CandidateResult[];

  // One batch for all the lookups and one for all the inserts: a free Worker
  // allows only a limited number of database calls per request.
  const lookups = await db.batch(ready.map(({ job, print }) => db.prepare(known).bind(job.sourceUrl, print)));
  const fresh = ready.filter((_, position) => !lookups[position]?.results.length);
  for (const item of ready) if (!fresh.includes(item)) results[item.index] = { status: "duplicate" };

  if (!fresh.length) return results as CandidateResult[];

  const ids = fresh.map(() => `cand-${newId()}`);
  const inserted = await db.batch(
    fresh.map(({ index, job, print }, position) => {
      const at = new Date(base + (inputs.length - index)).toISOString() || nowIso();
      return db
        .prepare(
          `INSERT INTO job_candidates (id, fingerprint, source_url, source_name, title_en, title_ar, company_name, category_id, location_id,
            job_type, work_mode, level, description_en, description_ar, requirements_en, requirements_ar, salary_text, apply_url, expires_on,
            needs_translation, created_at, updated_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, (SELECT id FROM categories WHERE id = ?), (SELECT id FROM locations WHERE id = ?), ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
           ON CONFLICT (source_url) DO NOTHING`,
        )
        .bind(
          ids[position], print, job.sourceUrl, job.sourceName, job.titleEn, job.titleAr, job.companyName, job.categoryId, job.locationId,
          job.jobType, job.workMode, job.level, job.descriptionEn, job.descriptionAr, job.requirementsEn, job.requirementsAr, job.salaryText,
          job.applyUrl, job.expiresOn, Number(job.needsTranslation), at, at,
        );
    }),
  );
  for (const [position, item] of fresh.entries()) {
    results[item.index] = inserted[position]?.meta.changes ? { status: "created", id: ids[position]! } : { status: "duplicate" };
  }
  return results as CandidateResult[];
}
