export type Env = {
  DB: D1Database;
  LOGOS: KVNamespace;
  ENVIRONMENT: string;
  ADMIN_ORIGINS: string;
  GOOGLE_CLIENT_ID: string;
  /** `true` allows email-only sign-in, in development on localhost only. */
  DEV_LOGIN?: string;
  /** Lets the website server pass the visitor's address for rate limiting. */
  WEB_API_SECRET?: string;
  /** The collector's only credential. */
  INGEST_SECRET?: string;
  /** Secret. Reads PDFs of job ads for the dashboard's import. Absent: import is off. */
  GEMINI_API_KEY?: string;
  GEMINI_MODEL?: string;
};

export type Admin = { id: string; email: string; name: string };

export type AppContext = { Bindings: Env; Variables: { admin: Admin; tokenHash: string } };
