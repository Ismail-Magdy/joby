import { parseEvent } from "@/features/analytics/events";
import { apiFetch } from "@/shared/api/server";
import { createRateLimiter } from "@/shared/security/rate-limit";

const maxBytes = 512;
const perClient = createRateLimiter({ limit: 60, windowMs: 60_000 });
// The forwarded address can be forged, so the total is capped as well.
const everyone = createRateLimiter({ limit: 3000, windowMs: 60_000 });

/** Validates and rate limits an analytics event, then passes it to the API. */
export async function POST(request: Request): Promise<Response> {
  if (!isSameOrigin(request)) return new Response(null, { status: 403 });
  if (!request.headers.get("content-type")?.startsWith("application/json")) return new Response(null, { status: 415 });

  // Cloudflare sets `cf-connecting-ip` itself; the other header is for local runs.
  const client = request.headers.get("cf-connecting-ip") || request.headers.get("x-forwarded-for")?.split(",")[0]?.trim() || "unknown";
  const own = perClient(client);
  const limited = own.allowed ? everyone("all") : own;
  if (!limited.allowed) {
    return new Response(null, { status: 429, headers: { "Retry-After": String(limited.retryAfterSeconds) } });
  }

  const body = await readAtMost(request, maxBytes);
  if (body === null) return new Response(null, { status: 413 });
  const event = parseEvent(body);
  if (!event) return new Response(null, { status: 400 });

  const upstream = await apiFetch("/v1/public/events", {
    method: "POST",
    headers: { "Content-Type": "application/json", "X-Client-Ip": client },
    body: JSON.stringify(event),
  }).catch(() => null);
  if (upstream?.status === 204) return new Response(null, { status: 204 });
  if (upstream?.status === 429) return new Response(null, { status: 429, headers: { "Retry-After": "60" } });
  // 422 means the job is not listed.
  return new Response(null, { status: upstream?.status === 422 ? 400 : 502 });
}

function isSameOrigin(request: Request): boolean {
  const site = request.headers.get("sec-fetch-site");
  if (site && site !== "same-origin") return false;
  const origin = request.headers.get("origin");
  if (!origin) return false;
  try {
    return new URL(origin).host === request.headers.get("host");
  } catch {
    return false;
  }
}

/** Reads the body, giving up as soon as it is larger than `limit` bytes. */
async function readAtMost(request: Request, limit: number): Promise<string | null> {
  const reader = request.body?.getReader();
  if (!reader) return "";
  const decoder = new TextDecoder();
  let text = "";
  let size = 0;
  for (;;) {
    const { done, value } = await reader.read();
    if (done) return text + decoder.decode();
    size += value.byteLength;
    if (size > limit) {
      await reader.cancel();
      return null;
    }
    text += decoder.decode(value, { stream: true });
  }
}
