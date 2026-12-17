import { apiFetch } from "@/shared/api/server";

export const dynamic = "force-dynamic";

/** 200 when this site and the API behind it both answer. */
export async function GET(): Promise<Response> {
  const api = await apiFetch("/v1/health").then((response) => response.ok, () => false);
  return Response.json({ ok: api, api }, { status: api ? 200 : 503, headers: { "Cache-Control": "no-store" } });
}
