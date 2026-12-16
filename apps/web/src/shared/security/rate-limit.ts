/**
 * A fixed-window counter in memory. It limits one server instance only; a
 * deployment with several instances needs a shared store or an edge limit.
 */
export function createRateLimiter({ limit, windowMs, maxKeys = 10_000 }: { limit: number; windowMs: number; maxKeys?: number }) {
  const windows = new Map<string, { count: number; resetAt: number }>();

  return function check(key: string, now = Date.now()): { allowed: boolean; retryAfterSeconds: number } {
    let current = windows.get(key);
    if (!current || current.resetAt <= now) {
      windows.delete(key);
      // Bounded memory: the oldest window goes first.
      if (windows.size >= maxKeys) windows.delete(windows.keys().next().value as string);
      current = { count: 0, resetAt: now + windowMs };
      windows.set(key, current);
    }
    current.count += 1;
    return { allowed: current.count <= limit, retryAfterSeconds: Math.max(1, Math.ceil((current.resetAt - now) / 1000)) };
  };
}
