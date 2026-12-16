import "server-only";

import { isSecretKey } from "@/shared/security/keys";

function optional(name: string): string | null {
  const value = process.env[name]?.trim();
  return value ? value : null;
}

export const env = {
  siteUrl: optional("SITE_URL") ?? "http://localhost:3000",
  googlePlayUrl: optional("GOOGLE_PLAY_URL"),
  /** `empty`, `error` or `slow`, to review those states with sample data. */
  mockJobsState: optional("MOCK_JOBS_STATE"),
  supabase: (() => {
    const url = optional("SUPABASE_URL");
    const anonKey = optional("SUPABASE_ANON_KEY");
    if (anonKey && isSecretKey(anonKey)) {
      throw new Error("SUPABASE_ANON_KEY holds a secret key. Use the anon (publishable) key.");
    }
    return url && anonKey ? { url, anonKey } : null;
  })(),
};
