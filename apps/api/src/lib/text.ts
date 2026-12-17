import { sha256 } from "./crypto.ts";

const normalize = (value: string) =>
  value
    .normalize("NFKC")
    .toLowerCase()
    .replace(/[^\p{L}\p{N}]+/gu, " ")
    .trim();

/** Same title, employer and place means the same opening. */
export function fingerprint(title: string, company: string, locationId: string | null): Promise<string> {
  return sha256([normalize(title), normalize(company), locationId ?? ""].join("|"));
}

/** Escapes `%`, `_` and `\` for `LIKE ? ESCAPE '\'`. */
export const likePattern = (value: string) => `%${value.replace(/[\\%_]/g, "\\$&")}%`;
