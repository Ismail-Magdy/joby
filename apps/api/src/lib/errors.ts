import type { ContentfulStatusCode } from "hono/utils/http-status";

/** An error with a stable code. Clients translate codes; no details leak. */
export class ApiError extends Error {
  readonly status: ContentfulStatusCode;
  readonly code: string;
  readonly fields: string[] | undefined;
  /** A short, safe hint for the administrator. Never a secret. */
  readonly detail: string | undefined;

  constructor(status: ContentfulStatusCode, code: string, fields?: string[], detail?: string) {
    super(code);
    this.status = status;
    this.code = code;
    this.fields = fields;
    this.detail = detail;
  }
}

export const notFound = () => new ApiError(404, "not_found");
export const conflict = (code: string) => new ApiError(409, code);
export const invalid = (fields?: string[]) => new ApiError(422, "invalid", fields);

/** Turns database constraint failures into API errors. */
export function fromDatabase(error: unknown): ApiError | null {
  const message = error instanceof Error ? error.message : String(error);
  if (message.includes("incomplete_job")) return new ApiError(422, "incomplete");
  if (message.includes("last_admin")) return conflict("last_admin");
  if (message.includes("not_draft")) return conflict("not_draft");
  if (message.includes("UNIQUE constraint failed")) return conflict("duplicate");
  if (message.includes("FOREIGN KEY constraint failed")) return invalid();
  return null;
}
