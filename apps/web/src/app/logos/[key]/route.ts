import { logoPath } from "@/features/jobs/model/public-job";
import { apiFetch } from "@/shared/api/server";

const images = new Set(["image/png", "image/jpeg", "image/webp"]);

/** Serves a company logo from this origin, so link previews and the CSP stay simple. */
export async function GET(_request: Request, { params }: { params: Promise<{ key: string }> }): Promise<Response> {
  const { key } = await params;
  if (!logoPath(key)) return new Response(null, { status: 404 });
  const upstream = await apiFetch(`/v1/public/logos/${key}`).catch(() => null);
  const type = upstream?.headers.get("content-type") ?? "";
  if (!upstream?.ok || !images.has(type)) return new Response(null, { status: upstream?.status === 404 ? 404 : 502 });
  return new Response(upstream.body, {
    headers: { "Content-Type": type, "Cache-Control": "public, max-age=31536000, immutable" },
  });
}
