/** True for a Supabase key that bypasses Row Level Security. */
export function isSecretKey(key: string): boolean {
  if (key.startsWith("sb_secret_")) return true;
  const payload = key.split(".")[1];
  if (!payload) return false;
  try {
    const claims = JSON.parse(atob(payload.replaceAll("-", "+").replaceAll("_", "/"))) as { role?: unknown };
    return claims.role === "service_role";
  } catch {
    return false;
  }
}
