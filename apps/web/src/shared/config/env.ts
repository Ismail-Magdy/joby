import "server-only";

function optional(name: string): string | null {
  const value = process.env[name]?.trim();
  return value ? value : null;
}

export const env = {
  siteUrl: optional("SITE_URL") ?? "http://localhost:3000",
  googlePlayUrl: optional("GOOGLE_PLAY_URL"),
  /** A Google Drive link to the Android APK, for use until the app is in a store. */
  apkUrl: optional("APK_URL"),
  /** The JOBY Web API. Read on the server only. */
  apiUrl: (optional("API_URL") ?? "http://localhost:8787").replace(/\/+$/, ""),
  /** Lets the API trust the visitor address this server forwards. Secret. */
  apiSecret: optional("WEB_API_SECRET"),
};
