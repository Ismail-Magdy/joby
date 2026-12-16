import "server-only";

import type { Locale } from "@/shared/i18n/config";

import type { PublicJob } from "../model/job";

/**
 * The only place the public site reads job data.
 *
 * There is no jobs schema yet, so this returns nothing. When it exists, query it
 * with createPublicSupabaseClient() through an RPC or view that omits restricted
 * columns for locked jobs.
 */
export async function findPublicJob(id: string, locale: Locale): Promise<PublicJob | null> {
  void id;
  void locale;
  return null;
}
