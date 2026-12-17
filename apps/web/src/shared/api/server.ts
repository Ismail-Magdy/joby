import "server-only";

import { env } from "@/shared/config/env";

const timeoutMs = 8000;

/** Every call from the website to the API goes through here. */
export async function apiFetch(path: string, init: RequestInit = {}): Promise<Response> {
  const headers = new Headers(init.headers);
  if (env.apiSecret) headers.set("X-Web-Secret", env.apiSecret);
  return fetch(`${env.apiUrl}${path}`, { ...init, headers, cache: "no-store", signal: AbortSignal.timeout(timeoutMs) });
}

/** The parsed response, or `null` for a 404. Anything else is an error. */
export async function apiJson<T>(path: string): Promise<T | null> {
  const response = await apiFetch(path);
  if (response.status === 404) return null;
  if (!response.ok) throw new Error(`The jobs service answered ${response.status}`);
  return (await response.json()) as T;
}
