import "server-only";

import { createClient, type SupabaseClient } from "@supabase/supabase-js";

import { env } from "@/shared/config/env";

/**
 * Anonymous, server-side Supabase client. Row Level Security applies.
 * Returns null while the backend is not configured.
 */
export function createPublicSupabaseClient(): SupabaseClient | null {
  if (!env.supabase) return null;
  return createClient(env.supabase.url, env.supabase.anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}
