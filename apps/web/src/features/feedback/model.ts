export const kinds = ["complaint", "suggestion", "other"] as const;
export type Kind = (typeof kinds)[number];

export type FeedbackInput = { kind: Kind; message: string; name: string; contact: string; locale: "en" | "ar" };

/** The most the form and the server accept: the API enforces the same limits. */
export const limits = { message: 2000, minMessage: 10, name: 100, contact: 200 } as const;

/** A clean value, or `null` when the request is not what the form sends. */
export function parseFeedback(text: string): (FeedbackInput & { website: string }) | null {
  let data: unknown;
  try {
    data = JSON.parse(text);
  } catch {
    return null;
  }
  if (typeof data !== "object" || data === null || Array.isArray(data)) return null;
  const item = data as Record<string, unknown>;
  const allowed = new Set(["kind", "message", "name", "contact", "locale", "website"]);
  if (Object.keys(item).some((key) => !allowed.has(key))) return null;
  const { kind, message, name = "", contact = "", locale = "en", website = "" } = item;
  if (!kinds.includes(kind as Kind) || (locale !== "en" && locale !== "ar")) return null;
  if (typeof message !== "string" || typeof name !== "string" || typeof contact !== "string" || typeof website !== "string") return null;
  const clean = { message: message.trim(), name: name.trim(), contact: contact.trim() };
  if (clean.message.length < limits.minMessage || clean.message.length > limits.message) return null;
  if (clean.name.length > limits.name || clean.contact.length > limits.contact) return null;
  return { kind: kind as Kind, locale, website, ...clean };
}
