import { parseEvent } from "@/features/analytics/events";
import { createRateLimiter } from "@/shared/security/rate-limit";

const maxBytes = 512;
const perClient = createRateLimiter({ limit: 60, windowMs: 60_000 });
// The forwarded address can be forged, so the total is capped as well.
const everyone = createRateLimiter({ limit: 3000, windowMs: 60_000 });

/**
 * Validates and rate limits an analytics event. Nothing is stored until the
 * backend has an events table.
 */
export async function POST(request: Request): Promise<Response> {
  if (!isSameOrigin(request)) return new Response(null, { status: 403 });
  if (!request.headers.get("content-type")?.startsWith("application/json")) return new Response(null, { status: 415 });

  const client = request.headers.get("x-forwarded-for")?.split(",")[0]?.trim() || "unknown";
  const own = perClient(client);
  const limited = own.allowed ? everyone("all") : own;
  if (!limited.allowed) {
    return new Response(null, { status: 429, headers: { "Retry-After": String(limited.retryAfterSeconds) } });
  }

  const body = await readAtMost(request, maxBytes);
  if (body === null) return new Response(null, { status: 413 });
  if (!parseEvent(body)) return new Response(null, { status: 400 });
  return new Response(null, { status: 204 });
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
