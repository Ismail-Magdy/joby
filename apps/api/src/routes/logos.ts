import { Hono } from "hono";

import type { AppContext } from "../env.ts";
import { randomToken } from "../lib/crypto.ts";
import { ApiError } from "../lib/errors.ts";
import { readBytes } from "../lib/validate.ts";

export const maxLogoBytes = 1024 * 1024;

/** The type is decided by the content, never by the name or header. SVG is out. */
export function imageType(bytes: Uint8Array): "image/png" | "image/jpeg" | "image/webp" | null {
  const starts = (signature: number[], at = 0) => signature.every((byte, index) => bytes[at + index] === byte);
  if (starts([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) return "image/png";
  if (starts([0xff, 0xd8, 0xff])) return "image/jpeg";
  if (starts([0x52, 0x49, 0x46, 0x46]) && starts([0x57, 0x45, 0x42, 0x50], 8)) return "image/webp";
  return null;
}

export function logoRoutes() {
  const routes = new Hono<AppContext>();

  routes.post("/", async (c) => {
    const bytes = await readBytes(c.req.raw, maxLogoBytes);
    const type = imageType(bytes);
    if (!type) throw new ApiError(415, "unsupported_type");
    const key = randomToken(16);
    await c.env.LOGOS.put(key, bytes, { metadata: { type } });
    return c.json({ key }, 201);
  });

  return routes;
}
